#!/usr/bin/env bash
# test-orchestrate-batch-admit.sh - Regression suite covering TWO defects:
#
#   (1) The original A/C/D chain: a candidate deferring in_batch against a lower-numbered peer
#       that is itself deferring this cycle, even though the deferring peer never actually
#       dispatches and therefore poses no concurrent-write hazard. orchestrate-batch-admit.sh's
#       in_batch collision predicate must narrow to "defer only against a peer that is ITSELF
#       admitted this cycle" (computed via a greedy ascending-project_number walk), not "any
#       lower-numbered peer that merely appears in the argument list". Cases 1-3 below.
#
#   (2) Admission posture for an ABSENT file_scope, plus cross-session visibility for a solo
#       self-modifying candidate (the split ruling recorded in this script's own header): an
#       absent/null/empty file_scope is currently indistinguishable from a scope that provably
#       collides with nothing, and a solo self-modifying candidate's verdict carries no
#       cross-session collision result at all even when a live foreign session's covered scope
#       overlaps it. Cases IN-BATCH-ABSENCE, CROSS-BATCH-ABSENCE, SOLO-SELF-MOD-CROSS-SESSION,
#       PHASE-EXEMPT-ABSENCE, and the $schema-literal pin below.
#
# Never touches the real specs/ tree. Builds a throwaway root satisfying deploy-root-guard.sh's
# ".claude/scripts/ or .opencode/scripts/, two levels under root" check by copying the real
# orchestrate-batch-admit.sh, deploy-root-guard.sh, lib/file-scope-overlap.sh, lib/common.sh,
# lib/task-lookup-lib.sh, and task-lock.sh byte-for-byte into $TMPROOT/.claude/scripts/ (and
# .claude/scripts/lib/), modeled on test-conflict-predicate.sh's isolated-temp-root harness. This
# suite lives under scripts/tests/, so the copy source is $SCRIPT_DIR/.. (the parent scripts/
# directory), not $SCRIPT_DIR itself.
#
# Exit 0 when all cases PASS, exit 1 when any case FAILS (including the expected red baseline
# recorded against the unmodified script during Phase 1 -- see that phase's completion notes for
# the pre-fix output this suite produced).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
SRC_SCRIPTS_DIR="$SCRIPT_DIR/.."

PASSED=0
FAILED=0

# --- Loud-skip discipline: verify all required scripts exist before running anything. ---
REQUIRED_SCRIPTS=(orchestrate-batch-admit.sh deploy-root-guard.sh task-lock.sh lib/file-scope-overlap.sh lib/common.sh lib/task-lookup-lib.sh)
missing=()
for f in "${REQUIRED_SCRIPTS[@]}"; do
  [ -f "$SRC_SCRIPTS_DIR/$f" ] || missing+=("$f")
done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "ERROR: test-orchestrate-batch-admit.sh cannot run -- missing required script(s) alongside this suite's parent directory ($SRC_SCRIPTS_DIR): ${missing[*]}" >&2
  exit 1
fi

# --- Build the isolated temp root ---
TMPROOT="$(mktemp -d "${TMPDIR:-/tmp}/batch-admit-test.XXXXXX")"

cleanup() {
  [ -n "${TMPROOT:-}" ] && [ -d "$TMPROOT" ] && rm -rf "$TMPROOT"
}
trap cleanup EXIT

mkdir -p "$TMPROOT/.claude/scripts/lib"
mkdir -p "$TMPROOT/specs/.sessions"
mkdir -p "$TMPROOT/.claude/context/reference"
cp "$SRC_SCRIPTS_DIR/orchestrate-batch-admit.sh" "$TMPROOT/.claude/scripts/orchestrate-batch-admit.sh"
cp "$SRC_SCRIPTS_DIR/deploy-root-guard.sh" "$TMPROOT/.claude/scripts/deploy-root-guard.sh"
cp "$SRC_SCRIPTS_DIR/task-lock.sh" "$TMPROOT/.claude/scripts/task-lock.sh"
cp "$SRC_SCRIPTS_DIR/lib/file-scope-overlap.sh" "$TMPROOT/.claude/scripts/lib/file-scope-overlap.sh"
cp "$SRC_SCRIPTS_DIR/lib/common.sh" "$TMPROOT/.claude/scripts/lib/common.sh"
cp "$SRC_SCRIPTS_DIR/lib/task-lookup-lib.sh" "$TMPROOT/.claude/scripts/lib/task-lookup-lib.sh"
chmod +x "$TMPROOT/.claude/scripts/orchestrate-batch-admit.sh" "$TMPROOT/.claude/scripts/task-lock.sh"
if [ -f "$SRC_SCRIPTS_DIR/../context/reference/orchestrator-critical-paths.json" ]; then
  cp "$SRC_SCRIPTS_DIR/../context/reference/orchestrator-critical-paths.json" "$TMPROOT/.claude/context/reference/orchestrator-critical-paths.json"
fi
if [ -f "$SRC_SCRIPTS_DIR/../context/reference/shared-record-paths.json" ]; then
  cp "$SRC_SCRIPTS_DIR/../context/reference/shared-record-paths.json" "$TMPROOT/.claude/context/reference/shared-record-paths.json"
fi

BA="$TMPROOT/.claude/scripts/orchestrate-batch-admit.sh"
STATE_FILE="$TMPROOT/specs/state.json"

# =============================================================================
# Case 1/Case 2 fixture: four non-terminal, non-self-modifying candidates A < B < C < D, no
# dependencies[] edges. A and C share one path ("scope/a"); C and D share a DIFFERENT path
# ("scope/c"); D overlaps neither A nor B; B is scope-disjoint from all three.
# =============================================================================
NUM_A=101
NUM_B=102
NUM_C=103
NUM_D=104

cat > "$STATE_FILE" << EOF
{
  "next_project_number": 1000,
  "active_projects": [
    {"project_number": $NUM_A, "project_name": "chain_a", "status": "not_started", "task_type": "general", "file_scope": ["scope/a"], "dependencies": []},
    {"project_number": $NUM_B, "project_name": "chain_b", "status": "not_started", "task_type": "general", "file_scope": ["scope/b"], "dependencies": []},
    {"project_number": $NUM_C, "project_name": "chain_c", "status": "not_started", "task_type": "general", "file_scope": ["scope/a", "scope/c"], "dependencies": []},
    {"project_number": $NUM_D, "project_name": "chain_d", "status": "not_started", "task_type": "general", "file_scope": ["scope/c", "scope/d"], "dependencies": []}
  ]
}
EOF

common_test_info "Fixture built at $TMPROOT (A=$NUM_A B=$NUM_B C=$NUM_C D=$NUM_D)"

# =============================================================================
# Case 1: the reported chain. A admits (no lower-numbered collision). C defers on A
# (in_batch, colliding_task_number == A) -- correct both before and after the fix. D must ADMIT:
# its only overlap is with C, and C itself is deferring this cycle (not admitted), so D is not
# blocked by a peer that will never actually dispatch. Pre-fix, D incorrectly defers on C (the
# in_batch predicate tested only "C is lower-numbered and in the argument list", never whether C
# itself was admitted) -- this assertion is the red baseline this suite starts against.
# =============================================================================
out1=$("$BA" --invocation-count 4 "$NUM_A" "$NUM_B" "$NUM_C" "$NUM_D" 2>/dev/null)
v1_a=$(echo "$out1" | jq -c "select(.task_number == $NUM_A)")
v1_b=$(echo "$out1" | jq -c "select(.task_number == $NUM_B)")
v1_c=$(echo "$out1" | jq -c "select(.task_number == $NUM_C)")
v1_d=$(echo "$out1" | jq -c "select(.task_number == $NUM_D)")

c1_ok=true
[ "$(echo "$v1_a" | jq -r '.decision')" = "admit" ] || { c1_ok=false; common_test_info "1: A did not admit: $v1_a"; }
[ "$(echo "$v1_b" | jq -r '.decision')" = "admit" ] || { c1_ok=false; common_test_info "1: B did not admit: $v1_b"; }
[ "$(echo "$v1_c" | jq -r '.decision')" = "defer" ] || { c1_ok=false; common_test_info "1: C did not defer: $v1_c"; }
[ "$(echo "$v1_c" | jq -r '.defer_reason // empty')" = "file_scope_collision" ] || { c1_ok=false; common_test_info "1: C's defer_reason was not file_scope_collision: $v1_c"; }
[ "$(echo "$v1_c" | jq -r '.collision_scope // empty')" = "in_batch" ] || { c1_ok=false; common_test_info "1: C's collision_scope was not in_batch: $v1_c"; }
[ "$(echo "$v1_c" | jq -r '.colliding_task_number // empty')" = "$NUM_A" ] || { c1_ok=false; common_test_info "1: C's colliding_task_number was not A ($NUM_A): $v1_c"; }
[ "$(echo "$v1_d" | jq -r '.decision')" = "admit" ] || { c1_ok=false; common_test_info "1: D did not admit despite its only collision (C) being itself deferred this cycle -- this is the reported defect: $v1_d"; }
if [ "$c1_ok" = true ]; then
  common_test_pass "1: A admits, C defers on A (in_batch), D admits despite overlapping only the deferring C"
else
  common_test_fail "1: reported A/C/D chain case failed (see INFO lines above)"
fi

# =============================================================================
# Case 2: output-ordering contract. Positional arguments passed out of ascending order (D C A B)
# must still be emitted in EXACTLY that caller-argument order -- the admitted-set walk computes
# decisions in ascending project_number order internally, but NDJSON emission must not leak that
# internal ordering.
# =============================================================================
out2=$("$BA" --invocation-count 4 "$NUM_D" "$NUM_C" "$NUM_A" "$NUM_B" 2>/dev/null)
seq2=$(echo "$out2" | jq -r '.task_number' | paste -sd, -)
expected_seq2="$NUM_D,$NUM_C,$NUM_A,$NUM_B"
c2_ok=true
[ "$seq2" = "$expected_seq2" ] || { c2_ok=false; common_test_info "2: emitted task_number sequence was '$seq2', expected '$expected_seq2'"; }
if [ "$c2_ok" = true ]; then
  common_test_pass "2: NDJSON emission preserves caller-argument order for out-of-ascending-order arguments (D C A B)"
else
  common_test_fail "2: output-ordering contract case failed (see INFO lines above)"
fi

# =============================================================================
# Case 3 (symmetry across defer reasons): a self-modification-caused defer must ALSO keep a
# lower-numbered in-batch peer out of the admitted set -- the narrowing is uniform across
# defer_reason values, not special-cased to file_scope_collision alone. A_sm is the designated
# self-modifying candidate (lowest self-modifying number this cycle) and admits; B_sm is a
# co-dispatched self-modifying candidate that defers on the tie-breaker; C_sm is NOT
# self-modifying and overlaps only B_sm's ORDINARY (non-critical) file_scope entry. C_sm must
# admit despite B_sm being lower-numbered and in-batch, because B_sm itself deferred.
# Guarded: skipped gracefully if orchestrator-critical-paths.json is absent or empty in this
# fixture tree, mirroring test-conflict-predicate.sh's Case 2.4 precedent.
# =============================================================================
if [ -f "$TMPROOT/.claude/context/reference/orchestrator-critical-paths.json" ]; then
  crit_path=$(jq -r '(.scope_roots[0] // "") as $r | (.critical_paths[0].path // "") as $p | if $r != "" and $p != "" then ($r + "/" + $p) else "" end' "$TMPROOT/.claude/context/reference/orchestrator-critical-paths.json" 2>/dev/null)
  if [ -n "$crit_path" ]; then
    NUM_A_SM=205
    NUM_B_SM=206
    NUM_C_SM=207
    sm_json=$(jq \
      --argjson na "$NUM_A_SM" --argjson nb "$NUM_B_SM" --argjson nc "$NUM_C_SM" \
      --arg cp "$crit_path" \
      '.active_projects += [
        {"project_number": $na, "project_name": "sm_designated", "status": "not_started", "task_type": "meta", "file_scope": [$cp], "dependencies": []},
        {"project_number": $nb, "project_name": "sm_nondesignated", "status": "not_started", "task_type": "meta", "file_scope": [$cp, "scope/shared"], "dependencies": []},
        {"project_number": $nc, "project_name": "sm_overlap_victim", "status": "not_started", "task_type": "general", "file_scope": ["scope/shared"], "dependencies": []}
      ]' "$STATE_FILE")
    echo "$sm_json" > "$STATE_FILE"

    out3=$("$BA" --invocation-count 3 "$NUM_A_SM" "$NUM_B_SM" "$NUM_C_SM" 2>/dev/null)
    v3_a=$(echo "$out3" | jq -c "select(.task_number == $NUM_A_SM)")
    v3_b=$(echo "$out3" | jq -c "select(.task_number == $NUM_B_SM)")
    v3_c=$(echo "$out3" | jq -c "select(.task_number == $NUM_C_SM)")

    c3_ok=true
    [ "$(echo "$v3_a" | jq -r '.decision')" = "admit" ] || { c3_ok=false; common_test_info "3: designated self-modifying A_sm did not admit: $v3_a"; }
    [ "$(echo "$v3_b" | jq -r '.decision')" = "defer" ] || { c3_ok=false; common_test_info "3: non-designated self-modifying B_sm did not defer: $v3_b"; }
    [ "$(echo "$v3_b" | jq -r '.defer_reason // empty')" = "self_modifying" ] || { c3_ok=false; common_test_info "3: B_sm's defer_reason was not self_modifying: $v3_b"; }
    [ "$(echo "$v3_c" | jq -r '.decision')" = "admit" ] || { c3_ok=false; common_test_info "3: C_sm did not admit despite overlapping only the deferring (self_modifying) B_sm -- narrowing must be uniform across defer reasons: $v3_c"; }
    if [ "$c3_ok" = true ]; then
      common_test_pass "3: a self_modifying-caused defer also keeps a lower-numbered in-batch peer out of the admitted set"
    else
      common_test_fail "3: defer-reason-symmetry case failed (see INFO lines above)"
    fi

    jq --argjson na "$NUM_A_SM" --argjson nb "$NUM_B_SM" --argjson nc "$NUM_C_SM" \
      '.active_projects |= map(select(.project_number != $na and .project_number != $nb and .project_number != $nc))' \
      "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"
  else
    common_test_info "3: SKIPPED -- orchestrator-critical-paths.json present but empty scope_roots/critical_paths"
  fi
else
  common_test_info "3: SKIPPED -- orchestrator-critical-paths.json not found in fixture tree"
fi

# =============================================================================
# Fixture case: IN-BATCH-ABSENCE -- 8 non-terminal co-dispatched candidates, every one with an
# absent file_scope (missing key, literal null, or empty array -- all three sub-states mixed).
# Reproduces the observed 8-task in-batch incident: orchestrate-batch-admit.sh currently admits
# all 8 with zero defers, because the absent-scope early-exit branch short-circuits before the
# collision scan (or any new absent-scope-aware defer) ever runs.
# =============================================================================
NUM_IA1=301
NUM_IA2=302
NUM_IA3=303
NUM_IA4=304
NUM_IA5=305
NUM_IA6=306
NUM_IA7=307
NUM_IA8=308

ia_json=$(jq \
  --argjson n1 "$NUM_IA1" --argjson n2 "$NUM_IA2" --argjson n3 "$NUM_IA3" --argjson n4 "$NUM_IA4" \
  --argjson n5 "$NUM_IA5" --argjson n6 "$NUM_IA6" --argjson n7 "$NUM_IA7" --argjson n8 "$NUM_IA8" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "ia_missing_1", "status": "not_started", "task_type": "general", "dependencies": []},
    {"project_number": $n2, "project_name": "ia_null_1", "status": "not_started", "task_type": "general", "file_scope": null, "dependencies": []},
    {"project_number": $n3, "project_name": "ia_empty_1", "status": "not_started", "task_type": "general", "file_scope": [], "dependencies": []},
    {"project_number": $n4, "project_name": "ia_missing_2", "status": "not_started", "task_type": "general", "dependencies": []},
    {"project_number": $n5, "project_name": "ia_null_2", "status": "not_started", "task_type": "general", "file_scope": null, "dependencies": []},
    {"project_number": $n6, "project_name": "ia_empty_2", "status": "not_started", "task_type": "general", "file_scope": [], "dependencies": []},
    {"project_number": $n7, "project_name": "ia_missing_3", "status": "not_started", "task_type": "general", "dependencies": []},
    {"project_number": $n8, "project_name": "ia_null_3", "status": "not_started", "task_type": "general", "file_scope": null, "dependencies": []}
  ]' "$STATE_FILE")
echo "$ia_json" > "$STATE_FILE"

# TDD red/green convention (see this suite's header): this assertion checks the TARGET
# post-fix posture from the start -- exactly one admit (the lowest-numbered candidate) and seven
# `absent_file_scope` defers, each naming the admitted candidate as `designated_absent_candidate`
# and carrying none of the file_scope_collision-only fields. It is EXPECTED TO FAIL against
# today's unmodified script (which currently admits all 8, zero defers -- the
# Logos/Verification 8-task incident) and is expected to start PASSING once Phase 3 lands the
# designated-absent-candidate tie-breaker and the new defer_reason. Not yet flipped by any later
# phase -- this IS the final-form assertion.
out_ia=$("$BA" --invocation-count 8 "$NUM_IA1" "$NUM_IA2" "$NUM_IA3" "$NUM_IA4" "$NUM_IA5" "$NUM_IA6" "$NUM_IA7" "$NUM_IA8" 2>/dev/null)
ia_admit_count=$(echo "$out_ia" | jq -r '.decision' | grep -c '^admit$' || true)
ia_defer_count=$(echo "$out_ia" | jq -r '.decision' | grep -c '^defer$' || true)
ia_admit_task=$(echo "$out_ia" | jq -r 'select(.decision == "admit") | .task_number')
ia_wrong_reason=$(echo "$out_ia" | jq -r 'select(.decision == "defer") | select(.defer_reason != "absent_file_scope") | .task_number' | grep -c . || true)
ia_stray_collision_fields=$(echo "$out_ia" | jq -r 'select(.decision == "defer") | select(has("colliding_task_number") or has("overlapping_path") or has("collision_scope") or has("corroborated_by")) | .task_number' | grep -c . || true)
ia_designated_mismatch=$(echo "$out_ia" | jq -r --argjson expect "$NUM_IA1" 'select(.decision == "defer") | select((.designated_absent_candidate // -1) != $expect) | .task_number' | grep -c . || true)

ia_ok=true
[ "$ia_admit_count" = "1" ] || { ia_ok=false; common_test_info "IN-BATCH-ABSENCE: expected 1 admit, got $ia_admit_count (out: $out_ia)"; }
[ "$ia_defer_count" = "7" ] || { ia_ok=false; common_test_info "IN-BATCH-ABSENCE: expected 7 defers, got $ia_defer_count (out: $out_ia)"; }
[ "$ia_admit_task" = "$NUM_IA1" ] || { ia_ok=false; common_test_info "IN-BATCH-ABSENCE: expected the lowest-numbered candidate ($NUM_IA1) to admit, got '$ia_admit_task' (out: $out_ia)"; }
[ "$ia_wrong_reason" = "0" ] || { ia_ok=false; common_test_info "IN-BATCH-ABSENCE: $ia_wrong_reason defer(s) lacked defer_reason == absent_file_scope (out: $out_ia)"; }
[ "$ia_stray_collision_fields" = "0" ] || { ia_ok=false; common_test_info "IN-BATCH-ABSENCE: $ia_stray_collision_fields defer(s) carried a file_scope_collision-only field (out: $out_ia)"; }
[ "$ia_designated_mismatch" = "0" ] || { ia_ok=false; common_test_info "IN-BATCH-ABSENCE: $ia_designated_mismatch defer(s) named the wrong designated_absent_candidate (expected $NUM_IA1) (out: $out_ia)"; }
if [ "$ia_ok" = true ]; then
  common_test_pass "IN-BATCH-ABSENCE: lowest-numbered absent-scope candidate admits, the other 7 defer with absent_file_scope (the Logos/Verification 8-task incident)"
else
  common_test_fail "IN-BATCH-ABSENCE: target-posture assertion failed -- EXPECTED until Phase 3 lands the absent_file_scope defer_reason (see INFO lines above)"
fi

jq --argjson n1 "$NUM_IA1" --argjson n2 "$NUM_IA2" --argjson n3 "$NUM_IA3" --argjson n4 "$NUM_IA4" \
   --argjson n5 "$NUM_IA5" --argjson n6 "$NUM_IA6" --argjson n7 "$NUM_IA7" --argjson n8 "$NUM_IA8" \
  '.active_projects |= map(select(
      .project_number != $n1 and .project_number != $n2 and .project_number != $n3 and
      .project_number != $n4 and .project_number != $n5 and .project_number != $n6 and
      .project_number != $n7 and .project_number != $n8
    ))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# Fixture case: CROSS-BATCH-ABSENCE -- one absent-scope candidate, one OUT-OF-BATCH task
# (status "implementing", broad declared scope) that is NOT a positional argument. Reproduces
# the cross-session incident: the current bare admit carries no advisory naming the suppressed
# overlap because the absent-scope early-exit branch never reaches the collision scan at all.
# =============================================================================
NUM_CBA=309
NUM_CBA_OTHER=310

cba_json=$(jq \
  --argjson nc "$NUM_CBA" --argjson no "$NUM_CBA_OTHER" \
  '.active_projects += [
    {"project_number": $nc, "project_name": "cba_candidate", "status": "not_started", "task_type": "general", "dependencies": []},
    {"project_number": $no, "project_name": "cba_other_broad_scope", "status": "implementing", "task_type": "general", "file_scope": ["FormalSystem/", "Tests/", "docs/", "typst/", "README.md"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$cba_json" > "$STATE_FILE"

# TDD red/green convention: checks the TARGET post-fix posture (decision stays "admit" -- this
# is the deliberate advisory-only ruling, never blocking -- but the verdict must additionally
# carry absent_scope_advisory naming the missing_key sub-state and no defer_reason). EXPECTED TO
# FAIL against today's unmodified script (the field does not exist yet) and expected to start
# PASSING once Phase 2 lands the advisory field.
out_cba=$("$BA" --invocation-count 1 "$NUM_CBA" 2>/dev/null)
v_cba=$(echo "$out_cba" | jq -c "select(.task_number == $NUM_CBA)")

cba_ok=true
[ "$(echo "$v_cba" | jq -r '.decision')" = "admit" ] || { cba_ok=false; common_test_info "CROSS-BATCH-ABSENCE: candidate did not admit: $v_cba"; }
[ "$(echo "$v_cba" | jq -r '.absent_scope_advisory.scope_state // "MISSING"')" = "missing_key" ] || { cba_ok=false; common_test_info "CROSS-BATCH-ABSENCE: absent_scope_advisory.scope_state was not \"missing_key\": $v_cba"; }
[ "$(echo "$v_cba" | jq -r 'has("defer_reason")')" = "false" ] || { cba_ok=false; common_test_info "CROSS-BATCH-ABSENCE: unexpectedly carries defer_reason (this ruling never blocks cross-batch absence): $v_cba"; }
if [ "$cba_ok" = true ]; then
  common_test_pass "CROSS-BATCH-ABSENCE: absent-scope candidate admits (deliberate advisory-only ruling) carrying absent_scope_advisory naming the missing_key sub-state (the BimodalLogic cross-batch incident)"
else
  common_test_fail "CROSS-BATCH-ABSENCE: target-posture assertion failed -- EXPECTED until Phase 2 lands the absent_scope_advisory field (see INFO lines above)"
fi

jq --argjson nc "$NUM_CBA" --argjson no "$NUM_CBA_OTHER" \
  '.active_projects |= map(select(.project_number != $nc and .project_number != $no))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# Fixture case: SOLO-SELF-MOD-CROSS-SESSION -- a solo self-modifying candidate whose verdict
# today carries NO cross-session collision result even when a live foreign session's covered
# scope overlaps it (the absorbed cross-session-blindness probe: two live registered sessions
# whose covered scopes overlap, each pinned to this test script's OWN pid via --pid $$ so
# session_liveness reports "pid-alive" for the full duration of this suite). Guarded exactly like
# Case 3 above: skipped gracefully if orchestrator-critical-paths.json is absent or empty in this
# fixture tree.
# =============================================================================
if [ -f "$TMPROOT/.claude/context/reference/orchestrator-critical-paths.json" ]; then
  crit_path_scs=$(jq -r '(.scope_roots[0] // "") as $r | (.critical_paths[0].path // "") as $p | if $r != "" and $p != "" then ($r + "/" + $p) else "" end' "$TMPROOT/.claude/context/reference/orchestrator-critical-paths.json" 2>/dev/null)
  if [ -n "$crit_path_scs" ]; then
    NUM_SCS_CAND=320
    NUM_SCS_FOREIGN_TASK=321

    scs_json=$(jq \
      --argjson ncand "$NUM_SCS_CAND" --argjson nforeign "$NUM_SCS_FOREIGN_TASK" \
      --arg cp "$crit_path_scs" \
      '.active_projects += [
        {"project_number": $ncand, "project_name": "scs_candidate", "status": "not_started", "task_type": "meta", "file_scope": [$cp], "dependencies": []},
        {"project_number": $nforeign, "project_name": "scs_foreign_covered", "status": "not_started", "task_type": "meta", "file_scope": [$cp], "dependencies": []}
      ]' "$STATE_FILE")
    echo "$scs_json" > "$STATE_FILE"

    OWN_SID="sess_scsowntest_000001"
    FOREIGN_SID="sess_scsforeigntest_000002"
    "$TMPROOT/.claude/scripts/task-lock.sh" session-register "$OWN_SID" "/orchestrate $NUM_SCS_CAND" "$NUM_SCS_CAND" --pid $$ >/dev/null 2>&1 || true
    "$TMPROOT/.claude/scripts/task-lock.sh" session-register "$FOREIGN_SID" "/orchestrate $NUM_SCS_FOREIGN_TASK" "$NUM_SCS_FOREIGN_TASK" --pid $$ >/dev/null 2>&1 || true

    # TDD red/green convention: checks the TARGET post-fix posture (decision stays "admit",
    # self_modifying stays true -- this fix never changes the decision -- but the verdict must
    # additionally carry cross_session_hazard naming the foreign session and the overlapping
    # path). EXPECTED TO FAIL against today's unmodified script (the field does not exist yet)
    # and expected to start PASSING once Phase 4 lands it.
    out_scs=$("$BA" --invocation-count 1 --session-id "$OWN_SID" "$NUM_SCS_CAND" 2>/dev/null)
    v_scs=$(echo "$out_scs" | jq -c "select(.task_number == $NUM_SCS_CAND)")

    scs_ok=true
    [ "$(echo "$v_scs" | jq -r '.decision')" = "admit" ] || { scs_ok=false; common_test_info "SOLO-SELF-MOD-CROSS-SESSION: did not admit: $v_scs"; }
    [ "$(echo "$v_scs" | jq -r '.self_modifying')" = "true" ] || { scs_ok=false; common_test_info "SOLO-SELF-MOD-CROSS-SESSION: self_modifying was not true: $v_scs"; }
    [ "$(echo "$v_scs" | jq -r '.cross_session_hazard.session_id // "MISSING"')" = "$FOREIGN_SID" ] || { scs_ok=false; common_test_info "SOLO-SELF-MOD-CROSS-SESSION: cross_session_hazard.session_id did not name the foreign session ($FOREIGN_SID): $v_scs"; }
    [ "$(echo "$v_scs" | jq -r '.cross_session_hazard.overlapping_path // "MISSING"')" = "$crit_path_scs" ] || { scs_ok=false; common_test_info "SOLO-SELF-MOD-CROSS-SESSION: cross_session_hazard.overlapping_path did not name $crit_path_scs: $v_scs"; }
    [ "$(echo "$v_scs" | jq -r 'has("defer_reason")')" = "false" ] || { scs_ok=false; common_test_info "SOLO-SELF-MOD-CROSS-SESSION: unexpectedly carries defer_reason (a solo self-modifying candidate must never defer): $v_scs"; }
    if [ "$scs_ok" = true ]; then
      common_test_pass "SOLO-SELF-MOD-CROSS-SESSION: solo self-modifying candidate admits carrying cross_session_hazard naming the foreign session's overlapping covered scope (the cross-session-blindness probe)"
    else
      common_test_fail "SOLO-SELF-MOD-CROSS-SESSION: target-posture assertion failed -- EXPECTED until Phase 4 lands the cross_session_hazard field (see INFO lines above)"
    fi

    rm -f "$TMPROOT/specs/.sessions/${OWN_SID}.json" "$TMPROOT/specs/.sessions/${FOREIGN_SID}.json" 2>/dev/null || true
    jq --argjson ncand "$NUM_SCS_CAND" --argjson nforeign "$NUM_SCS_FOREIGN_TASK" \
      '.active_projects |= map(select(.project_number != $ncand and .project_number != $nforeign))' \
      "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

    # ===========================================================================
    # Negative case: two live sessions whose covered scopes do NOT overlap -> no
    # cross_session_hazard field at all (absent, not null).
    # ===========================================================================
    NUM_SCS_NEG_CAND=322
    NUM_SCS_NEG_FOREIGN_TASK=323
    scs_neg_json=$(jq \
      --argjson ncand "$NUM_SCS_NEG_CAND" --argjson nforeign "$NUM_SCS_NEG_FOREIGN_TASK" \
      --arg cp "$crit_path_scs" \
      '.active_projects += [
        {"project_number": $ncand, "project_name": "scs_neg_candidate", "status": "not_started", "task_type": "meta", "file_scope": [$cp], "dependencies": []},
        {"project_number": $nforeign, "project_name": "scs_neg_foreign_disjoint", "status": "not_started", "task_type": "general", "file_scope": ["scope/unrelated-to-scs-neg"], "dependencies": []}
      ]' "$STATE_FILE")
    echo "$scs_neg_json" > "$STATE_FILE"

    NEG_OWN_SID="sess_scsnegowntest_0001"
    NEG_FOREIGN_SID="sess_scsnegforeigntest_0002"
    "$TMPROOT/.claude/scripts/task-lock.sh" session-register "$NEG_OWN_SID" "/orchestrate $NUM_SCS_NEG_CAND" "$NUM_SCS_NEG_CAND" --pid $$ >/dev/null 2>&1 || true
    "$TMPROOT/.claude/scripts/task-lock.sh" session-register "$NEG_FOREIGN_SID" "/orchestrate $NUM_SCS_NEG_FOREIGN_TASK" "$NUM_SCS_NEG_FOREIGN_TASK" --pid $$ >/dev/null 2>&1 || true

    out_scs_neg=$("$BA" --invocation-count 1 --session-id "$NEG_OWN_SID" "$NUM_SCS_NEG_CAND" 2>/dev/null)
    v_scs_neg=$(echo "$out_scs_neg" | jq -c "select(.task_number == $NUM_SCS_NEG_CAND)")

    scs_neg_ok=true
    [ "$(echo "$v_scs_neg" | jq -r '.decision')" = "admit" ] || { scs_neg_ok=false; common_test_info "SOLO-SELF-MOD-NO-CROSS-SESSION-OVERLAP: did not admit: $v_scs_neg"; }
    [ "$(echo "$v_scs_neg" | jq -r 'has("cross_session_hazard")')" = "false" ] || { scs_neg_ok=false; common_test_info "SOLO-SELF-MOD-NO-CROSS-SESSION-OVERLAP: unexpectedly carries cross_session_hazard with no overlapping foreign session: $v_scs_neg"; }
    if [ "$scs_neg_ok" = true ]; then
      common_test_pass "SOLO-SELF-MOD-NO-CROSS-SESSION-OVERLAP: no cross_session_hazard when the foreign session's covered scope does not overlap"
    else
      common_test_fail "SOLO-SELF-MOD-NO-CROSS-SESSION-OVERLAP: negative-case assertion failed (see INFO lines above)"
    fi

    rm -f "$TMPROOT/specs/.sessions/${NEG_OWN_SID}.json" "$TMPROOT/specs/.sessions/${NEG_FOREIGN_SID}.json" 2>/dev/null || true
    jq --argjson ncand "$NUM_SCS_NEG_CAND" --argjson nforeign "$NUM_SCS_NEG_FOREIGN_TASK" \
      '.active_projects |= map(select(.project_number != $ncand and .project_number != $nforeign))' \
      "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

    # ===========================================================================
    # Degradation case: --session-id omitted -> the existing D6 loud stderr line fires and no
    # cross_session_hazard can appear (D6 behavior unchanged by this phase).
    # ===========================================================================
    NUM_SCS_DEG_CAND=324
    NUM_SCS_DEG_FOREIGN_TASK=325
    scs_deg_json=$(jq \
      --argjson ncand "$NUM_SCS_DEG_CAND" --argjson nforeign "$NUM_SCS_DEG_FOREIGN_TASK" \
      --arg cp "$crit_path_scs" \
      '.active_projects += [
        {"project_number": $ncand, "project_name": "scs_deg_candidate", "status": "not_started", "task_type": "meta", "file_scope": [$cp], "dependencies": []},
        {"project_number": $nforeign, "project_name": "scs_deg_foreign_covered", "status": "not_started", "task_type": "meta", "file_scope": [$cp], "dependencies": []}
      ]' "$STATE_FILE")
    echo "$scs_deg_json" > "$STATE_FILE"

    DEG_FOREIGN_SID="sess_scsdegforeigntest_0003"
    "$TMPROOT/.claude/scripts/task-lock.sh" session-register "$DEG_FOREIGN_SID" "/orchestrate $NUM_SCS_DEG_FOREIGN_TASK" "$NUM_SCS_DEG_FOREIGN_TASK" --pid $$ >/dev/null 2>&1 || true

    scs_deg_stderr=$("$BA" --invocation-count 1 "$NUM_SCS_DEG_CAND" 2>&1 1>/dev/null)
    out_scs_deg=$("$BA" --invocation-count 1 "$NUM_SCS_DEG_CAND" 2>/dev/null)
    v_scs_deg=$(echo "$out_scs_deg" | jq -c "select(.task_number == $NUM_SCS_DEG_CAND)")

    scs_deg_ok=true
    [ "$(echo "$v_scs_deg" | jq -r '.decision')" = "admit" ] || { scs_deg_ok=false; common_test_info "SOLO-SELF-MOD-SESSION-ID-OMITTED: did not admit: $v_scs_deg"; }
    [ "$(echo "$v_scs_deg" | jq -r 'has("cross_session_hazard")')" = "false" ] || { scs_deg_ok=false; common_test_info "SOLO-SELF-MOD-SESSION-ID-OMITTED: unexpectedly carries cross_session_hazard with --session-id omitted: $v_scs_deg"; }
    case "$scs_deg_stderr" in
      *"--session-id not supplied"*) ;;
      *) scs_deg_ok=false; common_test_info "SOLO-SELF-MOD-SESSION-ID-OMITTED: D6 loud stderr line did not fire: $scs_deg_stderr" ;;
    esac
    if [ "$scs_deg_ok" = true ]; then
      common_test_pass "SOLO-SELF-MOD-SESSION-ID-OMITTED: --session-id omitted still fires the D6 degradation line and carries no cross_session_hazard"
    else
      common_test_fail "SOLO-SELF-MOD-SESSION-ID-OMITTED: degradation-case assertion failed (see INFO lines above)"
    fi

    rm -f "$TMPROOT/specs/.sessions/${DEG_FOREIGN_SID}.json" 2>/dev/null || true
    jq --argjson ncand "$NUM_SCS_DEG_CAND" --argjson nforeign "$NUM_SCS_DEG_FOREIGN_TASK" \
      '.active_projects |= map(select(.project_number != $ncand and .project_number != $nforeign))' \
      "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"
  else
    common_test_info "SOLO-SELF-MOD-CROSS-SESSION: SKIPPED -- orchestrator-critical-paths.json present but empty scope_roots/critical_paths"
  fi
else
  common_test_info "SOLO-SELF-MOD-CROSS-SESSION: SKIPPED -- orchestrator-critical-paths.json not found in fixture tree"
fi

# =============================================================================
# Fixture case: PHASE-EXEMPT-ABSENCE -- an absent-scope candidate co-dispatched with a second,
# ordinary candidate under a --phase-map mapping it to "plan". This case is NOT a red baseline:
# the current script's absent-scope early-exit branch admits unconditionally regardless of
# --phase-map or --invocation-count, so it is already green today. It MUST stay green across
# every later phase in this plan -- the false-positive guard that a research/plan dispatch should
# never be blocked merely because its IMPLEMENTATION footprint happens to be absent/declared.
# =============================================================================
NUM_PEA=330
NUM_PEA2=331

pea_json=$(jq \
  --argjson np "$NUM_PEA" --argjson np2 "$NUM_PEA2" \
  '.active_projects += [
    {"project_number": $np, "project_name": "pea_candidate", "status": "not_started", "task_type": "general", "dependencies": []},
    {"project_number": $np2, "project_name": "pea_sibling", "status": "not_started", "task_type": "general", "file_scope": ["scope/pea2"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$pea_json" > "$STATE_FILE"

out_pea=$("$BA" --invocation-count 2 --phase-map "${NUM_PEA}:plan" "$NUM_PEA" "$NUM_PEA2" 2>/dev/null)
v_pea=$(echo "$out_pea" | jq -c "select(.task_number == $NUM_PEA)")

pea_ok=true
[ "$(echo "$v_pea" | jq -r '.decision')" = "admit" ] || { pea_ok=false; common_test_info "PHASE-EXEMPT-ABSENCE: candidate did not admit: $v_pea"; }
if [ "$pea_ok" = true ]; then
  common_test_pass "PHASE-EXEMPT-ABSENCE: an absent-scope candidate mapped to the plan phase group still admits (forward-looking false-positive guard)"
else
  common_test_fail "PHASE-EXEMPT-ABSENCE: false-positive guard failed (see INFO lines above)"
fi

jq --argjson np "$NUM_PEA" --argjson np2 "$NUM_PEA2" \
  '.active_projects |= map(select(.project_number != $np and .project_number != $np2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# Fixture case: SOLO-ABSENT-SCOPE-NON-REGRESSION -- a single absent-scope candidate invoked
# ALONE (--invocation-count 1) must still admit: the absent_file_scope defer requires
# $inv_count > 1 by construction, so a solo absent-scope task is never blocked by this ruling.
# =============================================================================
NUM_SOLO_ABSENT=340

solo_absent_json=$(jq \
  --argjson ns "$NUM_SOLO_ABSENT" \
  '.active_projects += [
    {"project_number": $ns, "project_name": "solo_absent", "status": "not_started", "task_type": "general", "dependencies": []}
  ]' "$STATE_FILE")
echo "$solo_absent_json" > "$STATE_FILE"

out_solo_absent=$("$BA" --invocation-count 1 "$NUM_SOLO_ABSENT" 2>/dev/null)
v_solo_absent=$(echo "$out_solo_absent" | jq -c "select(.task_number == $NUM_SOLO_ABSENT)")

solo_absent_ok=true
[ "$(echo "$v_solo_absent" | jq -r '.decision')" = "admit" ] || { solo_absent_ok=false; common_test_info "SOLO-ABSENT-SCOPE-NON-REGRESSION: candidate did not admit: $v_solo_absent"; }
[ "$(echo "$v_solo_absent" | jq -r 'has("defer_reason")')" = "false" ] || { solo_absent_ok=false; common_test_info "SOLO-ABSENT-SCOPE-NON-REGRESSION: unexpectedly carries defer_reason: $v_solo_absent"; }
if [ "$solo_absent_ok" = true ]; then
  common_test_pass "SOLO-ABSENT-SCOPE-NON-REGRESSION: a solo (invocation-count 1) absent-scope candidate always admits"
else
  common_test_fail "SOLO-ABSENT-SCOPE-NON-REGRESSION: non-regression assertion failed (see INFO lines above)"
fi

jq --argjson ns "$NUM_SOLO_ABSENT" \
  '.active_projects |= map(select(.project_number != $ns))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# Fixture case: schema-literal pin -- exactly ONE assertion in this suite reads the raw $schema
# string value. Every other new assertion added by this phase reads decision/defer_reason/field
# presence only, per this suite's own documented convention (see the header's two-defect list).
# =============================================================================
out_schema=$("$BA" --invocation-count 1 "$NUM_A" 2>/dev/null)
schema_ok=true
# Bumped to v7 in the phase that introduced the whole_tree_claim defer_reason -- see this
# script's own Version History for why that was a version bump, not an additive field (the same
# reasoning recorded for the earlier v6 bump that introduced absent_file_scope).
[ "$(echo "$out_schema" | jq -r '."$schema"')" = "orchestrate-batch-admit-v7" ] || { schema_ok=false; common_test_info "SCHEMA-LITERAL: schema was not v7: $out_schema"; }
if [ "$schema_ok" = true ]; then
  common_test_pass "SCHEMA-LITERAL: \$schema reads orchestrate-batch-admit-v7"
else
  common_test_fail "SCHEMA-LITERAL: schema-literal pin failed (see INFO lines above)"
fi

# =============================================================================
# Fixture case: WHOLE-TREE-CODISPATCH -- two in-batch candidates with STRICTLY DISJOINT real
# file_scope, each ADDITIONALLY declaring the reserved `__WHOLE_TREE__` sentinel, must not be
# co-admitted into the same wave: the higher-numbered candidate must defer against the
# lower-numbered one (itself admitted this cycle), mirroring file_scope_collision's own v5
# in_batch deferral direction, carrying defer_reason "whole_tree_claim" with its own
# claim_sentinel/colliding_task_number/collision_scope fields. TDD red/green convention: this IS
# the final-form target-posture assertion. EXPECTED TO FAIL against today's unmodified script --
# NOT via a false "admit" (both candidates declaring the IDENTICAL literal "__WHOLE_TREE__"
# string already trips the EXISTING file_scope_collision exact-match branch today, since
# scopes_overlap_first's exact-match rule does not special-case the sentinel against itself; the
# "inert" claim in the plan's Design Decisions is scoped to "inert against a REAL path", never to
# two instances of the sentinel colliding with each other). Today's verdict is therefore
# decision=defer but with the WRONG defer_reason (file_scope_collision, overlapping_path
# "__WHOLE_TREE__") and none of the new fields -- still unambiguously RED against this fixture's
# assertions. This is a genuine design tension for Phase 4 to resolve, recorded via
# issue-record.sh: a new dimension "evaluated LAST, only on a candidate the three existing
# branches would otherwise ADMIT" cannot fire for this exact case, because the plain exact-match
# collision scan intercepts and defers it first under the wrong reason. Phase 4 must either let
# the whole-tree-claim check run before (or short-circuit) the exact-match scan specifically when
# the colliding entry equals the reserved sentinel, or otherwise reconcile the two branches --
# this fixture's assertions describe the REQUIRED end state, not a prescription for how Phase 4
# gets there.
# =============================================================================
NUM_WT1=401
NUM_WT2=402

wt_codispatch_json=$(jq \
  --argjson n1 "$NUM_WT1" --argjson n2 "$NUM_WT2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "wt_codispatch_lower", "status": "not_started", "task_type": "meta", "file_scope": ["scope/wt1", "__WHOLE_TREE__"], "dependencies": []},
    {"project_number": $n2, "project_name": "wt_codispatch_higher", "status": "not_started", "task_type": "meta", "file_scope": ["scope/wt2", "__WHOLE_TREE__"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$wt_codispatch_json" > "$STATE_FILE"

out_wtc=$("$BA" --invocation-count 2 "$NUM_WT1" "$NUM_WT2" 2>/dev/null)
v_wtc_1=$(echo "$out_wtc" | jq -c "select(.task_number == $NUM_WT1)")
v_wtc_2=$(echo "$out_wtc" | jq -c "select(.task_number == $NUM_WT2)")

wtc_ok=true
[ "$(echo "$v_wtc_1" | jq -r '.decision')" = "admit" ] || { wtc_ok=false; common_test_info "WHOLE-TREE-CODISPATCH: lower-numbered candidate did not admit: $v_wtc_1"; }
[ "$(echo "$v_wtc_2" | jq -r '.decision')" = "defer" ] || { wtc_ok=false; common_test_info "WHOLE-TREE-CODISPATCH: higher-numbered candidate did not defer: $v_wtc_2"; }
[ "$(echo "$v_wtc_2" | jq -r '.defer_reason // empty')" = "whole_tree_claim" ] || { wtc_ok=false; common_test_info "WHOLE-TREE-CODISPATCH: higher-numbered candidate's defer_reason was not whole_tree_claim: $v_wtc_2"; }
[ "$(echo "$v_wtc_2" | jq -r '.collision_scope // empty')" = "in_batch" ] || { wtc_ok=false; common_test_info "WHOLE-TREE-CODISPATCH: collision_scope was not in_batch: $v_wtc_2"; }
[ "$(echo "$v_wtc_2" | jq -r '.colliding_task_number // empty')" = "$NUM_WT1" ] || { wtc_ok=false; common_test_info "WHOLE-TREE-CODISPATCH: colliding_task_number was not the lower-numbered peer ($NUM_WT1): $v_wtc_2"; }
[ "$(echo "$v_wtc_2" | jq -r '.claim_sentinel // empty')" = "__WHOLE_TREE__" ] || { wtc_ok=false; common_test_info "WHOLE-TREE-CODISPATCH: claim_sentinel was not __WHOLE_TREE__: $v_wtc_2"; }
if [ "$wtc_ok" = true ]; then
  common_test_pass "WHOLE-TREE-CODISPATCH: two disjoint-scope sentinel-carrying candidates are not co-admitted (the whole-tree regeneration hazard this task exists to close)"
else
  common_test_fail "WHOLE-TREE-CODISPATCH: target-posture assertion failed -- EXPECTED until Phase 4 lands the whole_tree_claim defer_reason (see INFO lines above)"
fi

jq --argjson n1 "$NUM_WT1" --argjson n2 "$NUM_WT2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# Fixture case: WHOLE-TREE-PHASE-EXEMPT -- the same disjoint-scope sentinel-carrying pair, but the
# higher-numbered candidate is mapped via --phase-map to "plan" (a phase that never regenerates
# the deployed tree). It must ADMIT, same unconditional phase-exemption posture as the
# self_modifying and absent_file_scope branches, while still carrying `whole_tree_claim: true` on
# the verdict -- the "hazard stays visible when not deferred" convention self_modifying already
# uses. EXPECTED TO FAIL against today's unmodified script (the `whole_tree_claim` field does not
# exist yet, though the decision already happens to be "admit" since no competing predicate fires).
# =============================================================================
NUM_WTP1=403
NUM_WTP2=404

wt_phase_json=$(jq \
  --argjson n1 "$NUM_WTP1" --argjson n2 "$NUM_WTP2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "wt_phase_lower", "status": "not_started", "task_type": "meta", "file_scope": ["scope/wtp1", "__WHOLE_TREE__"], "dependencies": []},
    {"project_number": $n2, "project_name": "wt_phase_higher", "status": "not_started", "task_type": "meta", "file_scope": ["scope/wtp2", "__WHOLE_TREE__"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$wt_phase_json" > "$STATE_FILE"

out_wtp=$("$BA" --invocation-count 2 --phase-map "${NUM_WTP2}:plan" "$NUM_WTP1" "$NUM_WTP2" 2>/dev/null)
v_wtp_2=$(echo "$out_wtp" | jq -c "select(.task_number == $NUM_WTP2)")

wtp_ok=true
[ "$(echo "$v_wtp_2" | jq -r '.decision')" = "admit" ] || { wtp_ok=false; common_test_info "WHOLE-TREE-PHASE-EXEMPT: phase-mapped candidate did not admit: $v_wtp_2"; }
[ "$(echo "$v_wtp_2" | jq -r '.whole_tree_claim // false')" = "true" ] || { wtp_ok=false; common_test_info "WHOLE-TREE-PHASE-EXEMPT: whole_tree_claim field was not true on the admitted verdict: $v_wtp_2"; }
if [ "$wtp_ok" = true ]; then
  common_test_pass "WHOLE-TREE-PHASE-EXEMPT: a sentinel-carrying candidate mapped to the plan phase admits, carrying whole_tree_claim: true (hazard stays visible when not deferred)"
else
  common_test_fail "WHOLE-TREE-PHASE-EXEMPT: target-posture assertion failed -- EXPECTED until Phase 4 lands the whole_tree_claim field (see INFO lines above)"
fi

jq --argjson n1 "$NUM_WTP1" --argjson n2 "$NUM_WTP2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# Fixture case: WHOLE-TREE-NO-SENTINEL -- the same disjoint-scope shape, but NEITHER candidate
# declares the sentinel. Both must ADMIT -- the new dimension must never fire on an ordinary task.
# Already green today (control case: no code change can make this fail without also breaking the
# ordinary file_scope_collision disjoint-scope case Case 1 already pins).
# =============================================================================
NUM_WTN1=405
NUM_WTN2=406

wt_nosent_json=$(jq \
  --argjson n1 "$NUM_WTN1" --argjson n2 "$NUM_WTN2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "wt_nosentinel_lower", "status": "not_started", "task_type": "general", "file_scope": ["scope/wtn1"], "dependencies": []},
    {"project_number": $n2, "project_name": "wt_nosentinel_higher", "status": "not_started", "task_type": "general", "file_scope": ["scope/wtn2"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$wt_nosent_json" > "$STATE_FILE"

out_wtn=$("$BA" --invocation-count 2 "$NUM_WTN1" "$NUM_WTN2" 2>/dev/null)
v_wtn_1=$(echo "$out_wtn" | jq -c "select(.task_number == $NUM_WTN1)")
v_wtn_2=$(echo "$out_wtn" | jq -c "select(.task_number == $NUM_WTN2)")

wtn_ok=true
[ "$(echo "$v_wtn_1" | jq -r '.decision')" = "admit" ] || { wtn_ok=false; common_test_info "WHOLE-TREE-NO-SENTINEL: lower-numbered candidate did not admit: $v_wtn_1"; }
[ "$(echo "$v_wtn_2" | jq -r '.decision')" = "admit" ] || { wtn_ok=false; common_test_info "WHOLE-TREE-NO-SENTINEL: higher-numbered candidate did not admit: $v_wtn_2"; }
[ "$(echo "$v_wtn_2" | jq -r 'has("whole_tree_claim")')" = "false" ] || { wtn_ok=false; common_test_info "WHOLE-TREE-NO-SENTINEL: unexpectedly carries whole_tree_claim with no sentinel declared: $v_wtn_2"; }
if [ "$wtn_ok" = true ]; then
  common_test_pass "WHOLE-TREE-NO-SENTINEL: a disjoint-scope pair with no sentinel declared both admit (the new dimension never fires on an ordinary task)"
else
  common_test_fail "WHOLE-TREE-NO-SENTINEL: control-case assertion failed (see INFO lines above)"
fi

jq --argjson n1 "$NUM_WTN1" --argjson n2 "$NUM_WTN2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# Fixture case: WHOLE-TREE-INERT-PATH -- a candidate declaring the sentinel alongside a real path
# must NOT produce a file_scope_collision against a peer declaring only a DIFFERENT real path: a
# slashless token is inert in scopes_overlap_first (no exact match, no "X/" prefix relation
# against any real path). This is a property of the EXISTING predicate, not new code (see the
# plan's Design Decisions), so it is already green today and must stay green after Phase 4.
# =============================================================================
NUM_WTI1=407
NUM_WTI2=408

wt_inert_json=$(jq \
  --argjson n1 "$NUM_WTI1" --argjson n2 "$NUM_WTI2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "wt_inert_sentinel_holder", "status": "not_started", "task_type": "general", "file_scope": ["scope/wti1", "__WHOLE_TREE__"], "dependencies": []},
    {"project_number": $n2, "project_name": "wt_inert_real_path_only", "status": "not_started", "task_type": "general", "file_scope": ["scope/wti2"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$wt_inert_json" > "$STATE_FILE"

out_wti=$("$BA" --invocation-count 2 "$NUM_WTI1" "$NUM_WTI2" 2>/dev/null)
v_wti_1=$(echo "$out_wti" | jq -c "select(.task_number == $NUM_WTI1)")
v_wti_2=$(echo "$out_wti" | jq -c "select(.task_number == $NUM_WTI2)")

wti_ok=true
[ "$(echo "$v_wti_1" | jq -r '.decision')" = "admit" ] || { wti_ok=false; common_test_info "WHOLE-TREE-INERT-PATH: sentinel-holding candidate did not admit: $v_wti_1"; }
[ "$(echo "$v_wti_2" | jq -r '.decision')" = "admit" ] || { wti_ok=false; common_test_info "WHOLE-TREE-INERT-PATH: real-path-only candidate did not admit: $v_wti_2"; }
[ "$(echo "$v_wti_2" | jq -r '.defer_reason // empty')" != "file_scope_collision" ] || { wti_ok=false; common_test_info "WHOLE-TREE-INERT-PATH: a slashless sentinel on the peer incorrectly produced a file_scope_collision: $v_wti_2"; }
if [ "$wti_ok" = true ]; then
  common_test_pass "WHOLE-TREE-INERT-PATH: the reserved sentinel is inert against a peer's disjoint real path under scopes_overlap_first (no false-positive collision)"
else
  common_test_fail "WHOLE-TREE-INERT-PATH: inertness assertion failed (see INFO lines above)"
fi

jq --argjson n1 "$NUM_WTI1" --argjson n2 "$NUM_WTI2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# Fixture case: WHOLE-TREE-REAL-PATH-PRECEDENCE -- a pair of candidates that overlap on BOTH a
# real, shared path AND the reserved `__WHOLE_TREE__` sentinel must still report the real-path
# collision (defer_reason "file_scope_collision", overlapping_path naming the shared path, no
# claim_sentinel field) rather than being relabelled as a bare whole-tree claim. The real-path
# collision is the stronger, more specific finding, and it is the shape that carries an operator
# remedy (--allow-scope-collision, cross_batch only) that a bare whole-tree claim does not. Two
# sub-cases exercise both declaration orderings of the two entries within each candidate's
# file_scope array, since the target posture is that the verdict is independent of that order:
#   - Sub-case A: the shared concrete path declared FIRST in both arrays
#     (["scope/shared", "__WHOLE_TREE__"]). MEASURED pre-fix: already matches the target posture
#     (file_scope_collision fires on the first scan before any sentinel-relabeling branch runs),
#     so this sub-case is green before and after.
#   - Sub-case B: the sentinel declared FIRST in both arrays (["__WHOLE_TREE__",
#     "scope/shared"]). MEASURED pre-fix: the sentinel-relabeling branch intercepts the pair
#     before the real-path comparison is reached, producing defer_reason "whole_tree_claim" with
#     a claim_sentinel field present and no overlapping_path at all -- the declaration-order-
#     dependent masking this fixture exists to close. EXPECTED TO FAIL against the unmodified
#     comparator; closing it is this phase's own deliverable, not a prior phase's.
# =============================================================================
NUM_WTRA1=409
NUM_WTRA2=410
NUM_WTRB1=411
NUM_WTRB2=412

wt_precedence_a_json=$(jq \
  --argjson n1 "$NUM_WTRA1" --argjson n2 "$NUM_WTRA2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "wt_precedence_a_lower", "status": "not_started", "task_type": "meta", "file_scope": ["scope/shared", "__WHOLE_TREE__"], "dependencies": []},
    {"project_number": $n2, "project_name": "wt_precedence_a_higher", "status": "not_started", "task_type": "meta", "file_scope": ["scope/shared", "__WHOLE_TREE__"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$wt_precedence_a_json" > "$STATE_FILE"

out_wtra=$("$BA" --invocation-count 2 "$NUM_WTRA1" "$NUM_WTRA2" 2>/dev/null)
v_wtra_1=$(echo "$out_wtra" | jq -c "select(.task_number == $NUM_WTRA1)")
v_wtra_2=$(echo "$out_wtra" | jq -c "select(.task_number == $NUM_WTRA2)")

wtra_ok=true
[ "$(echo "$v_wtra_1" | jq -r '.decision')" = "admit" ] || { wtra_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case A, concrete first): lower-numbered candidate did not admit: $v_wtra_1"; }
[ "$(echo "$v_wtra_2" | jq -r '.decision')" = "defer" ] || { wtra_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case A, concrete first): higher-numbered candidate did not defer: $v_wtra_2"; }
[ "$(echo "$v_wtra_2" | jq -r '.defer_reason // empty')" = "file_scope_collision" ] || { wtra_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case A, concrete first): defer_reason was not file_scope_collision: $v_wtra_2"; }
[ "$(echo "$v_wtra_2" | jq -r '.overlapping_path // empty')" = "scope/shared" ] || { wtra_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case A, concrete first): overlapping_path was not scope/shared: $v_wtra_2"; }
[ "$(echo "$v_wtra_2" | jq -r '.collision_scope // empty')" = "in_batch" ] || { wtra_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case A, concrete first): collision_scope was not in_batch: $v_wtra_2"; }
[ "$(echo "$v_wtra_2" | jq -r '.colliding_task_number // empty')" = "$NUM_WTRA1" ] || { wtra_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case A, concrete first): colliding_task_number was not the lower-numbered peer ($NUM_WTRA1): $v_wtra_2"; }
[ "$(echo "$v_wtra_2" | jq -r 'has("claim_sentinel")')" = "false" ] || { wtra_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case A, concrete first): unexpectedly carries claim_sentinel on a real-path collision: $v_wtra_2"; }
[ "$(echo "$v_wtra_2" | jq -r '.whole_tree_claim // false')" = "true" ] || { wtra_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case A, concrete first): whole_tree_claim annotation field was not true despite both candidates declaring the sentinel: $v_wtra_2"; }

jq --argjson n1 "$NUM_WTRA1" --argjson n2 "$NUM_WTRA2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

wt_precedence_b_json=$(jq \
  --argjson n1 "$NUM_WTRB1" --argjson n2 "$NUM_WTRB2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "wt_precedence_b_lower", "status": "not_started", "task_type": "meta", "file_scope": ["__WHOLE_TREE__", "scope/shared"], "dependencies": []},
    {"project_number": $n2, "project_name": "wt_precedence_b_higher", "status": "not_started", "task_type": "meta", "file_scope": ["__WHOLE_TREE__", "scope/shared"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$wt_precedence_b_json" > "$STATE_FILE"

out_wtrb=$("$BA" --invocation-count 2 "$NUM_WTRB1" "$NUM_WTRB2" 2>/dev/null)
v_wtrb_1=$(echo "$out_wtrb" | jq -c "select(.task_number == $NUM_WTRB1)")
v_wtrb_2=$(echo "$out_wtrb" | jq -c "select(.task_number == $NUM_WTRB2)")

wtrb_ok=true
[ "$(echo "$v_wtrb_1" | jq -r '.decision')" = "admit" ] || { wtrb_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case B, sentinel first): lower-numbered candidate did not admit: $v_wtrb_1"; }
[ "$(echo "$v_wtrb_2" | jq -r '.decision')" = "defer" ] || { wtrb_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case B, sentinel first): higher-numbered candidate did not defer: $v_wtrb_2"; }
[ "$(echo "$v_wtrb_2" | jq -r '.defer_reason // empty')" = "file_scope_collision" ] || { wtrb_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case B, sentinel first): defer_reason was not file_scope_collision -- MEASURED pre-fix value is whole_tree_claim, the masking this fixture closes: $v_wtrb_2"; }
[ "$(echo "$v_wtrb_2" | jq -r '.overlapping_path // empty')" = "scope/shared" ] || { wtrb_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case B, sentinel first): overlapping_path was not scope/shared -- MEASURED pre-fix this field is absent entirely: $v_wtrb_2"; }
[ "$(echo "$v_wtrb_2" | jq -r '.collision_scope // empty')" = "in_batch" ] || { wtrb_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case B, sentinel first): collision_scope was not in_batch: $v_wtrb_2"; }
[ "$(echo "$v_wtrb_2" | jq -r '.colliding_task_number // empty')" = "$NUM_WTRB1" ] || { wtrb_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case B, sentinel first): colliding_task_number was not the lower-numbered peer ($NUM_WTRB1): $v_wtrb_2"; }
[ "$(echo "$v_wtrb_2" | jq -r 'has("claim_sentinel")')" = "false" ] || { wtrb_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case B, sentinel first): unexpectedly carries claim_sentinel on a real-path collision -- MEASURED pre-fix this field IS present, which is the masking this fixture closes: $v_wtrb_2"; }
[ "$(echo "$v_wtrb_2" | jq -r '.whole_tree_claim // false')" = "true" ] || { wtrb_ok=false; common_test_info "WHOLE-TREE-REAL-PATH-PRECEDENCE (sub-case B, sentinel first): whole_tree_claim annotation field was not true despite both candidates declaring the sentinel: $v_wtrb_2"; }

if [ "$wtra_ok" = true ] && [ "$wtrb_ok" = true ]; then
  common_test_pass "WHOLE-TREE-REAL-PATH-PRECEDENCE: a real-path collision between two sentinel-declaring candidates is reported as file_scope_collision with the concrete overlapping_path in both declaration orderings (no declaration-order-dependent masking into a bare whole-tree claim)"
else
  common_test_fail "WHOLE-TREE-REAL-PATH-PRECEDENCE: target-posture assertion failed in at least one sub-case (see INFO lines above)"
fi

jq --argjson n1 "$NUM_WTRB1" --argjson n2 "$NUM_WTRB2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# FAILED-TASKS fixture: a solo candidate FT1 overlapping a CROSS-BATCH non-terminal task FT2
# ("not_started", never charged a terminal status) on one declared path. FT2 is never a
# positional argument in these cases, so the collision is cross_batch (the stranding scenario
# this flag exists to fix: a task charged to failed_tasks keeps its non-terminal status string
# forever, so without the exclusion it keeps claiming its file_scope against every sibling).
# =============================================================================
NUM_FT1=201
NUM_FT2=202

jq --argjson n1 "$NUM_FT1" --argjson n2 "$NUM_FT2" \
  '.active_projects += [
     {"project_number": $n1, "project_name": "ft_candidate", "status": "not_started", "task_type": "general", "file_scope": ["scope/ft"], "dependencies": []},
     {"project_number": $n2, "project_name": "ft_failed", "status": "implementing", "task_type": "general", "file_scope": ["scope/ft"], "dependencies": []}
   ]' "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# Case FAILED-TASKS-a: without --failed-tasks, FT1 defers file_scope_collision (cross_batch)
# against FT2 -- the pre-fix stranding this flag exists to release.
# =============================================================================
outfta=$("$BA" --invocation-count 1 "$NUM_FT1" 2>/dev/null)
vfta=$(echo "$outfta" | jq -c "select(.task_number == $NUM_FT1)")

ftaok=true
[ "$(echo "$vfta" | jq -r '.decision')" = "defer" ] || { ftaok=false; common_test_info "FAILED-TASKS-a: FT1 did not defer: $vfta"; }
[ "$(echo "$vfta" | jq -r '.defer_reason // empty')" = "file_scope_collision" ] || { ftaok=false; common_test_info "FAILED-TASKS-a: FT1's defer_reason was not file_scope_collision: $vfta"; }
[ "$(echo "$vfta" | jq -r '.collision_scope // empty')" = "cross_batch" ] || { ftaok=false; common_test_info "FAILED-TASKS-a: FT1's collision_scope was not cross_batch: $vfta"; }
[ "$(echo "$vfta" | jq -r '.colliding_task_number // empty')" = "$NUM_FT2" ] || { ftaok=false; common_test_info "FAILED-TASKS-a: FT1's colliding_task_number was not FT2 ($NUM_FT2): $vfta"; }
if [ "$ftaok" = true ]; then
  common_test_pass "FAILED-TASKS-a: a candidate overlapping a non-terminal, non-failed task still defers file_scope_collision"
else
  common_test_fail "FAILED-TASKS-a: baseline deferral case failed (see INFO lines above)"
fi

# =============================================================================
# Case FAILED-TASKS-b: the SAME candidate, with FT2 passed via --failed-tasks, ADMITS -- the
# comparison-set exclusion fires and the stranding is released.
# =============================================================================
outftb=$("$BA" --invocation-count 1 --failed-tasks "$NUM_FT2" "$NUM_FT1" 2>/dev/null)
vftb=$(echo "$outftb" | jq -c "select(.task_number == $NUM_FT1)")

[ "$(echo "$vftb" | jq -r '.decision')" = "admit" ] && common_test_pass "FAILED-TASKS-b: the same candidate with the colliding task passed via --failed-tasks is ADMITTED" \
  || common_test_fail "FAILED-TASKS-b: expected admit with --failed-tasks $NUM_FT2, got: $vftb"

# =============================================================================
# Case FAILED-TASKS-c: omitting --failed-tasks reproduces case (a) exactly, byte for byte.
# =============================================================================
outftc=$("$BA" --invocation-count 1 "$NUM_FT1" 2>/dev/null)
if [ "$outftc" = "$outfta" ]; then
  common_test_pass "FAILED-TASKS-c: omitting --failed-tasks reproduces the baseline deferral verdict exactly"
else
  common_test_fail "FAILED-TASKS-c: omitting --failed-tasks did not reproduce the baseline verdict verbatim -- got: $outftc"
fi

# =============================================================================
# Case FAILED-TASKS-d: a malformed --failed-tasks value is a usage error (exit 2).
# =============================================================================
"$BA" --failed-tasks "abc" "$NUM_FT1" >/dev/null 2>/tmp/ftd-stderr.$$
ftd_rc=$?
rm -f /tmp/ftd-stderr.$$
[ "$ftd_rc" -eq 2 ] && common_test_pass "FAILED-TASKS-d: a malformed --failed-tasks value exits 2" \
  || common_test_fail "FAILED-TASKS-d: expected exit 2 for a malformed --failed-tasks value, got exit $ftd_rc"

jq --argjson n1 "$NUM_FT1" --argjson n2 "$NUM_FT2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# PROGRESS-AWARE-a: a lower-numbered "planned" (NOT in-flight) candidate and a higher-numbered
# "implementing" (in-flight) candidate overlap on one path -- the in-flight one is admitted
# regardless of its higher number, and the planned one defers file_scope_collision citing it.
# =============================================================================
NUM_PA1=501
NUM_PA2=502

pa_json=$(jq --argjson n1 "$NUM_PA1" --argjson n2 "$NUM_PA2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "pa_planned_lower", "status": "planned", "task_type": "general", "file_scope": ["scope/p5a"], "dependencies": []},
    {"project_number": $n2, "project_name": "pa_implementing_higher", "status": "implementing", "task_type": "general", "file_scope": ["scope/p5a"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$pa_json" > "$STATE_FILE"

out_pa=$("$BA" --invocation-count 2 "$NUM_PA1" "$NUM_PA2" 2>/dev/null)
v_pa1=$(echo "$out_pa" | jq -c "select(.task_number == $NUM_PA1)")
v_pa2=$(echo "$out_pa" | jq -c "select(.task_number == $NUM_PA2)")

pa_ok=true
[ "$(echo "$v_pa2" | jq -r '.decision')" = "admit" ] || { pa_ok=false; common_test_info "PROGRESS-AWARE-a: the higher-numbered in-flight candidate did not admit: $v_pa2"; }
[ "$(echo "$v_pa1" | jq -r '.decision')" = "defer" ] || { pa_ok=false; common_test_info "PROGRESS-AWARE-a: the lower-numbered planned candidate did not defer: $v_pa1"; }
[ "$(echo "$v_pa1" | jq -r '.defer_reason // empty')" = "file_scope_collision" ] || { pa_ok=false; common_test_info "PROGRESS-AWARE-a: defer_reason was not file_scope_collision: $v_pa1"; }
[ "$(echo "$v_pa1" | jq -r '.colliding_task_number // empty')" = "$NUM_PA2" ] || { pa_ok=false; common_test_info "PROGRESS-AWARE-a: colliding_task_number was not the higher-numbered in-flight peer ($NUM_PA2): $v_pa1"; }
if [ "$pa_ok" = true ]; then
  common_test_pass "PROGRESS-AWARE-a: a higher-numbered in-flight candidate is admitted over a lower-numbered planned candidate it overlaps"
else
  common_test_fail "PROGRESS-AWARE-a: progress-aware preference case failed (see INFO lines above)"
fi

jq --argjson n1 "$NUM_PA1" --argjson n2 "$NUM_PA2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# PROGRESS-AWARE-b: both candidates in flight -- ascending project_number still wins, exactly
# as today, because the fold order's in-flight group itself breaks ties by ascending number.
# =============================================================================
NUM_PB1=511
NUM_PB2=512

pb_json=$(jq --argjson n1 "$NUM_PB1" --argjson n2 "$NUM_PB2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "pb_implementing_lower", "status": "implementing", "task_type": "general", "file_scope": ["scope/p5b"], "dependencies": []},
    {"project_number": $n2, "project_name": "pb_researching_higher", "status": "researching", "task_type": "general", "file_scope": ["scope/p5b"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$pb_json" > "$STATE_FILE"

out_pb=$("$BA" --invocation-count 2 "$NUM_PB1" "$NUM_PB2" 2>/dev/null)
v_pb1=$(echo "$out_pb" | jq -c "select(.task_number == $NUM_PB1)")
v_pb2=$(echo "$out_pb" | jq -c "select(.task_number == $NUM_PB2)")

pb_ok=true
[ "$(echo "$v_pb1" | jq -r '.decision')" = "admit" ] || { pb_ok=false; common_test_info "PROGRESS-AWARE-b: the lower-numbered in-flight candidate did not admit: $v_pb1"; }
[ "$(echo "$v_pb2" | jq -r '.decision')" = "defer" ] || { pb_ok=false; common_test_info "PROGRESS-AWARE-b: the higher-numbered in-flight candidate did not defer: $v_pb2"; }
[ "$(echo "$v_pb2" | jq -r '.colliding_task_number // empty')" = "$NUM_PB1" ] || { pb_ok=false; common_test_info "PROGRESS-AWARE-b: colliding_task_number was not the lower-numbered peer ($NUM_PB1): $v_pb2"; }
if [ "$pb_ok" = true ]; then
  common_test_pass "PROGRESS-AWARE-b: with both candidates in flight, ascending project_number still wins, as today"
else
  common_test_fail "PROGRESS-AWARE-b: both-in-flight fallback case failed (see INFO lines above)"
fi

jq --argjson n1 "$NUM_PB1" --argjson n2 "$NUM_PB2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# PROGRESS-AWARE-c: neither candidate in flight -- ascending project_number still wins,
# exactly as today (the non-in-flight group also breaks ties by ascending number).
# =============================================================================
NUM_PC1=521
NUM_PC2=522

pc_json=$(jq --argjson n1 "$NUM_PC1" --argjson n2 "$NUM_PC2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "pc_not_started_lower", "status": "not_started", "task_type": "general", "file_scope": ["scope/p5c"], "dependencies": []},
    {"project_number": $n2, "project_name": "pc_blocked_higher", "status": "blocked", "task_type": "general", "file_scope": ["scope/p5c"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$pc_json" > "$STATE_FILE"

out_pc=$("$BA" --invocation-count 2 "$NUM_PC1" "$NUM_PC2" 2>/dev/null)
v_pc1=$(echo "$out_pc" | jq -c "select(.task_number == $NUM_PC1)")
v_pc2=$(echo "$out_pc" | jq -c "select(.task_number == $NUM_PC2)")

pc_ok=true
[ "$(echo "$v_pc1" | jq -r '.decision')" = "admit" ] || { pc_ok=false; common_test_info "PROGRESS-AWARE-c: the lower-numbered candidate did not admit: $v_pc1"; }
[ "$(echo "$v_pc2" | jq -r '.decision')" = "defer" ] || { pc_ok=false; common_test_info "PROGRESS-AWARE-c: the higher-numbered candidate did not defer: $v_pc2"; }
[ "$(echo "$v_pc2" | jq -r '.colliding_task_number // empty')" = "$NUM_PC1" ] || { pc_ok=false; common_test_info "PROGRESS-AWARE-c: colliding_task_number was not the lower-numbered peer ($NUM_PC1): $v_pc2"; }
if [ "$pc_ok" = true ]; then
  common_test_pass "PROGRESS-AWARE-c: with neither candidate in flight, ascending project_number still wins, as today"
else
  common_test_fail "PROGRESS-AWARE-c: neither-in-flight fallback case failed (see INFO lines above)"
fi

jq --argjson n1 "$NUM_PC1" --argjson n2 "$NUM_PC2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# PROGRESS-AWARE-d: the self-modification tie-breaker still designates the LOWEST task number
# under the new fold order, even when the higher-numbered self-modifying peer is in flight and
# the designated (lower-numbered) one is not -- $designated_sm_candidate is a `min` over $cands,
# computed outside the fold, and never reads $fold_order at all.
# Guarded: skipped gracefully if orchestrator-critical-paths.json is absent or empty, matching
# Case 3's own precedent.
# =============================================================================
if [ -f "$TMPROOT/.claude/context/reference/orchestrator-critical-paths.json" ]; then
  crit_path_pd=$(jq -r '(.scope_roots[0] // "") as $r | (.critical_paths[0].path // "") as $p | if $r != "" and $p != "" then ($r + "/" + $p) else "" end' "$TMPROOT/.claude/context/reference/orchestrator-critical-paths.json" 2>/dev/null)
  if [ -n "$crit_path_pd" ]; then
    NUM_PD1=531
    NUM_PD2=532
    pd_json=$(jq --argjson n1 "$NUM_PD1" --argjson n2 "$NUM_PD2" --arg cp "$crit_path_pd" \
      '.active_projects += [
        {"project_number": $n1, "project_name": "pd_designated_not_in_flight", "status": "not_started", "task_type": "meta", "file_scope": [$cp], "dependencies": []},
        {"project_number": $n2, "project_name": "pd_nondesignated_in_flight", "status": "implementing", "task_type": "meta", "file_scope": [$cp], "dependencies": []}
      ]' "$STATE_FILE")
    echo "$pd_json" > "$STATE_FILE"

    out_pd=$("$BA" --invocation-count 2 "$NUM_PD1" "$NUM_PD2" 2>/dev/null)
    v_pd1=$(echo "$out_pd" | jq -c "select(.task_number == $NUM_PD1)")
    v_pd2=$(echo "$out_pd" | jq -c "select(.task_number == $NUM_PD2)")

    pd_ok=true
    [ "$(echo "$v_pd1" | jq -r '.decision')" = "admit" ] || { pd_ok=false; common_test_info "PROGRESS-AWARE-d: the lower-numbered (not-in-flight) designated self-modifying candidate did not admit: $v_pd1"; }
    [ "$(echo "$v_pd2" | jq -r '.decision')" = "defer" ] || { pd_ok=false; common_test_info "PROGRESS-AWARE-d: the higher-numbered (in-flight) self-modifying candidate did not defer: $v_pd2"; }
    [ "$(echo "$v_pd2" | jq -r '.defer_reason // empty')" = "self_modifying" ] || { pd_ok=false; common_test_info "PROGRESS-AWARE-d: defer_reason was not self_modifying: $v_pd2"; }
    if [ "$pd_ok" = true ]; then
      common_test_pass "PROGRESS-AWARE-d: the self-modification tie-breaker still designates the lowest task number, unaffected by in-flight status or fold order"
    else
      common_test_fail "PROGRESS-AWARE-d: self-modification tie-breaker case failed (see INFO lines above)"
    fi

    jq --argjson n1 "$NUM_PD1" --argjson n2 "$NUM_PD2" \
      '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
      "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"
  else
    common_test_info "PROGRESS-AWARE-d: SKIPPED -- orchestrator-critical-paths.json present but empty scope_roots/critical_paths"
  fi
else
  common_test_info "PROGRESS-AWARE-d: SKIPPED -- orchestrator-critical-paths.json not found in fixture tree"
fi

# =============================================================================
# PROGRESS-AWARE-e: the absent-file_scope tie-breaker likewise still designates the LOWEST task
# number under the new fold order, even when the higher-numbered absent-scope peer is in flight
# and the designated (lower-numbered) one is not -- $designated_absent_candidate is likewise a
# `min` over $cands, computed outside the fold.
# =============================================================================
NUM_PE1=541
NUM_PE2=542

pe_json=$(jq --argjson n1 "$NUM_PE1" --argjson n2 "$NUM_PE2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "pe_designated_not_in_flight", "status": "not_started", "task_type": "general", "dependencies": []},
    {"project_number": $n2, "project_name": "pe_nondesignated_in_flight", "status": "implementing", "task_type": "general", "dependencies": []}
  ]' "$STATE_FILE")
echo "$pe_json" > "$STATE_FILE"

out_pe=$("$BA" --invocation-count 2 "$NUM_PE1" "$NUM_PE2" 2>/dev/null)
v_pe1=$(echo "$out_pe" | jq -c "select(.task_number == $NUM_PE1)")
v_pe2=$(echo "$out_pe" | jq -c "select(.task_number == $NUM_PE2)")

pe_ok=true
[ "$(echo "$v_pe1" | jq -r '.decision')" = "admit" ] || { pe_ok=false; common_test_info "PROGRESS-AWARE-e: the lower-numbered (not-in-flight) designated absent-scope candidate did not admit: $v_pe1"; }
[ "$(echo "$v_pe2" | jq -r '.decision')" = "defer" ] || { pe_ok=false; common_test_info "PROGRESS-AWARE-e: the higher-numbered (in-flight) absent-scope candidate did not defer: $v_pe2"; }
[ "$(echo "$v_pe2" | jq -r '.defer_reason // empty')" = "absent_file_scope" ] || { pe_ok=false; common_test_info "PROGRESS-AWARE-e: defer_reason was not absent_file_scope: $v_pe2"; }
[ "$(echo "$v_pe2" | jq -r '.designated_absent_candidate // empty')" = "$NUM_PE1" ] || { pe_ok=false; common_test_info "PROGRESS-AWARE-e: designated_absent_candidate was not the lower-numbered peer ($NUM_PE1): $v_pe2"; }
if [ "$pe_ok" = true ]; then
  common_test_pass "PROGRESS-AWARE-e: the absent-file_scope tie-breaker still designates the lowest task number, unaffected by in-flight status or fold order"
else
  common_test_fail "PROGRESS-AWARE-e: absent-file_scope tie-breaker case failed (see INFO lines above)"
fi

jq --argjson n1 "$NUM_PE1" --argjson n2 "$NUM_PE2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# PROGRESS-AWARE-f: a whole_tree_claim sentinel collision under the new fold order. Both
# candidates carry the reserved __WHOLE_TREE__ sentinel plus strictly disjoint real paths (the
# WHOLE-TREE-CODISPATCH fixture shape above), but the HIGHER-numbered candidate is now in flight
# while the lower-numbered one is not. MEASURED DIRECTION (recorded here for Phase 6 to
# document, per this phase's own task list): the higher-numbered, in-flight candidate folds
# FIRST under the new order and is ADMITTED; the lower-numbered, not-in-flight candidate folds
# second and DEFERS whole_tree_claim citing it -- the reverse of WHOLE-TREE-CODISPATCH's own
# ascending-wins direction above, because whole_tree_claim reuses $hit (and therefore
# $fold_order) verbatim rather than recomputing its own direction.
# =============================================================================
NUM_PF1=551
NUM_PF2=552

pf_json=$(jq --argjson n1 "$NUM_PF1" --argjson n2 "$NUM_PF2" \
  '.active_projects += [
    {"project_number": $n1, "project_name": "pf_sentinel_lower_not_in_flight", "status": "not_started", "task_type": "meta", "file_scope": ["scope/p5f1", "__WHOLE_TREE__"], "dependencies": []},
    {"project_number": $n2, "project_name": "pf_sentinel_higher_in_flight", "status": "implementing", "task_type": "meta", "file_scope": ["scope/p5f2", "__WHOLE_TREE__"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$pf_json" > "$STATE_FILE"

out_pf=$("$BA" --invocation-count 2 "$NUM_PF1" "$NUM_PF2" 2>/dev/null)
v_pf1=$(echo "$out_pf" | jq -c "select(.task_number == $NUM_PF1)")
v_pf2=$(echo "$out_pf" | jq -c "select(.task_number == $NUM_PF2)")

pf_ok=true
[ "$(echo "$v_pf2" | jq -r '.decision')" = "admit" ] || { pf_ok=false; common_test_info "PROGRESS-AWARE-f: the higher-numbered in-flight sentinel candidate did not admit: $v_pf2"; }
[ "$(echo "$v_pf1" | jq -r '.decision')" = "defer" ] || { pf_ok=false; common_test_info "PROGRESS-AWARE-f: the lower-numbered not-in-flight sentinel candidate did not defer: $v_pf1"; }
[ "$(echo "$v_pf1" | jq -r '.defer_reason // empty')" = "whole_tree_claim" ] || { pf_ok=false; common_test_info "PROGRESS-AWARE-f: defer_reason was not whole_tree_claim: $v_pf1"; }
[ "$(echo "$v_pf1" | jq -r '.colliding_task_number // empty')" = "$NUM_PF2" ] || { pf_ok=false; common_test_info "PROGRESS-AWARE-f: colliding_task_number was not the higher-numbered in-flight peer ($NUM_PF2): $v_pf1"; }
[ "$(echo "$v_pf1" | jq -r '.claim_sentinel // empty')" = "__WHOLE_TREE__" ] || { pf_ok=false; common_test_info "PROGRESS-AWARE-f: claim_sentinel was not __WHOLE_TREE__: $v_pf1"; }
if [ "$pf_ok" = true ]; then
  common_test_pass "PROGRESS-AWARE-f: under the new fold order, the in-flight sentinel-carrying candidate is admitted and the not-in-flight one defers whole_tree_claim citing it (reverse of the plain-ascending direction)"
else
  common_test_fail "PROGRESS-AWARE-f: whole_tree_claim progress-aware direction case failed (see INFO lines above)"
fi

jq --argjson n1 "$NUM_PF1" --argjson n2 "$NUM_PF2" \
  '.active_projects |= map(select(.project_number != $n1 and .project_number != $n2))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# TRANSITIVE-2HOP (Phase 2, authored-batch width work): a two-hop dependencies[] chain --
# NUM_T2C depends on NUM_T2B, which depends on NUM_T2A -- with the two chain ENDPOINTS (A and C)
# sharing a file_scope path and NO direct edge between them (only the two-hop indirect one via
# B). Pre-fix, the direct-only index() exclusion would defer this pair (no direct edge between A
# and C); the transitive closure now admits it, because A and C are already ordered by the
# A<-B<-C chain -- if C depends on B and B depends on A, C can never dispatch before A regardless
# of whether an edge names A directly. Must ADMIT.
# =============================================================================
NUM_T2A=601
NUM_T2B=602
NUM_T2C=603

t2_json=$(jq --argjson a "$NUM_T2A" --argjson b "$NUM_T2B" --argjson c "$NUM_T2C" \
  '.active_projects += [
    {"project_number": $a, "project_name": "t2_chain_a", "status": "not_started", "task_type": "general", "file_scope": ["scope/t2shared"], "dependencies": []},
    {"project_number": $b, "project_name": "t2_chain_b", "status": "not_started", "task_type": "general", "file_scope": ["scope/t2b"], "dependencies": [$a]},
    {"project_number": $c, "project_name": "t2_chain_c", "status": "not_started", "task_type": "general", "file_scope": ["scope/t2shared"], "dependencies": [$b]}
  ]' "$STATE_FILE")
echo "$t2_json" > "$STATE_FILE"

out_t2=$("$BA" --invocation-count 3 "$NUM_T2A" "$NUM_T2B" "$NUM_T2C" 2>/dev/null)
v_t2a=$(echo "$out_t2" | jq -c "select(.task_number == $NUM_T2A)")
v_t2c=$(echo "$out_t2" | jq -c "select(.task_number == $NUM_T2C)")

t2_ok=true
[ "$(echo "$v_t2a" | jq -r '.decision')" = "admit" ] || { t2_ok=false; common_test_info "TRANSITIVE-2HOP: A did not admit: $v_t2a"; }
[ "$(echo "$v_t2c" | jq -r '.decision')" = "admit" ] || { t2_ok=false; common_test_info "TRANSITIVE-2HOP: C did not admit despite sharing a path with A, a two-hop transitive predecessor via B: $v_t2c"; }
if [ "$t2_ok" = true ]; then
  common_test_pass "TRANSITIVE-2HOP: a two-hop transitively-ordered pair (C depends on B depends on A) admits on a shared file_scope path between the two chain endpoints"
else
  common_test_fail "TRANSITIVE-2HOP: two-hop transitive-closure case failed (see INFO lines above)"
fi

jq --argjson a "$NUM_T2A" --argjson b "$NUM_T2B" --argjson c "$NUM_T2C" \
  '.active_projects |= map(select(.project_number != $a and .project_number != $b and .project_number != $c))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# TRANSITIVE-3HOP: a three-hop chain -- D depends on C depends on B depends on A -- with the two
# endpoints (A and D) sharing a file_scope path and no direct edge between them. Must ADMIT.
# =============================================================================
NUM_T3A=605
NUM_T3B=606
NUM_T3C=607
NUM_T3D=608

t3_json=$(jq --argjson a "$NUM_T3A" --argjson b "$NUM_T3B" --argjson c "$NUM_T3C" --argjson d "$NUM_T3D" \
  '.active_projects += [
    {"project_number": $a, "project_name": "t3_chain_a", "status": "not_started", "task_type": "general", "file_scope": ["scope/t3shared"], "dependencies": []},
    {"project_number": $b, "project_name": "t3_chain_b", "status": "not_started", "task_type": "general", "file_scope": ["scope/t3b"], "dependencies": [$a]},
    {"project_number": $c, "project_name": "t3_chain_c", "status": "not_started", "task_type": "general", "file_scope": ["scope/t3c"], "dependencies": [$b]},
    {"project_number": $d, "project_name": "t3_chain_d", "status": "not_started", "task_type": "general", "file_scope": ["scope/t3shared"], "dependencies": [$c]}
  ]' "$STATE_FILE")
echo "$t3_json" > "$STATE_FILE"

out_t3=$("$BA" --invocation-count 4 "$NUM_T3A" "$NUM_T3B" "$NUM_T3C" "$NUM_T3D" 2>/dev/null)
v_t3a=$(echo "$out_t3" | jq -c "select(.task_number == $NUM_T3A)")
v_t3d=$(echo "$out_t3" | jq -c "select(.task_number == $NUM_T3D)")

t3_ok=true
[ "$(echo "$v_t3a" | jq -r '.decision')" = "admit" ] || { t3_ok=false; common_test_info "TRANSITIVE-3HOP: A did not admit: $v_t3a"; }
[ "$(echo "$v_t3d" | jq -r '.decision')" = "admit" ] || { t3_ok=false; common_test_info "TRANSITIVE-3HOP: D did not admit despite sharing a path with A, a three-hop transitive predecessor via C and B: $v_t3d"; }
if [ "$t3_ok" = true ]; then
  common_test_pass "TRANSITIVE-3HOP: a three-hop transitively-ordered pair (D<-C<-B<-A) admits on a shared file_scope path between the two chain endpoints"
else
  common_test_fail "TRANSITIVE-3HOP: three-hop transitive-closure case failed (see INFO lines above)"
fi

jq --argjson a "$NUM_T3A" --argjson b "$NUM_T3B" --argjson c "$NUM_T3C" --argjson d "$NUM_T3D" \
  '.active_projects |= map(select(.project_number != $a and .project_number != $b and .project_number != $c and .project_number != $d))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# TRANSITIVE-UNORDERED (negative control -- the exemption must not over-broaden): two tasks
# sharing a file_scope path with NO dependencies[] path between them in either direction (each
# has its own, disjoint predecessor). Must still DEFER -- a shared path alone, without a real
# ordering relationship, remains a genuine concurrent-write hazard.
# =============================================================================
NUM_TU_X=610
NUM_TU_Y=611
NUM_TU_PX=612
NUM_TU_PY=613

tu_json=$(jq --argjson x "$NUM_TU_X" --argjson y "$NUM_TU_Y" --argjson px "$NUM_TU_PX" --argjson py "$NUM_TU_PY" \
  '.active_projects += [
    {"project_number": $px, "project_name": "tu_pred_x", "status": "not_started", "task_type": "general", "file_scope": ["scope/tu_px"], "dependencies": []},
    {"project_number": $py, "project_name": "tu_pred_y", "status": "not_started", "task_type": "general", "file_scope": ["scope/tu_py"], "dependencies": []},
    {"project_number": $x, "project_name": "tu_x", "status": "not_started", "task_type": "general", "file_scope": ["scope/tu_shared"], "dependencies": [$px]},
    {"project_number": $y, "project_name": "tu_y", "status": "not_started", "task_type": "general", "file_scope": ["scope/tu_shared"], "dependencies": [$py]}
  ]' "$STATE_FILE")
echo "$tu_json" > "$STATE_FILE"

out_tu=$("$BA" --invocation-count 2 "$NUM_TU_X" "$NUM_TU_Y" 2>/dev/null)
v_tu_x=$(echo "$out_tu" | jq -c "select(.task_number == $NUM_TU_X)")
v_tu_y=$(echo "$out_tu" | jq -c "select(.task_number == $NUM_TU_Y)")

tu_ok=true
[ "$(echo "$v_tu_x" | jq -r '.decision')" = "admit" ] || { tu_ok=false; common_test_info "TRANSITIVE-UNORDERED: X did not admit: $v_tu_x"; }
[ "$(echo "$v_tu_y" | jq -r '.decision')" = "defer" ] || { tu_ok=false; common_test_info "TRANSITIVE-UNORDERED: Y did not defer despite having NO dependencies[] path to/from X: $v_tu_y"; }
[ "$(echo "$v_tu_y" | jq -r '.defer_reason // empty')" = "file_scope_collision" ] || { tu_ok=false; common_test_info "TRANSITIVE-UNORDERED: Y's defer_reason was not file_scope_collision: $v_tu_y"; }
if [ "$tu_ok" = true ]; then
  common_test_pass "TRANSITIVE-UNORDERED: two tasks sharing a path with no dependencies[] relationship in either direction still defer (the exemption does not over-broaden)"
else
  common_test_fail "TRANSITIVE-UNORDERED: negative-control case failed (see INFO lines above)"
fi

jq --argjson x "$NUM_TU_X" --argjson y "$NUM_TU_Y" --argjson px "$NUM_TU_PX" --argjson py "$NUM_TU_PY" \
  '.active_projects |= map(select(.project_number != $x and .project_number != $y and .project_number != $px and .project_number != $py))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# TRANSITIVE-THROUGH-TERMINAL: a candidate whose chain to the shared-path task passes through a
# TERMINAL (completed) task. dep_closure() follows dependencies[] edges regardless of the
# intermediate task's status, so the chain still closes and the pair still admits -- a terminal
# intermediate task is not itself in the comparison set (excluded by the pre-existing is_terminal
# filter), but it does not break the closure walk through it.
# =============================================================================
NUM_TT_A=614
NUM_TT_MID=615
NUM_TT_C=616

tt_json=$(jq --argjson a "$NUM_TT_A" --argjson mid "$NUM_TT_MID" --argjson c "$NUM_TT_C" \
  '.active_projects += [
    {"project_number": $a, "project_name": "tt_chain_a", "status": "not_started", "task_type": "general", "file_scope": ["scope/ttshared"], "dependencies": []},
    {"project_number": $mid, "project_name": "tt_chain_mid_terminal", "status": "completed", "task_type": "general", "file_scope": ["scope/ttmid"], "dependencies": [$a]},
    {"project_number": $c, "project_name": "tt_chain_c", "status": "not_started", "task_type": "general", "file_scope": ["scope/ttshared"], "dependencies": [$mid]}
  ]' "$STATE_FILE")
echo "$tt_json" > "$STATE_FILE"

out_tt=$("$BA" --invocation-count 2 "$NUM_TT_A" "$NUM_TT_C" 2>/dev/null)
v_tt_a=$(echo "$out_tt" | jq -c "select(.task_number == $NUM_TT_A)")
v_tt_c=$(echo "$out_tt" | jq -c "select(.task_number == $NUM_TT_C)")

tt_ok=true
[ "$(echo "$v_tt_a" | jq -r '.decision')" = "admit" ] || { tt_ok=false; common_test_info "TRANSITIVE-THROUGH-TERMINAL: A did not admit: $v_tt_a"; }
[ "$(echo "$v_tt_c" | jq -r '.decision')" = "admit" ] || { tt_ok=false; common_test_info "TRANSITIVE-THROUGH-TERMINAL: C did not admit despite its chain to A passing through a terminal (completed) intermediate task: $v_tt_c"; }
if [ "$tt_ok" = true ]; then
  common_test_pass "TRANSITIVE-THROUGH-TERMINAL: a candidate whose chain to the shared-path peer passes through a terminal intermediate task still admits (the closure walk is unaffected by intermediate status)"
else
  common_test_fail "TRANSITIVE-THROUGH-TERMINAL: chain-through-terminal case failed (see INFO lines above)"
fi

jq --argjson a "$NUM_TT_A" --argjson mid "$NUM_TT_MID" --argjson c "$NUM_TT_C" \
  '.active_projects |= map(select(.project_number != $a and .project_number != $mid and .project_number != $c))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# SHARED-RECORD-ONLY: two in_batch candidates whose ONLY overlap is a declared shared-record
# path (specs/events.jsonl) must both ADMIT, with the later-folded one (B, per the existing
# asymmetric deferral-direction convention every other advisory here already follows) carrying
# shared_record_admission_advisory naming the shared path and the peer.
# =============================================================================
NUM_SR1_A=901
NUM_SR1_B=902

sr1_json=$(jq --argjson a "$NUM_SR1_A" --argjson b "$NUM_SR1_B" \
  '.active_projects += [
    {"project_number": $a, "project_name": "sr1_shared_only_a", "status": "not_started", "task_type": "general", "file_scope": ["specs/events.jsonl"], "dependencies": []},
    {"project_number": $b, "project_name": "sr1_shared_only_b", "status": "not_started", "task_type": "general", "file_scope": ["specs/events.jsonl"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$sr1_json" > "$STATE_FILE"

out_sr1=$("$BA" --invocation-count 2 "$NUM_SR1_A" "$NUM_SR1_B" 2>/dev/null)
v_sr1_a=$(echo "$out_sr1" | jq -c "select(.task_number == $NUM_SR1_A)")
v_sr1_b=$(echo "$out_sr1" | jq -c "select(.task_number == $NUM_SR1_B)")

sr1_ok=true
[ "$(echo "$v_sr1_a" | jq -r '.decision')" = "admit" ] || { sr1_ok=false; common_test_info "SHARED-RECORD-ONLY: A did not admit: $v_sr1_a"; }
[ "$(echo "$v_sr1_b" | jq -r '.decision')" = "admit" ] || { sr1_ok=false; common_test_info "SHARED-RECORD-ONLY: B did not admit despite its only overlap being a declared shared-record path: $v_sr1_b"; }
[ "$(echo "$v_sr1_b" | jq -r '.shared_record_admission_advisory.colliding_task_number // empty')" = "$NUM_SR1_A" ] || { sr1_ok=false; common_test_info "SHARED-RECORD-ONLY: B's shared_record_admission_advisory.colliding_task_number was not A: $v_sr1_b"; }
[ "$(echo "$v_sr1_b" | jq -r '.shared_record_admission_advisory.shared_paths[0].path // empty')" = "specs/events.jsonl" ] || { sr1_ok=false; common_test_info "SHARED-RECORD-ONLY: B's shared_record_admission_advisory.shared_paths did not name specs/events.jsonl: $v_sr1_b"; }
[ "$(echo "$v_sr1_b" | jq -r 'has("defer_reason")')" = "false" ] || { sr1_ok=false; common_test_info "SHARED-RECORD-ONLY: B unexpectedly carries a defer_reason despite admitting: $v_sr1_b"; }
if [ "$sr1_ok" = true ]; then
  common_test_pass "SHARED-RECORD-ONLY: an in_batch overlap confined to a declared shared-record path admits both candidates, with the advisory naming the path and the peer"
else
  common_test_fail "SHARED-RECORD-ONLY: shared-record-only-overlap case failed (see INFO lines above)"
fi

jq --argjson a "$NUM_SR1_A" --argjson b "$NUM_SR1_B" \
  '.active_projects |= map(select(.project_number != $a and .project_number != $b))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# SHARED-RECORD-PLUS-REAL-PATH: a pair sharing BOTH a declared shared-record path AND an
# ordinary real path must still DEFER on the real path -- filtering happens before the
# comparison, so the real-path collision is never masked by the shared-record filter, matching
# this phase's own filter-before-compare decision record exactly.
# =============================================================================
NUM_SR2_A=903
NUM_SR2_B=904

sr2_json=$(jq --argjson a "$NUM_SR2_A" --argjson b "$NUM_SR2_B" \
  '.active_projects += [
    {"project_number": $a, "project_name": "sr2_shared_plus_real_a", "status": "not_started", "task_type": "general", "file_scope": ["specs/events.jsonl", "scope/sr2real"], "dependencies": []},
    {"project_number": $b, "project_name": "sr2_shared_plus_real_b", "status": "not_started", "task_type": "general", "file_scope": ["specs/events.jsonl", "scope/sr2real"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$sr2_json" > "$STATE_FILE"

out_sr2=$("$BA" --invocation-count 2 "$NUM_SR2_A" "$NUM_SR2_B" 2>/dev/null)
v_sr2_b=$(echo "$out_sr2" | jq -c "select(.task_number == $NUM_SR2_B)")

sr2_ok=true
[ "$(echo "$v_sr2_b" | jq -r '.decision')" = "defer" ] || { sr2_ok=false; common_test_info "SHARED-RECORD-PLUS-REAL-PATH: B did not defer: $v_sr2_b"; }
[ "$(echo "$v_sr2_b" | jq -r '.defer_reason // empty')" = "file_scope_collision" ] || { sr2_ok=false; common_test_info "SHARED-RECORD-PLUS-REAL-PATH: B's defer_reason was not file_scope_collision: $v_sr2_b"; }
[ "$(echo "$v_sr2_b" | jq -r '.overlapping_path // empty')" = "scope/sr2real" ] || { sr2_ok=false; common_test_info "SHARED-RECORD-PLUS-REAL-PATH: B's overlapping_path did not name the real path: $v_sr2_b"; }
[ "$(echo "$v_sr2_b" | jq -r '.shared_record_admission_advisory.shared_paths[0].path // empty')" = "specs/events.jsonl" ] || { sr2_ok=false; common_test_info "SHARED-RECORD-PLUS-REAL-PATH: B's shared_record_admission_advisory did not also name the shared path: $v_sr2_b"; }
if [ "$sr2_ok" = true ]; then
  common_test_pass "SHARED-RECORD-PLUS-REAL-PATH: a pair sharing both a declared shared-record path and a real path still defers on the real path"
else
  common_test_fail "SHARED-RECORD-PLUS-REAL-PATH: shared-record-plus-real-path case failed (see INFO lines above)"
fi

jq --argjson a "$NUM_SR2_A" --argjson b "$NUM_SR2_B" \
  '.active_projects |= map(select(.project_number != $a and .project_number != $b))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# SHARED-RECORD-ABSENT / SHARED-RECORD-UNPARSEABLE: with the shared-record data file missing or
# unparseable, the loader degrades to an empty list with a named WARNING, and admission falls
# through to UNCHANGED pre-existing behavior -- the same pair from SHARED-RECORD-ONLY above now
# defers as an ordinary file_scope_collision (no filtering applied at all), with no
# shared_record_admission_advisory field anywhere on the verdict.
# =============================================================================
NUM_SR3_A=905
NUM_SR3_B=906

sr3_json=$(jq --argjson a "$NUM_SR3_A" --argjson b "$NUM_SR3_B" \
  '.active_projects += [
    {"project_number": $a, "project_name": "sr3_absent_data_file_a", "status": "not_started", "task_type": "general", "file_scope": ["specs/events.jsonl"], "dependencies": []},
    {"project_number": $b, "project_name": "sr3_absent_data_file_b", "status": "not_started", "task_type": "general", "file_scope": ["specs/events.jsonl"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$sr3_json" > "$STATE_FILE"

SHARED_RECORD_BACKUP="$TMPROOT/shared-record-paths.json.bak"
sr_data_present=false
if [ -f "$TMPROOT/.claude/context/reference/shared-record-paths.json" ]; then
  sr_data_present=true
  mv "$TMPROOT/.claude/context/reference/shared-record-paths.json" "$SHARED_RECORD_BACKUP"
fi

sr3_stderr=$("$BA" --invocation-count 2 "$NUM_SR3_A" "$NUM_SR3_B" 2>&1 1>/dev/null)
out_sr3=$("$BA" --invocation-count 2 "$NUM_SR3_A" "$NUM_SR3_B" 2>/dev/null)
v_sr3_b=$(echo "$out_sr3" | jq -c "select(.task_number == $NUM_SR3_B)")

sr3_ok=true
[[ "$sr3_stderr" == *"WARNING"*"shared-record data file not found"* ]] || { sr3_ok=false; common_test_info "SHARED-RECORD-ABSENT: no named WARNING on stderr: $sr3_stderr"; }
[ "$(echo "$v_sr3_b" | jq -r '.decision')" = "defer" ] || { sr3_ok=false; common_test_info "SHARED-RECORD-ABSENT: B did not defer (unchanged pre-existing behavior expected): $v_sr3_b"; }
[ "$(echo "$v_sr3_b" | jq -r '.defer_reason // empty')" = "file_scope_collision" ] || { sr3_ok=false; common_test_info "SHARED-RECORD-ABSENT: B's defer_reason was not file_scope_collision: $v_sr3_b"; }
[ "$(echo "$v_sr3_b" | jq -r '.overlapping_path // empty')" = "specs/events.jsonl" ] || { sr3_ok=false; common_test_info "SHARED-RECORD-ABSENT: B's overlapping_path was not specs/events.jsonl: $v_sr3_b"; }
[ "$(echo "$v_sr3_b" | jq -r 'has("shared_record_admission_advisory")')" = "false" ] || { sr3_ok=false; common_test_info "SHARED-RECORD-ABSENT: B unexpectedly carries shared_record_admission_advisory with the data file absent: $v_sr3_b"; }
if [ "$sr3_ok" = true ]; then
  common_test_pass "SHARED-RECORD-ABSENT: an absent shared-record data file degrades to a named WARNING and unchanged (ordinary file_scope_collision) behavior"
else
  common_test_fail "SHARED-RECORD-ABSENT: absent-data-file case failed (see INFO lines above)"
fi

# SHARED-RECORD-UNPARSEABLE: same fixture, same assertions, but with a syntactically-broken data
# file in place rather than a missing one -- exercises the OTHER degrade branch (unparseable,
# not not-found).
echo '{ this is not valid json' > "$TMPROOT/.claude/context/reference/shared-record-paths.json"

sr4_stderr=$("$BA" --invocation-count 2 "$NUM_SR3_A" "$NUM_SR3_B" 2>&1 1>/dev/null)
out_sr4=$("$BA" --invocation-count 2 "$NUM_SR3_A" "$NUM_SR3_B" 2>/dev/null)
v_sr4_b=$(echo "$out_sr4" | jq -c "select(.task_number == $NUM_SR3_B)")

sr4_ok=true
[[ "$sr4_stderr" == *"WARNING"*"is unparseable"* ]] || { sr4_ok=false; common_test_info "SHARED-RECORD-UNPARSEABLE: no named WARNING on stderr: $sr4_stderr"; }
[ "$(echo "$v_sr4_b" | jq -r '.decision')" = "defer" ] || { sr4_ok=false; common_test_info "SHARED-RECORD-UNPARSEABLE: B did not defer (unchanged pre-existing behavior expected): $v_sr4_b"; }
[ "$(echo "$v_sr4_b" | jq -r '.defer_reason // empty')" = "file_scope_collision" ] || { sr4_ok=false; common_test_info "SHARED-RECORD-UNPARSEABLE: B's defer_reason was not file_scope_collision: $v_sr4_b"; }
[ "$(echo "$v_sr4_b" | jq -r 'has("shared_record_admission_advisory")')" = "false" ] || { sr4_ok=false; common_test_info "SHARED-RECORD-UNPARSEABLE: B unexpectedly carries shared_record_admission_advisory with an unparseable data file: $v_sr4_b"; }
if [ "$sr4_ok" = true ]; then
  common_test_pass "SHARED-RECORD-UNPARSEABLE: an unparseable shared-record data file degrades to a named WARNING and unchanged (ordinary file_scope_collision) behavior"
else
  common_test_fail "SHARED-RECORD-UNPARSEABLE: unparseable-data-file case failed (see INFO lines above)"
fi

rm -f "$TMPROOT/.claude/context/reference/shared-record-paths.json"
if [ "$sr_data_present" = true ]; then
  mv "$SHARED_RECORD_BACKUP" "$TMPROOT/.claude/context/reference/shared-record-paths.json"
fi

jq --argjson a "$NUM_SR3_A" --argjson b "$NUM_SR3_B" \
  '.active_projects |= map(select(.project_number != $a and .project_number != $b))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# SHARED-RECORD-WHOLE-TREE-UNAFFECTED: a pair that ALSO co-declares the reserved
# __WHOLE_TREE__ sentinel, alongside a declared shared-record path, must still take the
# whole_tree_claim branch exactly as it would with no shared-record path present at all --
# shared_record_filter's own contract (never touching the sentinel) must not change which
# branch fires, even though the shared-record path itself is correctly filtered out of the
# concrete comparison beforehand.
# =============================================================================
NUM_SR5_A=907
NUM_SR5_B=908

sr5_json=$(jq --argjson a "$NUM_SR5_A" --argjson b "$NUM_SR5_B" \
  '.active_projects += [
    {"project_number": $a, "project_name": "sr5_wt_unaffected_a", "status": "not_started", "task_type": "meta", "file_scope": ["__WHOLE_TREE__", "specs/events.jsonl"], "dependencies": []},
    {"project_number": $b, "project_name": "sr5_wt_unaffected_b", "status": "not_started", "task_type": "meta", "file_scope": ["__WHOLE_TREE__", "specs/events.jsonl"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$sr5_json" > "$STATE_FILE"

out_sr5=$("$BA" --invocation-count 2 "$NUM_SR5_A" "$NUM_SR5_B" 2>/dev/null)
v_sr5_b=$(echo "$out_sr5" | jq -c "select(.task_number == $NUM_SR5_B)")

sr5_ok=true
[ "$(echo "$v_sr5_b" | jq -r '.decision')" = "defer" ] || { sr5_ok=false; common_test_info "SHARED-RECORD-WHOLE-TREE-UNAFFECTED: B did not defer: $v_sr5_b"; }
[ "$(echo "$v_sr5_b" | jq -r '.defer_reason // empty')" = "whole_tree_claim" ] || { sr5_ok=false; common_test_info "SHARED-RECORD-WHOLE-TREE-UNAFFECTED: B's defer_reason was not whole_tree_claim despite the sentinel being co-declared: $v_sr5_b"; }
[ "$(echo "$v_sr5_b" | jq -r '.claim_sentinel // empty')" = "__WHOLE_TREE__" ] || { sr5_ok=false; common_test_info "SHARED-RECORD-WHOLE-TREE-UNAFFECTED: claim_sentinel was not __WHOLE_TREE__: $v_sr5_b"; }
[ "$(echo "$v_sr5_b" | jq -r '.shared_record_admission_advisory.shared_paths[0].path // empty')" = "specs/events.jsonl" ] || { sr5_ok=false; common_test_info "SHARED-RECORD-WHOLE-TREE-UNAFFECTED: the shared-record advisory did not also fire alongside the whole_tree_claim defer: $v_sr5_b"; }
if [ "$sr5_ok" = true ]; then
  common_test_pass "SHARED-RECORD-WHOLE-TREE-UNAFFECTED: a co-declared __WHOLE_TREE__ sentinel is unaffected by shared_record_filter -- the whole_tree_claim branch still fires"
else
  common_test_fail "SHARED-RECORD-WHOLE-TREE-UNAFFECTED: whole-tree-unaffected case failed (see INFO lines above)"
fi

jq --argjson a "$NUM_SR5_A" --argjson b "$NUM_SR5_B" \
  '.active_projects |= map(select(.project_number != $a and .project_number != $b))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# EXTERNAL-PREREQ-NO-EFFECT: the advisory `external_prerequisites` field
# (context/schemas/state-schema.json) is never read by this admission predicate. Compares the
# verdict NDJSON for the SAME fixture, once without the field and once with it declared on one
# candidate, for both an admit (disjoint scope) and a defer (file_scope_collision) -- byte-for-
# byte identical in each pair, same exit status.
# =============================================================================
NUM_EP_ADMIT_A=910
NUM_EP_ADMIT_B=911
NUM_EP_DEFER_A=912
NUM_EP_DEFER_B=913

ep_json=$(jq --argjson aa "$NUM_EP_ADMIT_A" --argjson ab "$NUM_EP_ADMIT_B" \
  --argjson da "$NUM_EP_DEFER_A" --argjson db "$NUM_EP_DEFER_B" \
  '.active_projects += [
    {"project_number": $aa, "project_name": "ep_admit_a", "status": "not_started", "task_type": "general", "file_scope": ["scope/ep-admit-a"], "dependencies": []},
    {"project_number": $ab, "project_name": "ep_admit_b", "status": "not_started", "task_type": "general", "file_scope": ["scope/ep-admit-b"], "dependencies": []},
    {"project_number": $da, "project_name": "ep_defer_a", "status": "not_started", "task_type": "general", "file_scope": ["scope/ep-shared"], "dependencies": []},
    {"project_number": $db, "project_name": "ep_defer_b", "status": "not_started", "task_type": "general", "file_scope": ["scope/ep-shared"], "dependencies": []}
  ]' "$STATE_FILE")
echo "$ep_json" > "$STATE_FILE"

out_ep_admit_before=$("$BA" --invocation-count 2 "$NUM_EP_ADMIT_A" "$NUM_EP_ADMIT_B" 2>/dev/null)
ep_admit_before_rc=$?
out_ep_defer_before=$("$BA" --invocation-count 2 "$NUM_EP_DEFER_A" "$NUM_EP_DEFER_B" 2>/dev/null)
ep_defer_before_rc=$?

ep_with_field=$(jq --argjson aa "$NUM_EP_ADMIT_A" --argjson da "$NUM_EP_DEFER_A" \
  '(.active_projects[] | select(.project_number == $aa) | .external_prerequisites) =
     [{"repo":"sapience-hackathon","anchor":"offload-transport-proof","note":"waiting on the real-control proof there"}]
   | (.active_projects[] | select(.project_number == $da) | .external_prerequisites) =
     [{"repo":"sapience-hackathon","anchor":"offload-transport-proof","note":"waiting on the real-control proof there"}]' \
  "$STATE_FILE")
echo "$ep_with_field" > "$STATE_FILE"

out_ep_admit_after=$("$BA" --invocation-count 2 "$NUM_EP_ADMIT_A" "$NUM_EP_ADMIT_B" 2>/dev/null)
ep_admit_after_rc=$?
out_ep_defer_after=$("$BA" --invocation-count 2 "$NUM_EP_DEFER_A" "$NUM_EP_DEFER_B" 2>/dev/null)
ep_defer_after_rc=$?

if [ "$ep_admit_before_rc" -eq "$ep_admit_after_rc" ] && [ "$out_ep_admit_before" = "$out_ep_admit_after" ]; then
  common_test_pass "EXTERNAL-PREREQ-NO-EFFECT: admit verdicts are byte-identical with and without a declared external_prerequisites entry, same exit status"
else
  common_test_fail "EXTERNAL-PREREQ-NO-EFFECT: admit verdicts differ (rc before=$ep_admit_before_rc after=$ep_admit_after_rc) -- before: $out_ep_admit_before -- after: $out_ep_admit_after"
fi
if [ "$ep_defer_before_rc" -eq "$ep_defer_after_rc" ] && [ "$out_ep_defer_before" = "$out_ep_defer_after" ]; then
  common_test_pass "EXTERNAL-PREREQ-NO-EFFECT: defer verdicts (file_scope_collision) are byte-identical with and without a declared external_prerequisites entry, same exit status"
else
  common_test_fail "EXTERNAL-PREREQ-NO-EFFECT: defer verdicts differ (rc before=$ep_defer_before_rc after=$ep_defer_after_rc) -- before: $out_ep_defer_before -- after: $out_ep_defer_after"
fi

jq --argjson aa "$NUM_EP_ADMIT_A" --argjson ab "$NUM_EP_ADMIT_B" --argjson da "$NUM_EP_DEFER_A" --argjson db "$NUM_EP_DEFER_B" \
  '.active_projects |= map(select(.project_number != $aa and .project_number != $ab and .project_number != $da and .project_number != $db))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# =============================================================================
# Summary
# =============================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

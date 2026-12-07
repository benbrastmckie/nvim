#!/usr/bin/env bash
# test-state-write-route-verdict-creation.sh - Fixture-driven regression suite for
# state-write.sh's --route-verdict-creation=<json> flag: the single creation-safe, validated,
# BINDING write primitive the three task-creation sites (/task, /meta, /spawn) use to record a
# creation-time route_verdict in the same state-write.sh call that creates the task entry.
#
# Structural model: test-postflight-deploy-gate.sh (mktemp -d WORKDIR with an EXIT-trap cleanup,
# a real dependency chain copied into a private fixture repo shaped /.claude/scripts/ so
# deploy-root-guard.sh's structural check passes, pass()/fail()/info() counters, exit 0 all-pass
# / 1 any-fail / 2 environment error). state-write.sh itself is resolved source-store-first when
# CORE_TEST_SUBJECT_MODE=source-store is set (this task's own dispatch convention), since the
# --route-verdict-creation flag this suite tests does not exist in the deployed tree until this
# task's own Phase 6 redeploy.
#
# Assertion families:
#   (a) Each of the three accepted creation-set values written end-to-end and read back.
#   (b) needs_more_research and divide each refused (exit 1) with their own named reason in
#       stderr.
#   (c) A malformed payload (non-object, empty rationale, missing/non-array evidence) refused
#       (exit 1).
#   (d) The synthesized route_verdict_history entry carries exactly dispatch_seq: 0 and
#       phase: "creation".
#   (e) The recording assertion fires (exit 3) when the caller's filter never spends either
#       binding, and the target file is left untouched.
#   (f) Composition with --allocate-into in a single call.
#   (g) --dry-run writes nothing (target file byte-identical before/after) but still runs the
#       recording assertion against the staged preview.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

DEPLOY_SCRIPTS_SRC="$REPO_ROOT/.claude/scripts"
SOURCE_STORE_SCRIPTS="$REPO_ROOT/agent-system/extensions/core/scripts"

STATE_WRITE_SRC="$(common_test_resolve_subject "state-write.sh" "deploy-tree-first" \
  "$DEPLOY_SCRIPTS_SRC/state-write.sh" "$SOURCE_STORE_SCRIPTS/state-write.sh")" || exit 2
common_test_declare_subject "$STATE_WRITE_SRC"

if [[ ! -d "$DEPLOY_SCRIPTS_SRC" ]]; then
  echo "ERROR: deployed scripts tree not found at $DEPLOY_SCRIPTS_SRC -- this suite needs a" >&2
  echo "       real deployed .claude/scripts/ tree to copy state-write.sh's unchanged" >&2
  echo "       dependency chain from." >&2
  exit 2
fi

REQUIRED_SCRIPTS=(task-lock.sh deploy-root-guard.sh)
for req in "${REQUIRED_SCRIPTS[@]}"; do
  if [[ ! -f "$DEPLOY_SCRIPTS_SRC/$req" ]]; then
    echo "ERROR: required deployed script missing: $DEPLOY_SCRIPTS_SRC/$req" >&2
    exit 2
  fi
done

# REQUIRED_LIBS: the three libs state-write.sh already needs at its top-level sources
# (common.sh, project-number-inuse.sh) plus route-verdict-vocabulary.sh, the fourth library this
# flag sources LAZILY inside its own handling block (Decision 4 -- never a fourth top-level
# source). Declared explicitly (lint-fixture-dependency-declaration.sh Shape 1) even though the
# fixture below also copies the full lib/*.sh glob, so the dependency is documented, not merely
# incidentally present.
REQUIRED_LIBS=(common.sh project-number-inuse.sh route-verdict-vocabulary.sh)
for req in "${REQUIRED_LIBS[@]}"; do
  if [[ ! -f "$DEPLOY_SCRIPTS_SRC/lib/$req" && ! -f "$SOURCE_STORE_SCRIPTS/lib/$req" ]]; then
    echo "ERROR: required library missing from both deployed and source-store trees: lib/$req" >&2
    exit 2
  fi
done

PASSED=0
FAILED=0

common_test_workdir_init
common_test_info "Under test: $STATE_WRITE_SRC"

# build_fixture_repo <root> -- deployed-shape sandbox (.claude/scripts/) with state-write.sh
# resolved per CORE_TEST_SUBJECT_MODE above, its unchanged dependency chain from the deployed
# tree, and the SOURCE-STORE copy of route-verdict-vocabulary.sh overlaid unconditionally --
# this task's own Phase 1 edit (ROUTE_VERDICT_CREATION_VALUES et al.) lands in the source store
# before Phase 6's redeploy, so the deployed copy is stale/missing those symbols until then.
build_fixture_repo() {
  local root="$1"
  mkdir -p "$root/.claude/scripts/lib" "$root/specs"
  cp "$STATE_WRITE_SRC" "$root/.claude/scripts/state-write.sh"
  chmod +x "$root/.claude/scripts/state-write.sh"
  for f in "${REQUIRED_SCRIPTS[@]}"; do
    cp "$DEPLOY_SCRIPTS_SRC/$f" "$root/.claude/scripts/$f"
    chmod +x "$root/.claude/scripts/$f"
  done
  cp "$DEPLOY_SCRIPTS_SRC"/lib/*.sh "$root/.claude/scripts/lib/" 2>/dev/null || true
  cp "$SOURCE_STORE_SCRIPTS/lib/route-verdict-vocabulary.sh" "$root/.claude/scripts/lib/route-verdict-vocabulary.sh"
  cat > "$root/specs/state.json" << 'EOF'
{
  "version": "1.0",
  "next_project_number": 100,
  "active_projects": [
    {"project_number": 50, "project_name": "existing-task", "status": "not_started"}
  ],
  "completed_projects": []
}
EOF
}

SW() {
  local root="$1"
  shift
  "$root/.claude/scripts/state-write.sh" "$@" --state-file "$root/specs/state.json" --session-id "sess_test_rvc_$$"
}

# =====================================================================
# (a) Each of the three accepted creation-set values written end-to-end and read back.
# =====================================================================
for v in implement_direct light_plan phased_plan; do
  ROOT="$(mktemp -d)"
  build_fixture_repo "$ROOT"
  payload="$(jq -nc --arg v "$v" '{verdict: $v, rationale: "self-contained spec", evidence: ["e1", "e2"]}')"
  if out=$(SW "$ROOT" \
      '.active_projects[0].route_verdict = $route_verdict | .active_projects[0].route_verdict_history = ((.active_projects[0].route_verdict_history // []) + [$route_verdict_history_entry])' \
      --route-verdict-creation="$payload" 2>&1); then
    rv_verdict="$(jq -r '.active_projects[0].route_verdict.verdict' "$ROOT/specs/state.json")"
    hist_len="$(jq -r '.active_projects[0].route_verdict_history | length' "$ROOT/specs/state.json")"
    if [[ "$rv_verdict" == "$v" && "$hist_len" == "1" ]]; then
      common_test_pass "accepted creation value '$v' written and read back"
    else
      common_test_fail "accepted creation value '$v' round-trip mismatch: rv_verdict=$rv_verdict hist_len=$hist_len"
    fi
  else
    common_test_fail "accepted creation value '$v' was refused (should succeed): $out"
  fi
  rm -rf "$ROOT"
done

# =====================================================================
# (d) The synthesized history entry carries exactly dispatch_seq: 0 and phase: "creation" (plus
# a non-empty timestamp and disposition "accepted").
# =====================================================================
ROOT="$(mktemp -d)"
build_fixture_repo "$ROOT"
payload="$(jq -nc '{verdict: "light_plan", rationale: "r", evidence: []}')"
SW "$ROOT" \
  '.active_projects[0].route_verdict = $route_verdict | .active_projects[0].route_verdict_history = [$route_verdict_history_entry]' \
  --route-verdict-creation="$payload" >/dev/null 2>&1
entry="$(jq -c '.active_projects[0].route_verdict_history[0]' "$ROOT/specs/state.json")"
if jq -e '.dispatch_seq == 0 and .phase == "creation" and .disposition == "accepted" and (.timestamp | length) > 0 and .verdict == "light_plan"' <<< "$entry" >/dev/null 2>&1; then
  common_test_pass "synthesized history entry carries dispatch_seq:0, phase:creation, disposition:accepted"
else
  common_test_fail "synthesized history entry shape wrong: $entry"
fi
rm -rf "$ROOT"

# =====================================================================
# (b) needs_more_research and divide each refused (exit 1) with their own named reason.
# =====================================================================
ROOT="$(mktemp -d)"
build_fixture_repo "$ROOT"
before_sum="$(sha256sum "$ROOT/specs/state.json" | awk '{print $1}')"
payload="$(jq -nc '{verdict: "needs_more_research", rationale: "r", evidence: []}')"
out=$(SW "$ROOT" '.' --route-verdict-creation="$payload" 2>&1); status=$?
if [[ "$status" -ne 0 && "$out" == *"omit this field"* ]]; then
  common_test_pass "needs_more_research refused at creation time with the omit-the-field reason"
else
  common_test_fail "needs_more_research NOT refused correctly: status=$status out=$out"
fi
payload="$(jq -nc '{verdict: "divide", rationale: "r", evidence: []}')"
out=$(SW "$ROOT" '.' --route-verdict-creation="$payload" 2>&1); status=$?
if [[ "$status" -ne 0 && "$out" == *"creating the children directly"* ]]; then
  common_test_pass "divide refused at creation time with the create-children-directly reason"
else
  common_test_fail "divide NOT refused correctly: status=$status out=$out"
fi
after_sum="$(sha256sum "$ROOT/specs/state.json" | awk '{print $1}')"
if [[ "$before_sum" == "$after_sum" ]]; then
  common_test_pass "both refusals above left the target state file byte-identical"
else
  common_test_fail "a refusal above modified the target state file (should be untouched)"
fi
rm -rf "$ROOT"

# =====================================================================
# (c) Malformed payload shapes refused (exit 1): non-object, empty rationale, missing evidence,
# non-array evidence.
# =====================================================================
ROOT="$(mktemp -d)"
build_fixture_repo "$ROOT"
MALFORMED_FIXTURES=(
  '"a bare string"'
  '{"verdict":"light_plan","rationale":"","evidence":[]}'
  '{"verdict":"light_plan","rationale":"r"}'
  '{"verdict":"light_plan","rationale":"r","evidence":"not-an-array"}'
  '{"rationale":"r","evidence":[]}'
)
for payload in "${MALFORMED_FIXTURES[@]}"; do
  out=$(SW "$ROOT" '.' --route-verdict-creation="$payload" 2>&1); status=$?
  if [[ "$status" -ne 0 ]]; then
    common_test_pass "malformed payload correctly refused: $payload"
  else
    common_test_fail "malformed payload WAS ACCEPTED (should refuse): $payload"
  fi
done
# A verdict outside the creation set entirely (a plan-round-only value) is refused too, under
# the generic wrong-set message rather than one of the two named Decision 2/3 refusals.
payload="$(jq -nc '{verdict: "hold_until", rationale: "r", evidence: []}')"
out=$(SW "$ROOT" '.' --route-verdict-creation="$payload" 2>&1); status=$?
if [[ "$status" -ne 0 && "$out" == *"not a member of the creation-time verdict set"* ]]; then
  common_test_pass "a plan-round-only value ('hold_until') refused under the generic wrong-set message"
else
  common_test_fail "plan-round-only value NOT refused correctly: status=$status out=$out"
fi
rm -rf "$ROOT"

# =====================================================================
# (e) The recording assertion fires (exit 3) when the caller's filter never spends either
# binding; the target file is left untouched.
# =====================================================================
ROOT="$(mktemp -d)"
build_fixture_repo "$ROOT"
before_sum="$(sha256sum "$ROOT/specs/state.json" | awk '{print $1}')"
payload="$(jq -nc '{verdict: "light_plan", rationale: "r", evidence: []}')"
out=$(SW "$ROOT" '.' --route-verdict-creation="$payload" 2>&1); status=$?
after_sum="$(sha256sum "$ROOT/specs/state.json" | awk '{print $1}')"
if [[ "$status" -eq 3 && "$out" == *"did not record a route_verdict_history entry"* ]]; then
  common_test_pass "recording assertion fires (exit 3) when the filter never spends the binding"
else
  common_test_fail "recording assertion did NOT fire as expected: status=$status out=$out"
fi
if [[ "$before_sum" == "$after_sum" ]]; then
  common_test_pass "a fired recording assertion left the target state file byte-identical"
else
  common_test_fail "a fired recording assertion modified the target state file (should be untouched)"
fi
rm -rf "$ROOT"

# =====================================================================
# (f) Composition with --allocate-into in a single call.
# =====================================================================
ROOT="$(mktemp -d)"
build_fixture_repo "$ROOT"
payload="$(jq -nc '{verdict: "implement_direct", rationale: "r", evidence: ["x"]}')"
out=$(SW "$ROOT" \
  '.active_projects += [{project_number: $new_num, project_name: "new-task", status: "not_started", route_verdict: $route_verdict, route_verdict_history: [$route_verdict_history_entry]}]' \
  --allocate-into new_num --route-verdict-creation="$payload" --audit-override "test fixture" 2>&1); status=$?
if [[ "$status" -eq 0 ]]; then
  new_pn="$(jq -r '.active_projects[] | select(.project_name == "new-task") | .project_number' "$ROOT/specs/state.json")"
  new_rv="$(jq -r '.active_projects[] | select(.project_name == "new-task") | .route_verdict.verdict' "$ROOT/specs/state.json")"
  if [[ -n "$new_pn" && "$new_rv" == "implement_direct" ]]; then
    common_test_pass "composition with --allocate-into in one call: allocated project_number=$new_pn, route_verdict recorded"
  else
    common_test_fail "composition with --allocate-into: new entry missing expected fields (pn=$new_pn rv=$new_rv)"
  fi
else
  common_test_fail "composition with --allocate-into unexpectedly refused: $out"
fi
rm -rf "$ROOT"

# =====================================================================
# (g) --dry-run writes nothing (byte-identical before/after) but still runs the recording
# assertion against the staged preview.
# =====================================================================
ROOT="$(mktemp -d)"
build_fixture_repo "$ROOT"
before_sum="$(sha256sum "$ROOT/specs/state.json" | awk '{print $1}')"
payload="$(jq -nc '{verdict: "light_plan", rationale: "r", evidence: []}')"
out=$(SW "$ROOT" \
  '.active_projects[0].route_verdict = $route_verdict | .active_projects[0].route_verdict_history = [$route_verdict_history_entry]' \
  --route-verdict-creation="$payload" --dry-run 2>&1); status=$?
after_sum="$(sha256sum "$ROOT/specs/state.json" | awk '{print $1}')"
if [[ "$status" -eq 0 && "$before_sum" == "$after_sum" ]]; then
  common_test_pass "--dry-run with a spending filter succeeds and writes nothing"
else
  common_test_fail "--dry-run with a spending filter failed or wrote something: status=$status before=$before_sum after=$after_sum out=$out"
fi
# A dry run whose filter never spends either binding still fails the recording assertion
# (against the staged preview), and still writes nothing.
before_sum="$(sha256sum "$ROOT/specs/state.json" | awk '{print $1}')"
out=$(SW "$ROOT" '.' --route-verdict-creation="$payload" --dry-run 2>&1); status=$?
after_sum="$(sha256sum "$ROOT/specs/state.json" | awk '{print $1}')"
if [[ "$status" -ne 0 && "$out" == *"[dry-run]"*"did not record"* && "$before_sum" == "$after_sum" ]]; then
  common_test_pass "--dry-run with a non-spending filter fails the recording assertion and writes nothing"
else
  common_test_fail "--dry-run with a non-spending filter did not behave as expected: status=$status out=$out"
fi
rm -rf "$ROOT"

echo ""
echo "Results: $PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ] || exit 1
exit 0

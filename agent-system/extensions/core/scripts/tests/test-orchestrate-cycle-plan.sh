#!/usr/bin/env bash
# test-orchestrate-cycle-plan.sh - Fixture suite for orchestrate-cycle-plan.sh, covering the four
# acceptance areas named by this script's originating dispatch (eligibility, per-candidate forced
# phases, verdict relay, lock refusal) plus the two named invariants (bare-vs-suffixed session_id,
# dry-run no-mutation).
#
# Structural model: test-orchestrate-triage-classify.sh's sandbox shape (copy real collaborator
# scripts into a synthetic $WORKDIR/.claude/scripts/ tree so deploy-root-guard.sh's `*/.claude`
# parent-directory check passes and every sibling script's own SCRIPT_DIR-anchored PROJECT_ROOT
# resolves into the fixture, never the real repo) combined with test-orchestrate-build-dispatch.sh's
# stub convention for collaborators whose OWN real behavior is out of scope for this suite.
#
# Two fixture modes, matching the SUT's own two-function split:
#   - DRY-RUN fixtures (Groups 1-3, 6): use the REAL orchestrate-batch-admit.sh,
#     orchestrate-triage-classify.sh, and task-lock.sh (check-only; --dry-run never calls acquire).
#     No orchestrate-build-dispatch.sh, skill-base.sh, or update-task-status.sh involvement at all
#     -- --dry-run never reaches them by construction, so this suite does not need to stub them
#     for these groups.
#   - LIVE fixtures (Groups 4-5): additionally stub orchestrate-build-dispatch.sh (records argv to
#     a log file, returns a fixed {dispatch_file, model} JSON) and update-task-status.sh (records
#     its own argv and exits 0) -- neither script's OWN real behavior is under test here, only the
#     SUT's calling contract with them (arguments passed, ordering, the bare-vs-suffixed session_id
#     split). skill-base.sh and task-lock.sh are the REAL, unmodified collaborators in every group.
#
# NOTE on fixture numbering: every project_number below is synthetic fixture data for this suite
# only, never a citation of a real orchestrator project — pass/fail messages accordingly say
# "candidate #N" / "project #N", never "task N", per rules/no-task-references-in-deliverables.md.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (a
# required collaborator script was not found).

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

SUT_SRC="$CORE_DIR/orchestrate-cycle-plan.sh"
require_file "$SUT_SRC"
for f in orchestrate-batch-admit.sh orchestrate-triage-classify.sh task-lock.sh \
         orchestrate-loop-guard-init.sh orchestrate-build-aux-dispatch.sh \
         deploy-root-guard.sh command-route-agent.sh skill-base.sh \
         orchestrate-recover-outcome.sh git-commit-scoped.sh issue-record.sh \
         plan-cloud-target-harvest.sh \
         lib/common.sh lib/file-scope-overlap.sh lib/continuation-pointer-lib.sh \
         lib/manifest-routing-lib.sh lib/phase-heading-patterns.sh lib/deploy-baseline-lib.sh \
         lib/task-lookup-lib.sh lib/deploy-ledger-lib.sh lib/return-meta-status-vocabulary.sh \
         lib/territory-contention-lib.sh lib/task-classification-lib.sh \
         lib/redeploy-checkpoint-lib.sh lib/batch-gate-marker-lib.sh \
         lib/batch-admission-lib.sh lib/transient-blocker-lib.sh \
         lib/dependency-liveness-lib.sh; do
  require_file "$CORE_DIR/$f"
done
require_file "$CORE_DIR/../context/reference/orchestrator-critical-paths.json"

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 2
fi

common_test_workdir_init

mkdir -p "$WORKDIR/.claude/scripts/lib" "$WORKDIR/.claude/context/reference" "$WORKDIR/specs" "$WORKDIR/specs/.orchestration"
for f in orchestrate-cycle-plan.sh orchestrate-batch-admit.sh orchestrate-triage-classify.sh \
         task-lock.sh orchestrate-loop-guard-init.sh orchestrate-build-aux-dispatch.sh \
         deploy-root-guard.sh command-route-agent.sh skill-base.sh orchestrate-recover-outcome.sh \
         issue-record.sh plan-cloud-target-harvest.sh; do
  cp "$CORE_DIR/$f" "$WORKDIR/.claude/scripts/$f"
done
for f in common.sh file-scope-overlap.sh continuation-pointer-lib.sh manifest-routing-lib.sh \
         phase-heading-patterns.sh deploy-baseline-lib.sh task-lookup-lib.sh deploy-ledger-lib.sh \
         runtime-file-patterns.sh return-meta-status-vocabulary.sh territory-contention-lib.sh \
         task-classification-lib.sh redeploy-checkpoint-lib.sh batch-gate-marker-lib.sh \
         batch-admission-lib.sh transient-blocker-lib.sh dependency-liveness-lib.sh; do
  cp "$CORE_DIR/lib/$f" "$WORKDIR/.claude/scripts/lib/$f"
done
cp "$CORE_DIR/../context/reference/orchestrator-critical-paths.json" \
   "$WORKDIR/.claude/context/reference/orchestrator-critical-paths.json"
# shared-record-paths.json (goal (b)): copied here, once, for the integrated three-mechanism
# fixture (Group 50) -- the REAL orchestrate-batch-admit.sh copied into this sandbox resolves it
# relative to ITS OWN SCRIPT_DIR, exactly like orchestrator-critical-paths.json above; absent
# from the sandbox, it degrades to an empty list and a shared-record-only overlap would show as
# an ordinary real-path collision instead.
if [ -f "$CORE_DIR/../context/reference/shared-record-paths.json" ]; then
  cp "$CORE_DIR/../context/reference/shared-record-paths.json" \
     "$WORKDIR/.claude/context/reference/shared-record-paths.json"
fi
chmod +x "$WORKDIR"/.claude/scripts/*.sh

SUT="$WORKDIR/.claude/scripts/orchestrate-cycle-plan.sh"
STATE_FILE="$WORKDIR/specs/state.json"

write_state() {
  # Usage: write_state <<'EOF' ... EOF   (writes stdin to STATE_FILE)
  cat > "$STATE_FILE"
}

reset_lock_dirs() {
  find "$WORKDIR/specs" -maxdepth 2 -type d -name '.lock' -exec rm -rf {} + 2>/dev/null || true
}

run_sut() {
  # Usage: run_sut <session_id> [extra args...] -- <project_number...>
  local args=() nums=() in_nums=false
  for a in "$@"; do
    if [ "$a" = "--" ]; then in_nums=true; continue; fi
    if [ "$in_nums" = "true" ]; then nums+=("$a"); else args+=("$a"); fi
  done
  local stdout_file stderr_file
  stdout_file="$(mktemp)"; stderr_file="$(mktemp)"
  bash "$SUT" "${args[@]}" --state-file "$STATE_FILE" "${nums[@]}" >"$stdout_file" 2>"$stderr_file"
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

jqf() { echo "$LAST_STDOUT" | jq -r "$1" 2>/dev/null; }

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 1: Eligibility -- status never gates; a failed predecessor blocks
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 1: eligibility (status-not-gated; failed-predecessor blocks)"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 101, "project_name": "g1_abandoned", "task_type": "general", "status": "abandoned", "description": "abandoned predecessor", "dependencies": [], "file_scope": []},
    {"project_number": 102, "project_name": "g1_dependent", "task_type": "general", "status": "not_started", "description": "depends on an abandoned predecessor", "dependencies": [101], "file_scope": []},
    {"project_number": 103, "project_name": "g1_researching", "task_type": "general", "status": "researching", "description": "in-flight status must still be eligible", "dependencies": [], "file_scope": []}
  ]
}
EOF
run_sut --session g1_sess --dry-run -- 101 102 103
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "eligibility: SUT exits 0"
else
  common_test_fail "eligibility: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 103)) | length')" = "1" ] && \
   [ "$(jqf '.dispatch | map(select(.task == 103)) | .[0].phase')" = "research" ]; then
  common_test_pass "eligibility: candidate #103 in 'researching' status dispatches to research (status never gates)"
else
  common_test_fail "eligibility: candidate #103 did not dispatch to research (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.blocked | map(select(.task == 102)) | length')" = "1" ]; then
  common_test_pass "eligibility: candidate #102 with an abandoned predecessor is blocked"
else
  common_test_fail "eligibility: candidate #102 was not blocked (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 102)) | length')" = "0" ] && \
   [ "$(jqf '.deferred | map(select(.task == 102)) | length')" = "0" ]; then
  common_test_pass "eligibility: blocked candidate #102 is absent from dispatch and deferred"
else
  common_test_fail "eligibility: candidate #102 leaked into dispatch or deferred (stdout: $LAST_STDOUT)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 2: Per-candidate forced phases -- canonical ordering, stop-after-last-named fall-through
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 2: per-candidate forced phases (canonical ordering)"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 201, "project_name": "g2_forced", "task_type": "general", "status": "implementing", "description": "would normally dispatch to implement, but is force-sequenced", "dependencies": [], "file_scope": []},
    {"project_number": 202, "project_name": "g2_plain", "task_type": "general", "status": "researched", "description": "ordinary status-derived classification, no forcing in this separate invocation", "dependencies": [], "file_scope": []}
  ]
}
EOF
run_sut --session g2_sess --dry-run --force-phases "implement,research" -- 201
if [ "$(jqf '.dispatch | map(select(.task == 201)) | .[0].phase')" = "research" ]; then
  common_test_pass "forced-phases: canonical order wins over typed order (research dispatched first, not implement)"
else
  common_test_fail "forced-phases: candidate #201 did not dispatch to research first (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 201)) | .[0].force')" = "true" ]; then
  common_test_pass "forced-phases: dispatch row's force field is true for a task whose phase was popped off force_phases_remaining this cycle"
else
  common_test_fail "forced-phases: expected .dispatch[].force=true for candidate #201, got: $LAST_STDOUT"
fi
# A separate invocation (no --force-phases, a fresh session so no queue carries over) against the
# SAME candidate set's other member proves the mechanism is gated by the flag, not hardcoded.
run_sut --session g2_sess_plain --dry-run -- 202
if [ "$(jqf '.dispatch | map(select(.task == 202)) | .[0].phase')" = "plan" ]; then
  common_test_pass "forced-phases: without --force-phases, classification stays ordinary status-derived (researched -> plan)"
else
  common_test_fail "forced-phases: candidate #202 did not classify status-derived (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 202)) | .[0].force')" = "false" ]; then
  common_test_pass "forced-phases: dispatch row's force field is false for an ordinary status-derived dispatch"
else
  common_test_fail "forced-phases: expected .dispatch[].force=false for candidate #202, got: $LAST_STDOUT"
fi
# Stop-after-the-last-forced-phase (Phase 3 fix; this task no longer "falls through" once its
# queue empties) is exercised on the LIVE path (Group 4/5's stubbed build-dispatch/
# update-task-status fixture, below), since --dry-run never persists force_phases_remaining or
# forced_round_seeded across invocations by design (matches its "mutates nothing" contract);
# there is nothing to stop-after FROM in a single, non-persisting dry-run call. See the
# "stop-after-last-named" assertions inside Group 4/5.

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 3: Verdict relay -- 2+ self-modifying candidates; ORDERING CONSTRAINT text; forbidden
# literals absent from the script
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 3: verdict relay (self-modifying tie-breaker; forbidden-literal negative assertion)"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 301, "project_name": "g3_sm_one", "task_type": "general", "status": "planned", "description": "self-modifying candidate one", "dependencies": [], "file_scope": ["agent-system/extensions/core/scripts/task-lock.sh"]},
    {"project_number": 302, "project_name": "g3_sm_two", "task_type": "general", "status": "planned", "description": "self-modifying candidate two", "dependencies": [], "file_scope": ["agent-system/extensions/core/scripts/update-task-status.sh"]}
  ]
}
EOF
run_sut --session g3_sess --dry-run -- 301 302
admit_reason_301=$(bash "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh" --invocation-count 2 --session-id g3_sess 301 302 2>/dev/null | jq -r 'select(.task_number == 301) | .reason // empty')
deferred_reason_301=$(jqf '.deferred | map(select(.task == 301)) | .[0].reason // empty')
deferred_reason_302=$(jqf '.deferred | map(select(.task == 302)) | .[0].reason // empty')
one_deferred_one_admitted=false
if { [ "$(jqf '.dispatch | map(select(.task==301))|length')" = "1" ] && [ "$deferred_reason_302" != "" ]; } || \
   { [ "$(jqf '.dispatch | map(select(.task==302))|length')" = "1" ] && [ "$deferred_reason_301" != "" ]; }; then
  one_deferred_one_admitted=true
fi
if [ "$one_deferred_one_admitted" = "true" ]; then
  common_test_pass "verdict-relay: designated (lowest-numbered) self-modifying candidate dispatches, the other defers"
else
  common_test_fail "verdict-relay: expected exactly one admitted + one deferred self-modifying candidate (stdout: $LAST_STDOUT)"
fi
relayed_reason=$(jqf '.deferred[0].reason // empty')
if echo "$relayed_reason" | grep -q "ORDERING CONSTRAINT"; then
  common_test_pass "verdict-relay: deferred reason names the ORDERING CONSTRAINT text verbatim"
else
  common_test_fail "verdict-relay: ORDERING CONSTRAINT text missing from relayed reason ('$relayed_reason')"
fi
if [ -n "$admit_reason_301" ] && [ "$deferred_reason_301" = "$admit_reason_301" ]; then
  common_test_pass "verdict-relay: relayed reason is byte-identical to the admission script's own .reason"
elif [ -z "$deferred_reason_301" ]; then
  common_test_info "verdict-relay: candidate #301 was the admitted (not deferred) side this run; byte-identity checked via #302 instead"
  admit_reason_302=$(bash "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh" --invocation-count 2 --session-id g3_sess 301 302 2>/dev/null | jq -r 'select(.task_number == 302) | .reason // empty')
  if [ -n "$admit_reason_302" ] && [ "$deferred_reason_302" = "$admit_reason_302" ]; then
    common_test_pass "verdict-relay: relayed reason is byte-identical to the admission script's own .reason (#302)"
  else
    common_test_fail "verdict-relay: relayed reason diverges from the admission script's own .reason"
  fi
else
  common_test_fail "verdict-relay: relayed reason diverges from the admission script's own .reason"
fi

if grep -q "runs solo only" "$SUT_SRC" || grep -q "re-run it alone" "$SUT_SRC"; then
  common_test_fail "verdict-relay: forbidden literal ('runs solo only' or 're-run it alone') found in orchestrate-cycle-plan.sh"
else
  common_test_pass "verdict-relay: forbidden literals absent from orchestrate-cycle-plan.sh"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 4/5: Lock refusal + session-id invariant (LIVE path; stubbed build-dispatch/update-status)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 4/5: lock refusal removes a candidate from the batch; bare-vs-suffixed session_id invariant"

ARGV_LOG="$WORKDIR/build-dispatch-argv.log"
: > "$ARGV_LOG"
# Writes a REAL file with a byte-compatible `## Identity` / `- dispatch_seq:` line (not just a
# notional "/fake/..." path) so the production post-compose Identity-vs-state consistency check
# (DELIVERABLE 2) has something real to read -- same convention as Group 19's own stub.
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$ARGV_LOG"
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"

UTS_LOG="$WORKDIR/update-task-status-argv.log"
: > "$UTS_LOG"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$UTS_LOG"
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 401, "project_name": "g4_plan_candidate", "task_type": "general", "status": "researched", "description": "plan-phase live dispatch", "dependencies": [], "file_scope": ["specs/g4-scope/401"]},
    {"project_number": 402, "project_name": "g4_implement_candidate", "task_type": "general", "status": "implementing", "description": "implement-phase live dispatch", "dependencies": [], "file_scope": ["specs/g4-scope/402"]},
    {"project_number": 403, "project_name": "g4_locked_candidate", "task_type": "general", "status": "implementing", "description": "pre-locked by a foreign, fresh session", "dependencies": [], "file_scope": ["specs/g4-scope/403"]}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/403_g4_locked_candidate/.lock"
cat > "$WORKDIR/specs/403_g4_locked_candidate/.lock/holder.json" <<'EOF'
{"session_id": "FOREIGN_SESSION", "task_number": 403, "operation": "implement", "acquired_at": "2026-01-01T00:00:00Z", "heartbeat_at": "2099-01-01T00:00:00Z", "command": "test", "pid": 1, "pid_source": "test"}
EOF

run_sut --session g45_sess -- 401 402 403

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "live: SUT exits 0"
else
  common_test_fail "live: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

if [ "$(jqf '.dispatch | map(select(.task == 403)) | length')" = "0" ] && \
   [ "$(jqf '.deferred | map(select(.task == 403)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 403)) | length')" = "0" ]; then
  common_test_pass "lock-refusal: locked candidate #403 is absent from dispatch, present in deferred, absent from blocked"
else
  common_test_fail "lock-refusal: candidate #403 bucketing wrong (stdout: $LAST_STDOUT)"
fi

if [ "$(jqf '.dispatch | map(select(.task == 401)) | length')" = "1" ] && \
   [ "$(jqf '.dispatch | map(select(.task == 402)) | length')" = "1" ]; then
  common_test_pass "lock-refusal: sibling (unlocked) candidates still dispatch this cycle"
else
  common_test_fail "lock-refusal: an unlocked sibling failed to dispatch (stdout: $LAST_STDOUT)"
fi

plan_argv=$(grep '^401 plan' "$ARGV_LOG" || true)
implement_argv=$(grep '^402 implement' "$ARGV_LOG" || true)
if echo "$plan_argv" | grep -q -- "--session g45_sess_401"; then
  common_test_pass "session-id invariant: plan dispatch uses the SUFFIXED session id for orchestrate-build-dispatch.sh"
else
  common_test_fail "session-id invariant: plan dispatch argv missing suffixed session id (argv: '$plan_argv')"
fi
if echo "$implement_argv" | grep -q -- "--session g45_sess " || echo "$implement_argv" | grep -qE -- "--session g45_sess\$"; then
  common_test_pass "session-id invariant: implement dispatch uses the BARE session id for orchestrate-build-dispatch.sh"
else
  common_test_fail "session-id invariant: implement dispatch argv missing bare session id (argv: '$implement_argv')"
fi

plan_preflight=$(grep '^preflight 401 plan' "$UTS_LOG" || true)
implement_preflight=$(grep '^preflight 402 implement' "$UTS_LOG" || true)
if echo "$plan_preflight" | grep -q "g45_sess_401"; then
  common_test_pass "session-id invariant: skill_preflight_update receives the SUFFIXED session id for plan"
else
  common_test_fail "session-id invariant: plan preflight argv missing suffixed session id (argv: '$plan_preflight')"
fi
if echo "$implement_preflight" | grep -q "g45_sess\$"; then
  common_test_pass "session-id invariant: skill_preflight_update receives the BARE session id for implement"
else
  common_test_fail "session-id invariant: implement preflight argv missing bare session id (argv: '$implement_preflight')"
fi

mt_state_file_live="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g45_sess.json"
if [ -f "$mt_state_file_live" ]; then
  dispatch_seq_count=$(jq -r '.dispatch_seq | keys | length' "$mt_state_file_live" 2>/dev/null)
  if [ "$dispatch_seq_count" = "2" ]; then
    common_test_pass "session-id invariant: dispatch_seq minted for both dispatched candidates in one mt_state_file"
  else
    common_test_fail "session-id invariant: expected 2 dispatch_seq entries, got '$dispatch_seq_count'"
  fi
else
  common_test_fail "session-id invariant: mt_state_file not written for live dispatch"
fi

# Batch-gate-pending marker (gate-ceiling-fit Phase 4): this cycle dispatched candidate #402's
# implement phase (confirmed above), so the marker must exist, carry this session's own id and
# pid, and list candidate #402's own dispatch_seq -- exercised here rather than in a dedicated
# fixture because this group already stands up the one precondition that matters (a real,
# non-dry-run implement-phase dispatch) and re-deriving it from scratch would duplicate this
# exact setup.
marker_file_live="$WORKDIR/specs/.orchestration/batch-gate-pending-g45_sess.json"
if [ -f "$marker_file_live" ]; then
  common_test_pass "batch-gate-pending marker: written after a cycle with a real implement dispatch"
  marker_sid=$(jq -r '.session_id' "$marker_file_live" 2>/dev/null)
  marker_has_candidate=$(jq -r '.dispatch_seq | has("402")' "$marker_file_live" 2>/dev/null)
  if [ "$marker_sid" = "g45_sess" ] && [ "$marker_has_candidate" = "true" ]; then
    common_test_pass "batch-gate-pending marker: carries this session's own id and candidate #402's dispatch_seq"
  else
    common_test_fail "batch-gate-pending marker: wrong shape (session_id='$marker_sid', has candidate='$marker_has_candidate')" "$(cat "$marker_file_live")"
  fi
else
  common_test_fail "batch-gate-pending marker: not written after a cycle with a real implement dispatch"
fi

common_test_info "Group 4/5 (continued): per-candidate forced-phase stop-after-last-named (LIVE)"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 501, "project_name": "g5_fallthrough", "task_type": "general", "status": "implementing", "description": "single-item forced queue; must STOP (never fall through to status-derived implement) once exhausted", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
: > "$ARGV_LOG"
# --no-plan-cache on both calls below: this group's own domain is force_phases_remaining
# fall-through across two LIVE cycles of the SAME session with no simulated postflight/consumption
# in between (see the plan-cache-aware comment ahead of the cycle-2 call). Left plan-cache-enabled,
# cycle 2 would legitimately replay cycle 1's still-unconsumed cached plan (same forced-research
# row) rather than recompute -- correct behavior for the plan cache, but not what THIS group tests.
run_sut --session g5_fallthrough_sess --no-plan-cache --force-phases "research" -- 501
cycle1_phase=$(jqf '.dispatch | map(select(.task == 501)) | .[0].phase')
if [ "$cycle1_phase" = "research" ]; then
  common_test_pass "stop-after-last-named: cycle 1 forces the named phase (research) despite status implementing"
else
  common_test_fail "stop-after-last-named: cycle 1 did not force research (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 501)) | .[0].force')" = "true" ]; then
  common_test_pass "stop-after-last-named: cycle 1's dispatch row carries force=true (live path, not just --dry-run)"
else
  common_test_fail "stop-after-last-named: expected .dispatch[].force=true on cycle 1 (live path), got: $LAST_STDOUT"
fi

# Batch-gate-pending marker (gate-ceiling-fit Phase 4): cycle 1 above dispatched a RESEARCH
# phase only (no implement dispatch this cycle) -- the marker must NOT be written, mirroring
# orchestrate-batch-gate.sh's own no-op trigger condition (both read the exact same
# `.implement_agents` emptiness).
marker_file_research_only="$WORKDIR/specs/.orchestration/batch-gate-pending-g5_fallthrough_sess.json"
if [ ! -f "$marker_file_research_only" ]; then
  common_test_pass "batch-gate-pending marker: NOT written after a research-only cycle"
else
  common_test_fail "batch-gate-pending marker: unexpectedly written after a research-only cycle" "$(cat "$marker_file_research_only")"
fi

# Cycle 2, same session (mt_state_file persists live state across separate invocations, mirroring
# how the thin lead's loop calls this script once per cycle): the one-item queue popped in cycle 1
# is now empty AND this run itself seeded it (forced_round_seeded[501]=true) -- Phase 3's fix
# means this task is now excluded, terminal for the REST OF THIS RUN: zero dispatch rows, one
# blocked[] row carrying the "forced round complete" reason, status unchanged, cycle_counts
# unchanged. This inverts the OLD (defective) expectation that cycle 2 would fall through to
# ORDINARY status-derived classification (implement) -- it must NOT any more. No --force-phases
# is passed this time, proving the exclusion is driven by the persisted forced_round_seeded
# marker, not by the flag's absence alone.
g5_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g5_fallthrough_sess.json"
g5_status_before=$(jq -r '.active_projects[] | select(.project_number == 501) | .status' "$STATE_FILE")
g5_cycle_before=$(jq -r --arg t "501" '.cycle_counts[$t] // 0' "$g5_mt_state" 2>/dev/null)
run_sut --session g5_fallthrough_sess --no-plan-cache -- 501
g5_status_after=$(jq -r '.active_projects[] | select(.project_number == 501) | .status' "$STATE_FILE")
g5_cycle_after=$(jq -r --arg t "501" '.cycle_counts[$t] // 0' "$g5_mt_state" 2>/dev/null)
if [ "$(jqf '.dispatch | map(select(.task == 501)) | length')" = "0" ]; then
  common_test_pass "stop-after-last-named: cycle 2 dispatches nothing once the forced queue this run seeded is exhausted (stop, not fall-through)"
else
  common_test_fail "stop-after-last-named: expected zero dispatch rows for candidate #501 on cycle 2, got: $LAST_STDOUT"
fi
if [ "$(jqf '.blocked | map(select(.task == 501 and (.reason | contains("forced round complete")))) | length')" = "1" ]; then
  common_test_pass "stop-after-last-named: cycle 2 emits exactly one blocked[] row carrying the forced-round-complete reason"
else
  common_test_fail "stop-after-last-named: expected one blocked[] row with the forced-round-complete reason, got: $LAST_STDOUT"
fi
if [ "$g5_status_before" = "$g5_status_after" ]; then
  common_test_pass "stop-after-last-named: status unchanged across the exclusion cycle ($g5_status_after)"
else
  common_test_fail "stop-after-last-named: status changed -- before='$g5_status_before' after='$g5_status_after'"
fi
if [ "$g5_cycle_before" = "$g5_cycle_after" ]; then
  common_test_pass "stop-after-last-named: cycle_counts unchanged across the exclusion cycle ($g5_cycle_after)"
else
  common_test_fail "stop-after-last-named: cycle_counts changed -- before='$g5_cycle_before' after='$g5_cycle_after'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 6: Dry-run no-mutation -- state.json, mt_state_file, and .lock/ unchanged across a run
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 6: dry-run mutates nothing"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 601, "project_name": "g6_candidate", "task_type": "general", "status": "not_started", "description": "dry-run no-mutation check", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g6_sess.json"
rm -rf "$WORKDIR/specs/601_g6_candidate"
before_checksum=$(find "$WORKDIR/specs" -type f | sort | xargs -I{} md5sum {} 2>/dev/null | md5sum)
run_sut --session g6_sess --dry-run -- 601
after_checksum=$(find "$WORKDIR/specs" -type f | sort | xargs -I{} md5sum {} 2>/dev/null | md5sum)
if [ "$before_checksum" = "$after_checksum" ]; then
  common_test_pass "dry-run: specs/ tree (state.json, mt_state_file, .lock/) is byte-identical before and after"
else
  common_test_fail "dry-run: specs/ tree changed across a --dry-run invocation"
fi
if [ -d "$WORKDIR/specs/601_g6_candidate" ]; then
  common_test_fail "dry-run: candidate directory was created despite --dry-run"
else
  common_test_pass "dry-run: no candidate directory created"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 6b: --dry-run must not write the auto-serialization-edge dependency through
# update-task-status.sh (failing-first at HEAD). Group 6 above uses a single candidate, so it
# never reaches the in_batch file_scope_collision defer arm at all; this group uses the REAL
# orchestrate-batch-admit.sh (still unstubbed at this point in the suite) over TWO candidates
# with an identical declared file_scope entry and no existing dependencies[] edge, which that
# script's own pre-existing in_batch collision check (scopes_overlap_first) unconditionally
# defers one side of. Group 4/5's argv-logging update-task-status.sh stub (staged above) never
# touches state.json, so it would silently mask the defect under test -- the REAL
# update-task-status.sh/state-write.sh/validate-state.sh are swapped in for this group only and
# the stub is restored immediately after, mirroring Group 48's own later swap-in precedent.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 6b: dry-run does not write the auto-serialization-edge dependency (failing-first)"

cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
cp "$CORE_DIR/state-write.sh" "$WORKDIR/.claude/scripts/state-write.sh"
cp "$CORE_DIR/validate-state.sh" "$WORKDIR/.claude/scripts/validate-state.sh"
[ -f "$CORE_DIR/lib/redeploy-remedy-lib.sh" ] && cp "$CORE_DIR/lib/redeploy-remedy-lib.sh" "$WORKDIR/.claude/scripts/lib/redeploy-remedy-lib.sh"
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh" "$WORKDIR/.claude/scripts/state-write.sh" "$WORKDIR/.claude/scripts/validate-state.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 621, "project_name": "g6b_peer", "task_type": "general", "status": "not_started", "description": "Group 6b: the peer that would stay admitted in a live run", "dependencies": [], "file_scope": ["scope/g6b-shared"]},
    {"project_number": 622, "project_name": "g6b_dependent", "task_type": "general", "status": "not_started", "description": "Group 6b: the candidate a live run would defer", "dependencies": [], "file_scope": ["scope/g6b-shared"]}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g6b_sess.json"
rm -rf "$WORKDIR/specs/621_g6b_peer" "$WORKDIR/specs/622_g6b_dependent"

before_checksum=$(find "$WORKDIR/specs" -type f | sort | xargs -I{} md5sum {} 2>/dev/null | md5sum)
run_sut --session g6b_sess --dry-run --no-plan-cache -- 621 622
after_checksum=$(find "$WORKDIR/specs" -type f | sort | xargs -I{} md5sum {} 2>/dev/null | md5sum)

if [ "$before_checksum" = "$after_checksum" ]; then
  common_test_pass "Group 6b: specs/ tree is byte-identical across a colliding-pair --dry-run"
else
  common_test_fail "Group 6b: specs/ tree changed across a colliding-pair --dry-run (the auto-serialization-edge write is reachable under --dry-run)"
fi

g6b_deps=$(jq -c '.active_projects[] | select(.project_number == 622) | .dependencies // []' "$STATE_FILE")
if [ "$g6b_deps" = "[]" ]; then
  common_test_pass "Group 6b: candidate #622's dependencies stayed empty under --dry-run"
else
  common_test_fail "Group 6b: candidate #622 gained a dependency under --dry-run: $g6b_deps"
fi

if [[ "$LAST_STDERR" == *"#622"* && "$LAST_STDERR" == *"#621"* && "$LAST_STDERR" == *"scope/g6b-shared"* ]]; then
  common_test_pass "Group 6b: stderr reports the proposed edge (both task numbers and the overlapping path)"
else
  common_test_fail "Group 6b: stderr does not report the proposed edge: $LAST_STDERR"
fi

if [[ "$LAST_STDERR" != *"AUTO-EDGE"* ]]; then
  common_test_pass "Group 6b: no AUTO-EDGE line under --dry-run (that line is live-only)"
else
  common_test_fail "Group 6b: unexpected live AUTO-EDGE line under --dry-run: $LAST_STDERR"
fi

# Restore Group 4/5's argv-logging stub so later groups' expectations are unaffected by this
# group's temporary REAL swap-in.
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$UTS_LOG"
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 7: Dependency resolution spans the ARCHIVE -- regression guard
#
# The defect this group exists to prevent: archival (which moves every terminal project out of
# `.active_projects` and into the sibling archive) made a COMPLETED predecessor unresolvable, and
# an unresolvable predecessor was read as "still in flight". Every dependent candidate therefore
# became permanently un-dispatchable -- and, worse, was dropped SILENTLY: absent from dispatch,
# from deferred, and from blocked alike, visible only as the aggregate `no_eligible_stuck` stop
# message. These three cases pin the resolution semantics (archived-completed satisfies;
# archived-abandoned still blocks) and the reporting rule (a genuinely unresolvable edge is named
# in blocked[], never dropped).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 7: dependency resolution spans the archive (archived predecessor is not 'in flight')"
mkdir -p "$WORKDIR/specs/archive"
cat > "$WORKDIR/specs/archive/state.json" <<'EOF'
{
  "completed_projects": [
    {"project_number": 700, "project_name": "g7_archived_done", "status": "completed"},
    {"project_number": 702, "project_name": "g7_archived_orphan", "status": "orphan_archived"}
  ],
  "archived_projects": [
    {"project_number": 701, "project_name": "g7_archived_dropped", "status": "abandoned"}
  ]
}
EOF
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 710, "project_name": "g7_after_completed", "task_type": "general", "status": "not_started", "description": "predecessor was archived as completed", "dependencies": [700], "file_scope": []},
    {"project_number": 711, "project_name": "g7_after_abandoned", "task_type": "general", "status": "not_started", "description": "predecessor was archived as abandoned", "dependencies": [701], "file_scope": []},
    {"project_number": 712, "project_name": "g7_dangling", "task_type": "general", "status": "not_started", "description": "predecessor exists nowhere at all", "dependencies": [9999], "file_scope": []},
    {"project_number": 713, "project_name": "g7_after_orphan", "task_type": "general", "status": "not_started", "description": "predecessor was archived by orphan recovery", "dependencies": [702], "file_scope": []}
  ]
}
EOF
run_sut --session g7_sess --dry-run -- 710 711 712 713
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "archive-deps: SUT exits 0"
else
  common_test_fail "archive-deps: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 710)) | length')" = "1" ]; then
  common_test_pass "archive-deps: candidate #710 dispatches -- an archived COMPLETED predecessor is satisfied, not in-flight"
else
  common_test_fail "archive-deps: candidate #710 did not dispatch; archived completed predecessor read as unsatisfied (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.blocked | map(select(.task == 711)) | length')" = "1" ]; then
  common_test_pass "archive-deps: candidate #711 is blocked -- an archived ABANDONED predecessor still blocks"
else
  common_test_fail "archive-deps: candidate #711 was not blocked (stdout: $LAST_STDOUT)"
fi
g7_dangling_reason=$(jqf '.blocked | map(select(.task == 712)) | .[0].reason // ""')
if [ "$(jqf '.blocked | map(select(.task == 712)) | length')" = "1" ] && \
   [[ "$g7_dangling_reason" == *9999* ]]; then
  common_test_pass "archive-deps: candidate #712's dangling edge is reported in blocked[] and names the number"
else
  common_test_fail "archive-deps: candidate #712's dangling dependency was not reported in blocked[] (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 713)) | length')" = "1" ]; then
  common_test_pass "archive-deps: candidate #713 dispatches -- an orphan_archived predecessor is terminal, not in-flight"
else
  common_test_fail "archive-deps: candidate #713 did not dispatch (stdout: $LAST_STDOUT)"
fi
for n in 710 711 712 713; do
  in_dispatch=$(jqf ".dispatch | map(select(.task == $n)) | length")
  in_deferred=$(jqf ".deferred | map(select(.task == $n)) | length")
  in_blocked=$(jqf ".blocked | map(select(.task == $n)) | length")
  if [ "$((in_dispatch + in_deferred + in_blocked))" -ge 1 ]; then
    common_test_pass "archive-deps: candidate #$n is accounted for in exactly one bucket (never silently dropped)"
  else
    common_test_fail "archive-deps: candidate #$n vanished from the plan entirely -- the silent-drop regression (stdout: $LAST_STDOUT)"
  fi
done

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 8: Decision (a) — per-RUN cycle budget (resets every /orchestrate run; NOT seeded from
# the durable guard file's cycle_count any more), mode-aware max_cycles WITHIN one run, six
# forced runs in a row never refused for budget, and dispatch_seq durability across runs.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 8: per-RUN cycle budget"

# ── A fresh session starts cycle_counts at 0 regardless of the durable guard file's cycle_count
# -- the inverted core assertion (was: "resumes the prior cycle_count", now: "never seeded from
# it at all"). Pre-seed the durable guard file at cycle_count=5 (would have exhausted the OLD
# cross-invocation budget outright) and confirm a fresh session still dispatches normally.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 801, "project_name": "g8_budget", "task_type": "general", "status": "implementing", "description": "budget candidate", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/801_g8_budget"
mkdir -p "$WORKDIR/specs/801_g8_budget"
jq -n '{cycle_count: 5}' > "$WORKDIR/specs/801_g8_budget/.orchestrator-loop-guard"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_sess_a.json"

run_sut --session g8_sess_a -- 801
if [ "$(jqf '.dispatch | map(select(.task == 801)) | length')" = "1" ]; then
  common_test_pass "budget: a fresh session dispatches normally despite the durable guard's cycle_count=5 (never seeded from it)"
else
  common_test_fail "budget: a fresh session was blocked despite starting at cycle_counts=0 (stdout: $LAST_STDOUT)"
fi
g8a_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_sess_a.json"
if [ "$(jq -r --arg t "801" '.cycle_counts[$t] // 0' "$g8a_mt_state" 2>/dev/null)" = "1" ]; then
  common_test_pass "budget: in-session cycle_counts[801] is 1 after one dispatch this run (not 6)"
else
  common_test_fail "budget: cycle_counts[801] is not 1 after one dispatch (got: $(jq -c '.cycle_counts' "$g8a_mt_state" 2>/dev/null))"
fi
if [ "$(jq -r '.cycle_count // "absent"' "$WORKDIR/specs/801_g8_budget/.orchestrator-loop-guard")" = "5" ]; then
  common_test_pass "budget: the durable guard's own cycle_count is left untouched (inert historical data, never flushed by this engine any more)"
else
  common_test_fail "budget: the durable guard's cycle_count was unexpectedly modified (got: $(cat "$WORKDIR/specs/801_g8_budget/.orchestrator-loop-guard"))"
fi

# ── Mode-aware max_cycles bound WITHIN one run: base mode's 5 vs. hard mode's 13. Pre-seed the
# SESSION's own (in-session) cycle_counts directly rather than looping real dispatches -- this
# asserts the per-run bound's arithmetic against max_cycles_per_task, not the mechanics of
# reaching it, which Group 4/5 and elsewhere already exercise via real dispatch charges.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 802, "project_name": "g8_mode_aware", "task_type": "general", "status": "implementing", "description": "mode-aware max_cycles candidate", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_mode_base.json" "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_mode_hard.json"
jq -n --arg t "802" '{cycle_counts: {($t): 5}}' > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_mode_base.json"
jq -n --arg t "802" '{cycle_counts: {($t): 5}}' > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_mode_hard.json"

run_sut --session g8_mode_base -- 802
if [ "$(jqf '.blocked | map(select(.task == 802)) | length')" = "1" ] && \
   [[ "$(jqf '.blocked | map(select(.task == 802)) | .[0].reason')" == *MAX_CYCLES* ]]; then
  common_test_pass "budget: base mode (max_cycles=5) blocks a candidate already at cycle_counts=5 THIS run"
else
  common_test_fail "budget: base-mode candidate at cycle_counts=5 was not blocked for MAX_CYCLES (stdout: $LAST_STDOUT)"
fi

run_sut --session g8_mode_hard --hard -- 802
if [ "$(jqf '.dispatch | map(select(.task == 802)) | length')" = "1" ]; then
  common_test_pass "budget: hard mode (max_cycles=13) dispatches the SAME candidate at cycle_counts=5 THIS run"
else
  common_test_fail "budget: hard-mode candidate at cycle_counts=5 did not dispatch (stdout: $LAST_STDOUT)"
fi

# ── Batch-of-one budget-exhaustion stop, WITHIN one run (--dry-run never persists, so this
# reflects the bound purely from a pre-seeded in-session cycle_counts value).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 803, "project_name": "g8_exhausted", "task_type": "general", "status": "implementing", "description": "exhausted budget candidate", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_exhausted_sess.json"
jq -n --arg t "803" '{cycle_counts: {($t): 5}}' > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_exhausted_sess.json"

run_sut --session g8_exhausted_sess -- 803
if [ "$(jqf '.stop.reason')" = "max_cycles" ]; then
  common_test_pass "budget: a batch-of-one whose only task is budget-exhausted THIS run stops with reason=max_cycles"
else
  common_test_fail "budget: batch-of-one exhaustion did not stop with reason=max_cycles (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | length')" = "0" ]; then
  common_test_pass "budget: exhausted batch-of-one dispatches nothing"
else
  common_test_fail "budget: exhausted batch-of-one unexpectedly dispatched (stdout: $LAST_STDOUT)"
fi
if [[ "$(jqf '.stop.message')" != *continue-budget* ]] && [[ "$(jqf '.stop.message')" == *re-invoke* ]]; then
  common_test_pass "budget: the stop message names re-invoking /orchestrate, not the withdrawn --continue-budget flag"
else
  common_test_fail "budget: the stop message still references --continue-budget, or does not name re-invocation (got: $(jqf '.stop.message'))"
fi

# ── --continue-budget is withdrawn end to end: it is now an ordinary unrecognized flag.
run_sut --session g8_withdrawn_sess --continue-budget -- 803
if [ "$LAST_EXIT" -eq 2 ] && echo "$LAST_STDERR" | grep -q 'unrecognized flag'; then
  common_test_pass "budget: --continue-budget is withdrawn -- rejected as an unrecognized flag (exit 2)"
else
  common_test_fail "budget: --continue-budget was not rejected as unrecognized (exit $LAST_EXIT, stderr: $LAST_STDERR)"
fi

# ── Mixed batch, SHARED POOL: a task that has already spent five cycles keeps drawing from the
# batch pool (2 tasks x 5 = 10), so it is NOT excluded while the pool has room. Each task declares
# a distinct, non-overlapping file_scope so neither the absent-scope defer nor an in-batch scope
# collision can mask the budget gate under test.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 804, "project_name": "g8_mixed_spent", "task_type": "general", "status": "implementing", "description": "sibling that has already spent five cycles", "dependencies": [], "file_scope": ["lua/g8_mixed_804.lua"]},
    {"project_number": 805, "project_name": "g8_mixed_fresh", "task_type": "general", "status": "implementing", "description": "fresh sibling", "dependencies": [], "file_scope": ["lua/g8_mixed_805.lua"]}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_mixed_sess.json"
jq -n --arg t "804" '{cycle_counts: {($t): 5}}' > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_mixed_sess.json"

run_sut --session g8_mixed_sess -- 804 805
if [ "$(jqf '[.blocked[]? | select(.reason | test("MAX_CYCLES"))] | length')" = "0" ] && [ "$(jqf '.stop')" = "null" ]; then
  common_test_pass "budget: a pool of 10 with 5 spent leaves room -- no candidate is budget-excluded"
else
  common_test_fail "budget: a candidate was budget-excluded although the shared pool had room (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | length')" -ge 1 ]; then
  common_test_pass "budget: the batch still dispatches while the shared pool has room"
else
  common_test_fail "budget: nothing dispatched although the shared pool had room (stdout: $LAST_STDOUT)"
fi

# ── Pool exhaustion is BATCH-WIDE, and one task may spend more than its own contribution: 6 + 4
# reaches the 10-cycle pool with #804 six cycles deep, past the five it contributed. Every
# candidate is excluded in the same cycle and the batch stops for max_cycles.
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_pool_done.json"
jq -n '{cycle_counts: {"804": 6, "805": 4}}' > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_pool_done.json"

run_sut --session g8_pool_done -- 804 805
if [ "$(jqf '[.blocked[]? | select(.reason | test("MAX_CYCLES"))] | length')" = "2" ]; then
  common_test_pass "budget: an exhausted pool (6+4 of 10) excludes BOTH candidates, not just the over-spender"
else
  common_test_fail "budget: an exhausted pool did not exclude both candidates (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.stop.reason')" = "max_cycles" ] && [ "$(jqf '.dispatch | length')" = "0" ]; then
  common_test_pass "budget: an exhausted pool stops the batch with reason=max_cycles and dispatches nothing"
else
  common_test_fail "budget: an exhausted pool did not stop with reason=max_cycles (stdout: $LAST_STDOUT)"
fi

# ── Six forced runs in a row (separate sessions) on ONE task are never refused for budget --
# each run's cycle_counts starts fresh at 0, so no cross-run accumulation can ever reach
# max_cycles_per_task regardless of how many runs have already happened.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 806, "project_name": "g8_six_runs", "task_type": "general", "status": "not_started", "description": "six-forced-runs-in-a-row candidate", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
six_runs_ok=true
for i in 1 2 3 4 5 6; do
  if [ "$i" -gt 1 ]; then
    bash "$WORKDIR/.claude/scripts/task-lock.sh" release 806 "g8_six_run_$((i - 1))" >/dev/null 2>&1 || true
  fi
  rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_six_run_${i}.json"
  run_sut --session "g8_six_run_${i}" --force-phases research -- 806
  if [ "$(jqf '.dispatch | map(select(.task == 806)) | length')" != "1" ]; then
    six_runs_ok=false
    common_test_info "six-forced-runs: run $i did not dispatch (stdout: $LAST_STDOUT)"
  fi
  if [ "$(jqf '.blocked | map(select(.task == 806 and (.reason | test("MAX_CYCLES")))) | length')" != "0" ]; then
    six_runs_ok=false
    common_test_info "six-forced-runs: run $i was refused for MAX_CYCLES (stdout: $LAST_STDOUT)"
  fi
done
if [ "$six_runs_ok" = "true" ]; then
  common_test_pass "budget: six forced runs in a row (separate sessions) on one task are never refused for budget"
else
  common_test_fail "budget: at least one of six forced runs in a row was refused for budget (see INFO lines above)"
fi

# ── dispatch_seq never repeats across runs: two separate sessions dispatching the SAME task in
# succession must mint strictly increasing seq values, durably, even though cycle_counts itself
# resets every run.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 807, "project_name": "g8_seq_no_repeat", "task_type": "general", "status": "implementing", "description": "dispatch_seq durability candidate", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/807_g8_seq_no_repeat"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_seq_run1.json" "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g8_seq_run2.json"

run_sut --session g8_seq_run1 -- 807
g8_durable_seq_after_run1=$(jq -r '.dispatch_seq_counter // 0' "$WORKDIR/specs/807_g8_seq_no_repeat/.orchestrator-loop-guard" 2>/dev/null)
bash "$WORKDIR/.claude/scripts/task-lock.sh" release 807 g8_seq_run1 >/dev/null 2>&1 || true

# Simulate the realistic scenario this invariant actually protects: run1's dispatch was
# CONSUMED (a postflight ran; a real postflight's own first act is clearing pending_dispatch) --
# not simply never looked at again. Removing the recorded dispatch_file is the same
# proof-of-non-consumption idiom Group 19 case 3 and Group 24 already use. Without this, run2
# would correctly be recognized as an UNCONSUMED DISPATCH REPLAY of run1's own still-pending
# charge (this task's own fix) and legitimately reuse its seq rather than mint a new one -- that
# is NOT a "repeat" of the kind this invariant forbids (reusing a seq for a genuinely NEW,
# separately-charged dispatch); it is the single pending dispatch being recomposed in place.
g8_run1_dispatch_file=$(jqf '.dispatch[0].dispatch_file')
rm -f "$g8_run1_dispatch_file"

run_sut --session g8_seq_run2 -- 807
g8_durable_seq_after_run2=$(jq -r '.dispatch_seq_counter // 0' "$WORKDIR/specs/807_g8_seq_no_repeat/.orchestrator-loop-guard" 2>/dev/null)
if [ -n "$g8_durable_seq_after_run1" ] && [ -n "$g8_durable_seq_after_run2" ] && \
   [ "$g8_durable_seq_after_run2" -gt "$g8_durable_seq_after_run1" ]; then
  common_test_pass "budget: dispatch_seq_counter is durable and strictly increases across two separate runs on the same task ($g8_durable_seq_after_run1 -> $g8_durable_seq_after_run2)"
else
  common_test_fail "budget: dispatch_seq_counter did not durably increase across runs (run1=$g8_durable_seq_after_run1, run2=$g8_durable_seq_after_run2)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 9: H1 hard-mode per-phase dispatch (heading-scan, conformance gate, marker crosscheck,
# territory, fixed-agent-never fallthrough)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 9: H1 hard-mode per-phase dispatch"

# ── Case A: a non-conforming heading (3a-style) produces a blocked row, never a dispatch row ──
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 901, "project_name": "g9_nonconforming", "task_type": "general", "status": "implementing", "description": "H1 non-conforming heading", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/901_g9_nonconforming/plans"
cat > "$WORKDIR/specs/901_g9_nonconforming/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
### Phase 3a: Bad heading [NOT STARTED]
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g9a_sess.json"
: > "$ARGV_LOG"
run_sut --session g9a_sess --hard -- 901
if [ "$(jqf '.dispatch | map(select(.task == 901)) | length')" = "0" ] && \
   [ "$(jqf '.blocked | map(select(.task == 901)) | length')" = "1" ]; then
  common_test_pass "H1: a non-conforming heading blocks the candidate, never dispatches it"
else
  common_test_fail "H1: non-conforming-heading candidate not blocked as expected (stdout: $LAST_STDOUT)"
fi
if [[ "$(jqf '.blocked | map(select(.task == 901)) | .[0].reason')" == *"true next phase is UNKNOWN"* ]]; then
  common_test_pass "H1: blocked reason names the true-next-phase-UNKNOWN text"
else
  common_test_fail "H1: blocked reason missing the expected text (got: $(jqf '.blocked | map(select(.task == 901)) | .[0].reason'))"
fi

# ── Case B: marker/handoff mismatch -- blocked row AND the disputed heading downgrades to
# [PARTIAL] ──
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 902, "project_name": "g9_mismatch", "task_type": "general", "status": "implementing", "description": "H1 marker/handoff mismatch", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/902_g9_mismatch/plans"
cat > "$WORKDIR/specs/902_g9_mismatch/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
### Phase 2: Two [NOT STARTED]
EOF
cat > "$WORKDIR/specs/902_g9_mismatch/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "phases_completed": 0, "phases_total": 2}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g9b_sess.json"
: > "$ARGV_LOG"
run_sut --session g9b_sess --hard -- 902
if [ "$(jqf '.dispatch | map(select(.task == 902)) | length')" = "0" ] && \
   [ "$(jqf '.blocked | map(select(.task == 902)) | length')" = "1" ]; then
  common_test_pass "H1: a marker/handoff mismatch blocks the candidate, never dispatches it"
else
  common_test_fail "H1: mismatch candidate not blocked as expected (stdout: $LAST_STDOUT)"
fi
if [[ "$(jqf '.blocked | map(select(.task == 902)) | .[0].reason')" == *"MARKER/HANDOFF MISMATCH"* ]]; then
  common_test_pass "H1: blocked reason names MARKER/HANDOFF MISMATCH"
else
  common_test_fail "H1: blocked reason missing MARKER/HANDOFF MISMATCH text"
fi
if grep -q '^### Phase 1: One \[PARTIAL\]$' "$WORKDIR/specs/902_g9_mismatch/plans/01_plan.md"; then
  common_test_pass "H1: the disputed phase heading is downgraded to [PARTIAL] in place"
else
  common_test_fail "H1: disputed heading was not downgraded (plan content: $(cat "$WORKDIR/specs/902_g9_mismatch/plans/01_plan.md"))"
fi

# ── Case C: a well-formed plan with an open heading dispatches WITH --phase-number/--territory ──
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 903, "project_name": "g9_dispatch", "task_type": "general", "status": "implementing", "description": "H1 successful phase selection", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/903_g9_dispatch/plans"
cat > "$WORKDIR/specs/903_g9_dispatch/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
### Phase 2: Two [NOT STARTED]
EOF
cat > "$WORKDIR/specs/903_g9_dispatch/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "phases_completed": 1, "phases_total": 2}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g9c_sess.json"
: > "$ARGV_LOG"
run_sut --session g9c_sess --hard -- 903
if [ "$(jqf '.dispatch | map(select(.task == 903)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 903)) | length')" = "0" ]; then
  common_test_pass "H1: a well-formed open heading dispatches (not blocked)"
else
  common_test_fail "H1: well-formed candidate did not dispatch as expected (stdout: $LAST_STDOUT)"
fi
dispatch_argv=$(grep '^903 implement' "$ARGV_LOG" || true)
if echo "$dispatch_argv" | grep -q -- "--phase-number 2"; then
  common_test_pass "H1: orchestrate-build-dispatch.sh receives --phase-number 2 (the selected open phase)"
else
  common_test_fail "H1: --phase-number 2 missing from orchestrate-build-dispatch.sh argv (argv: '$dispatch_argv')"
fi
if echo "$dispatch_argv" | grep -q -- "--territory"; then
  common_test_pass "H1: orchestrate-build-dispatch.sh receives --territory for the hard-mode implement row"
else
  common_test_fail "H1: --territory missing from orchestrate-build-dispatch.sh argv (argv: '$dispatch_argv')"
fi

# ── Case D: no open heading, not inconclusive -- falls through to ORDINARY dispatch, never a
# --phase-number (never resolved through a phase-scoped path when nothing is left open) ──
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 904, "project_name": "g9_fallthrough", "task_type": "general", "status": "implementing", "description": "H1 no-open-heading fallthrough", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/904_g9_fallthrough/plans"
cat > "$WORKDIR/specs/904_g9_fallthrough/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
EOF
cat > "$WORKDIR/specs/904_g9_fallthrough/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "phases_completed": 1, "phases_total": 1}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g9d_sess.json"
: > "$ARGV_LOG"
run_sut --session g9d_sess --hard -- 904
if [ "$(jqf '.dispatch | map(select(.task == 904)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 904)) | length')" = "0" ]; then
  common_test_pass "H1: no open heading (not inconclusive) falls through to ordinary dispatch"
else
  common_test_fail "H1: no-open-heading candidate did not fall through as expected (stdout: $LAST_STDOUT)"
fi
fallthrough_argv=$(grep '^904 implement' "$ARGV_LOG" || true)
if echo "$fallthrough_argv" | grep -q -- "--phase-number"; then
  common_test_fail "H1: fallthrough dispatch unexpectedly carries --phase-number (argv: '$fallthrough_argv')"
else
  common_test_pass "H1: fallthrough dispatch carries no --phase-number (ordinary status-derived dispatch)"
fi

# ── Case E: --dry-run parity -- the SAME blocked verdict, with NO plan-file mutation ──
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 905, "project_name": "g9_dryrun", "task_type": "general", "status": "implementing", "description": "H1 dry-run parity", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/905_g9_dryrun/plans"
cat > "$WORKDIR/specs/905_g9_dryrun/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
### Phase 2: Two [NOT STARTED]
EOF
cat > "$WORKDIR/specs/905_g9_dryrun/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "phases_completed": 0, "phases_total": 2}
EOF
plan_before=$(cat "$WORKDIR/specs/905_g9_dryrun/plans/01_plan.md")
run_sut --session g9e_sess --hard --dry-run -- 905
if [ "$(jqf '.blocked | map(select(.task == 905)) | length')" = "1" ] && \
   [[ "$(jqf '.blocked | map(select(.task == 905)) | .[0].reason')" == *"MARKER/HANDOFF MISMATCH"* ]]; then
  common_test_pass "H1: --dry-run reports the SAME blocked verdict as the live path"
else
  common_test_fail "H1: --dry-run did not report the expected blocked verdict (stdout: $LAST_STDOUT)"
fi
plan_after=$(cat "$WORKDIR/specs/905_g9_dryrun/plans/01_plan.md")
if [ "$plan_before" = "$plan_after" ]; then
  common_test_pass "H1: --dry-run performs NO disputed-heading downgrade (mutates nothing)"
else
  common_test_fail "H1: --dry-run unexpectedly mutated the plan file"
fi

# ── Case F: phase 1 [BLOCKED] (Depends on: none), phase 2 [COMPLETED], phase 3 [NOT STARTED]
# (Depends on: 2) -- dispatches phase 3, never phase 1 (BLOCKED is never enterable) ──────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 906, "project_name": "g9_blocked_first", "task_type": "general", "status": "implementing", "description": "H1 enterable-phase: BLOCKED-first plan selects a later enterable phase", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/906_g9_blocked_first/plans"
cat > "$WORKDIR/specs/906_g9_blocked_first/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [BLOCKED]

**Depends on**: none

### Phase 2: Two [COMPLETED]
### Phase 3: Three [NOT STARTED]

**Depends on**: 2
EOF
cat > "$WORKDIR/specs/906_g9_blocked_first/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "phases_completed": 1, "phases_total": 3}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g9f_sess.json"
: > "$ARGV_LOG"
run_sut --session g9f_sess --hard -- 906
if [ "$(jqf '.dispatch | map(select(.task == 906)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 906)) | length')" = "0" ]; then
  common_test_pass "H1 Case F: BLOCKED-first plan dispatches (not blocked)"
else
  common_test_fail "H1 Case F: expected a dispatch, got (stdout: $LAST_STDOUT)"
fi
g9f_argv=$(grep '^906 implement' "$ARGV_LOG" || true)
if echo "$g9f_argv" | grep -q -- "--phase-number 3"; then
  common_test_pass "H1 Case F: dispatches with --phase-number 3, never 1"
else
  common_test_fail "H1 Case F: expected --phase-number 3 (argv: '$g9f_argv')"
fi

# ── Case G: phase 1 [COMPLETED], phase 2 [NOT STARTED] (Depends on: 4), phase 3 [NOT STARTED]
# (Depends on: 1), phase 4 [NOT STARTED] (Depends on: 1) -- dispatches phase 3, never phase 2
# (phase 2's own dependency, phase 4, is itself open) ─────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 907, "project_name": "g9_unmet_dep_first", "task_type": "general", "status": "implementing", "description": "H1 enterable-phase: unmet-dependency-first plan selects a later enterable phase", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/907_g9_unmet_dep_first/plans"
cat > "$WORKDIR/specs/907_g9_unmet_dep_first/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
### Phase 2: Two [NOT STARTED]

**Depends on**: 4

### Phase 3: Three [NOT STARTED]

**Depends on**: 1

### Phase 4: Four [NOT STARTED]

**Depends on**: 1
EOF
cat > "$WORKDIR/specs/907_g9_unmet_dep_first/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "phases_completed": 1, "phases_total": 4}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g9g_sess.json"
: > "$ARGV_LOG"
run_sut --session g9g_sess --hard -- 907
if [ "$(jqf '.dispatch | map(select(.task == 907)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 907)) | length')" = "0" ]; then
  common_test_pass "H1 Case G: unmet-dependency-first plan dispatches (not blocked)"
else
  common_test_fail "H1 Case G: expected a dispatch, got (stdout: $LAST_STDOUT)"
fi
g9g_argv=$(grep '^907 implement' "$ARGV_LOG" || true)
if echo "$g9g_argv" | grep -q -- "--phase-number 3"; then
  common_test_pass "H1 Case G: dispatches with --phase-number 3, never 2"
else
  common_test_fail "H1 Case G: expected --phase-number 3 (argv: '$g9g_argv')"
fi

# ── Case H: phase 1 [BLOCKED], phase 2 [NOT STARTED] (Depends on: 1) -- no phase is enterable:
# zero dispatch rows, exactly one blocked row naming NO ENTERABLE PHASE ──────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 908, "project_name": "g9_no_enterable", "task_type": "general", "status": "implementing", "description": "H1 enterable-phase: no phase enterable at all", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/908_g9_no_enterable/plans"
cat > "$WORKDIR/specs/908_g9_no_enterable/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [BLOCKED]

**Depends on**: none

### Phase 2: Two [NOT STARTED]

**Depends on**: 1
EOF
cat > "$WORKDIR/specs/908_g9_no_enterable/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "phases_completed": 0, "phases_total": 2}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g9h_sess.json"
: > "$ARGV_LOG"
run_sut --session g9h_sess --hard -- 908
if [ "$(jqf '.dispatch | map(select(.task == 908)) | length')" = "0" ] && \
   [ "$(jqf '.blocked | map(select(.task == 908)) | length')" = "1" ]; then
  common_test_pass "H1 Case H: no enterable phase -- zero dispatch rows, one blocked row"
else
  common_test_fail "H1 Case H: expected zero dispatch / one blocked row (stdout: $LAST_STDOUT)"
fi
if [[ "$(jqf '.blocked | map(select(.task == 908)) | .[0].reason')" == *"NO ENTERABLE PHASE"* ]]; then
  common_test_pass "H1 Case H: blocked reason names NO ENTERABLE PHASE"
else
  common_test_fail "H1 Case H: blocked reason missing NO ENTERABLE PHASE text (got: $(jqf '.blocked | map(select(.task == 908)) | .[0].reason'))"
fi

# ── Case I: --dry-run parity over Case H's fixture -- identical blocked verdict, plan file
# byte-identical before and after ─────────────────────────────────────────────────────────────
g9i_plan_before=$(cat "$WORKDIR/specs/908_g9_no_enterable/plans/01_plan.md")
run_sut --session g9i_sess --hard --dry-run -- 908
if [ "$(jqf '.dispatch | map(select(.task == 908)) | length')" = "0" ] && \
   [ "$(jqf '.blocked | map(select(.task == 908)) | length')" = "1" ] && \
   [[ "$(jqf '.blocked | map(select(.task == 908)) | .[0].reason')" == *"NO ENTERABLE PHASE"* ]]; then
  common_test_pass "H1 Case I: --dry-run reports the SAME NO ENTERABLE PHASE blocked verdict"
else
  common_test_fail "H1 Case I: --dry-run did not report the expected blocked verdict (stdout: $LAST_STDOUT)"
fi
g9i_plan_after=$(cat "$WORKDIR/specs/908_g9_no_enterable/plans/01_plan.md")
if [ "$g9i_plan_before" = "$g9i_plan_after" ]; then
  common_test_pass "H1 Case I: --dry-run mutates nothing (plan file byte-identical)"
else
  common_test_fail "H1 Case I: --dry-run unexpectedly mutated the plan file"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 10: Decision 2 — aux_dispatch[] emission (fixed agents, per-task caps, chaining,
# mutual exclusion, --dry-run parity)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 10: aux_dispatch[] emission"

# The REAL orchestrate-build-aux-dispatch.sh runs in this group (never stubbed) -- it never calls
# memory/lit/command-route-agent.sh by its own design, so it is safe to exercise for real; this is
# what lets Case A below grep the WRITTEN dispatch file for the absence of a memory/lit block.
# A tiny fake agent directory gives the model-resolution assertion (Case F) something real to find
# (EXT_ROOT is the SUT's own two-levels-up from its script path, i.e. $WORKDIR here).
mkdir -p "$WORKDIR/fakeext/agents"
cat > "$WORKDIR/fakeext/agents/reviser-agent.md" <<'EOF'
---
model: opus
---
EOF

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1001, "project_name": "g10_aux", "task_type": "general", "status": "implementing", "description": "aux dispatch candidate", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/1001_g10_aux"
mkdir -p "$WORKDIR/specs/1001_g10_aux/plans"
cat > "$WORKDIR/specs/1001_g10_aux/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a.json"

# ── Case A: aux_pending = blocker-research produces exactly one aux_dispatch[] row with
# agent=fork, orchestrator_mode=false, and a dispatch file with no memory/lit block ──────────────
jq -n --arg t "1001" '{aux_pending: {($t): {kind: "blocker-research", blocker_desc: "widget X is missing"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a.json"
run_sut --session g10_a -- 1001
if [ "$(jqf '.aux_dispatch | length')" = "1" ] && \
   [ "$(jqf '.aux_dispatch[0].kind')" = "blocker-research" ] && \
   [ "$(jqf '.aux_dispatch[0].agent')" = "fork" ] && \
   [ "$(jqf '.aux_dispatch[0].orchestrator_mode')" = "false" ]; then
  common_test_pass "aux: blocker-research aux_pending produces exactly one row (agent=fork, orchestrator_mode=false)"
else
  common_test_fail "aux: blocker-research row missing or malformed (stdout: $LAST_STDOUT)"
fi
aux_file_a=$(jqf '.aux_dispatch[0].dispatch_file')
if [ -n "$aux_file_a" ] && [ -f "$aux_file_a" ] && ! grep -qi "memory\|literature" "$aux_file_a"; then
  common_test_pass "aux: blocker-research dispatch file exists and carries no memory/literature block"
else
  common_test_fail "aux: blocker-research dispatch file missing or unexpectedly carries a memory/lit block ($aux_file_a)"
fi
if [ "$(jq -r --arg t "1001" '.aux_pending[$t].kind // "CLEARED"' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a.json")" = "blocker-research" ] && \
   [ "$(jq -r --arg t "1001" '.blocker_escalation_count[$t] // 0' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a.json")" = "1" ]; then
  common_test_pass "aux: blocker-research emission leaves aux_pending present (confirm-then-clear) and increments blocker_escalation_count to 1"
else
  common_test_fail "aux: aux_pending unexpectedly cleared at emission, or counter not incremented ($(cat "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a.json"))"
fi

# ── Case A2 (confirm-then-clear): a blocker-research emission does NOT clear aux_pending[t] when
# no parseable .blocker-research.json carrier exists -- the obligation survives so it can be
# re-emitted rather than silently evaporating if the fork never writes its carrier ───────────────
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a2.json"
rm -f "$WORKDIR/specs/1001_g10_aux/.blocker-research.json"
jq -n --arg t "1001" '{aux_pending: {($t): {kind: "blocker-research", blocker_desc: "widget X is missing"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a2.json"
run_sut --session g10_a2 -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001 and .kind == "blocker-research")) | length')" = "1" ] && \
   [ "$(jq -r --arg t "1001" '.aux_pending[$t].kind // "CLEARED"' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a2.json")" = "blocker-research" ]; then
  common_test_pass "aux: a blocker-research emission with no confirming carrier leaves aux_pending[t] present"
else
  common_test_fail "aux: blocker-research emission unexpectedly cleared aux_pending[t] with no confirming carrier (stdout: $LAST_STDOUT; state: $(cat "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a2.json"))"
fi

# ── Case A3 (confirm-then-clear): a second cycle on the SAME still-unconfirmed state re-emits a
# fresh blocker-research row, because the pending obligation survived the first cycle ────────────
run_sut --session g10_a2 -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001 and .kind == "blocker-research")) | length')" = "1" ]; then
  common_test_pass "aux: a second cycle on the same unconfirmed state re-emits a fresh blocker-research row"
else
  common_test_fail "aux: second cycle did not re-emit the blocker-research row (stdout: $LAST_STDOUT)"
fi

# ── Case A4 (confirm-then-clear): once a parseable .blocker-research.json carrier appears, the
# cycle both emits the plan-revision row AND clears aux_pending[t] -- the confirm half ───────────
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a4.json"
jq -n --arg t "1001" '{aux_pending: {($t): {kind: "blocker-research", blocker_desc: "widget X is missing"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a4.json"
jq -n '{summary: "root cause found", blocker_desc: "widget X is missing", root_cause: "typo", solution_path: "fix the typo"}' \
  > "$WORKDIR/specs/1001_g10_aux/.blocker-research.json"
run_sut --session g10_a4 -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001 and .kind == "plan-revision")) | length')" = "1" ] && \
   [ "$(jq -r --arg t "1001" '.aux_pending[$t] // "CLEARED"' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a4.json")" = "CLEARED" ]; then
  common_test_pass "aux: a confirmed carrier both emits plan-revision AND clears aux_pending[t]"
else
  common_test_fail "aux: confirmed carrier emitted plan-revision but did not clear aux_pending[t] (state: $(cat "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a4.json"))"
fi
rm -f "$WORKDIR/specs/1001_g10_aux/.blocker-research.json"

# ── Case B: MAX_BLOCKER_ESCALATIONS=2 cap -- a third blocker-research signal emits no row ───────
jq -n --arg t "1001" '{blocker_escalation_count: {($t): 2}, aux_pending: {($t): {kind: "blocker-research", blocker_desc: "third strike"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a.json"
run_sut --session g10_a -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001)) | length')" = "0" ]; then
  common_test_pass "aux: MAX_BLOCKER_ESCALATIONS cap suppresses a third blocker-research row"
else
  common_test_fail "aux: blocker-research cap did not suppress the row (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r --arg t "1001" '.aux_pending[$t] // "CLEARED"' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_a.json")" = "CLEARED" ]; then
  common_test_pass "aux: a capped-out aux_pending entry is still cleared (never re-evaluated next cycle)"
else
  common_test_fail "aux: capped-out aux_pending entry was not cleared"
fi

# ── Case B2 (audibility at the cap): the give-up is visible in blocked[] and in the task's own
# durable issue log, not only on the pre-existing stderr line ───────────────────────────────────
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_b2.json"
jq -n --arg t "1001" '{blocker_escalation_count: {($t): 2}, aux_pending: {($t): {kind: "blocker-research", blocker_desc: "third strike"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_b2.json"
rm -f "$WORKDIR/specs/1001_g10_aux/issues.jsonl"
run_sut --session g10_b2 -- 1001
if [ "$(jqf '.blocked | map(select(.task == 1001)) | length')" = "1" ]; then
  common_test_pass "aux: MAX_BLOCKER_ESCALATIONS cap surfaces a blocked[] row (audibility)"
else
  common_test_fail "aux: MAX_BLOCKER_ESCALATIONS cap produced no blocked[] row (stdout: $LAST_STDOUT)"
fi
g10_b2_reason=$(jqf '.blocked | map(select(.task == 1001)) | .[0].reason // ""')
if [[ "$g10_b2_reason" == *"MAX_BLOCKER_ESCALATIONS"* ]] && [[ "$g10_b2_reason" == *".blocker-research.json"* ]]; then
  common_test_pass "aux: the cap's blocked[] reason names MAX_BLOCKER_ESCALATIONS and the absent carrier path"
else
  common_test_fail "aux: the cap's blocked[] reason is missing the cap name or the carrier path (got: '$g10_b2_reason')"
fi
if [ -f "$WORKDIR/specs/1001_g10_aux/issues.jsonl" ] && [ "$(wc -l < "$WORKDIR/specs/1001_g10_aux/issues.jsonl")" -ge 1 ]; then
  common_test_pass "aux: the cap give-up is also recorded in the task's durable issue log"
else
  common_test_fail "aux: no issues.jsonl entry was recorded for the capped-out blocker-research obligation"
fi

# --dry-run parity: the cap fixture's aux_pending/blocker_escalation_count live in the
# per-invocation mt_state_file, which --dry-run never reads back (Case H's own documented design
# above) -- so under --dry-run this fixture cannot reach the cap branch at all, and in particular
# the issue-record.sh call must not fire.
rm -f "$WORKDIR/specs/1001_g10_aux/issues.jsonl"
run_sut --session g10_b3 --dry-run -- 1001
if [ ! -f "$WORKDIR/specs/1001_g10_aux/issues.jsonl" ]; then
  common_test_pass "aux: --dry-run on the same cap-shaped fixture records no issue-log entry"
else
  common_test_fail "aux: --dry-run unexpectedly wrote an issue-log entry for the cap fixture"
fi

# ── Case C: MAX_DRIFT_INSPECTIONS=1 cap -- base mode ─────────────────────────────────────────────
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_c.json"
jq -n --arg t "1001" '{aux_pending: {($t): {kind: "drift-inspection"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_c.json"
run_sut --session g10_c -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001 and .kind == "drift-inspection")) | length')" = "1" ] && \
   [ "$(jqf '.aux_dispatch[0].agent')" = "fork" ]; then
  common_test_pass "aux: drift-inspection aux_pending (base mode) produces one row, agent=fork"
else
  common_test_fail "aux: drift-inspection row missing or malformed (stdout: $LAST_STDOUT)"
fi
jq -n --arg t "1001" '{drift_inspection_count: {($t): 1}, aux_pending: {($t): {kind: "drift-inspection"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_c.json"
run_sut --session g10_c -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001)) | length')" = "0" ]; then
  common_test_pass "aux: MAX_DRIFT_INSPECTIONS cap suppresses a second drift-inspection row"
else
  common_test_fail "aux: drift-inspection cap did not suppress the row (stdout: $LAST_STDOUT)"
fi

# ── Case D: mutual exclusion -- drift-inspection aux_pending under --hard is suppressed, never
# co-occurring with divergence-audit's own hard-mode-only gate ──────────────────────────────────
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_d.json"
jq -n --arg t "1001" '{aux_pending: {($t): {kind: "drift-inspection"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_d.json"
run_sut --session g10_d --hard -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001)) | length')" = "0" ]; then
  common_test_pass "aux: mutual exclusion -- a drift-inspection aux_pending under --hard emits no row"
else
  common_test_fail "aux: drift-inspection under --hard unexpectedly emitted a row (stdout: $LAST_STDOUT)"
fi

rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_e.json"
jq -n --arg t "1001" '{aux_pending: {($t): {kind: "divergence-audit", target: "the flaky step", verbatim_goal: "make it pass"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_e.json"
run_sut --session g10_e -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001)) | length')" = "0" ]; then
  common_test_pass "aux: mutual exclusion -- a divergence-audit aux_pending in base mode emits no row"
else
  common_test_fail "aux: divergence-audit in base mode unexpectedly emitted a row (stdout: $LAST_STDOUT)"
fi

# ── Case E: divergence-audit under --hard dispatches with the task's own already-resolved
# research agent, never task-type re-resolved through command-route-agent.sh ────────────────────
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_f.json"
jq -n --arg t "1001" \
  '{research_agents: {($t): "stub-research-agent"}, aux_pending: {($t): {kind: "divergence-audit", target: "the flaky step", verbatim_goal: "make it pass"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_f.json"
run_sut --session g10_f --hard -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001 and .kind == "divergence-audit")) | length')" = "1" ] && \
   [ "$(jqf '.aux_dispatch[0].agent')" = "stub-research-agent" ]; then
  common_test_pass "aux: divergence-audit under --hard dispatches with the task's stored research_agents[t], never re-resolved"
else
  common_test_fail "aux: divergence-audit row missing or used the wrong agent (stdout: $LAST_STDOUT)"
fi

# ── Case F: chaining -- a completed blocker-research fork's .blocker-research.json produces a
# plan-revision row (agent=reviser-agent, model read from that agent's own frontmatter), and the
# marker file is consumed (removed) once the row is built ───────────────────────────────────────
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_g.json"
jq -n '{summary: "root cause found", blocker_desc: "widget X is missing", root_cause: "typo", solution_path: "fix the typo"}' \
  > "$WORKDIR/specs/1001_g10_aux/.blocker-research.json"
run_sut --session g10_g -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001 and .kind == "plan-revision")) | length')" = "1" ] && \
   [ "$(jqf '.aux_dispatch[0].agent')" = "reviser-agent" ] && \
   [ "$(jqf '.aux_dispatch[0].model')" = "opus" ]; then
  common_test_pass "aux: a completed .blocker-research.json chains to a plan-revision row (agent=reviser-agent, model=opus from frontmatter)"
else
  common_test_fail "aux: blocker-research chain did not produce the expected plan-revision row (stdout: $LAST_STDOUT)"
fi
if [ ! -f "$WORKDIR/specs/1001_g10_aux/.blocker-research.json" ]; then
  common_test_pass "aux: .blocker-research.json is consumed (removed) once chained into a plan-revision row"
else
  common_test_fail "aux: .blocker-research.json was not removed after chaining"
fi

# ── Case G: chaining -- drift_pct <= 0.30 logs "Drift check passed" and emits NO row; the marker
# file is still consumed either way ──────────────────────────────────────────────────────────────
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_h.json"
jq -n '{drift_pct: 0.10, summary: "low drift"}' > "$WORKDIR/specs/1001_g10_aux/.drift-inspection.json"
run_sut --session g10_h -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001)) | length')" = "0" ] && [[ "$LAST_STDERR" == *"Drift check passed"* ]]; then
  common_test_pass "aux: drift_pct <= 0.30 emits no row and logs 'Drift check passed'"
else
  common_test_fail "aux: low-drift chain unexpectedly emitted a row or omitted the log line (stderr: $LAST_STDERR)"
fi
if [ ! -f "$WORKDIR/specs/1001_g10_aux/.drift-inspection.json" ]; then
  common_test_pass "aux: .drift-inspection.json is consumed (removed) even when drift_pct is below threshold"
else
  common_test_fail "aux: .drift-inspection.json was not removed after a below-threshold chain check"
fi

# ── Case H: --dry-run parity -- same kind/agent rendered, dispatch_file/model null, NO mutation.
# Uses the CHAIN file (.blocker-research.json), never a pre-seeded mt_state_file -- mt_state_file
# is never read back under --dry-run by this script's own two-function design (dry-run runs only
# the read-only decision pass; the ONLY per-invocation state --dry-run ever consults is on-disk
# task-directory files, exactly like H1's own --dry-run parity case above), so aux_pending seeded
# directly into a fixture mt_state_file would never be visible to a --dry-run invocation -- this
# is expected, not a gap this phase's own scope covers. ──────────────────────────────────────────
jq -n '{summary: "dry-run findings", blocker_desc: "dry-run case", root_cause: "x", solution_path: "y"}' \
  > "$WORKDIR/specs/1001_g10_aux/.blocker-research.json"
run_sut --session g10_i --dry-run -- 1001
if [ "$(jqf '.aux_dispatch | length')" = "1" ] && \
   [ "$(jqf '.aux_dispatch[0].kind')" = "plan-revision" ] && \
   [ "$(jqf '.aux_dispatch[0].agent')" = "reviser-agent" ] && \
   [ "$(jqf '.aux_dispatch[0].dispatch_file')" = "null" ] && \
   [ "$(jqf '.aux_dispatch[0].model')" = "null" ]; then
  common_test_pass "aux: --dry-run renders the SAME aux row (dispatch_file/model null)"
else
  common_test_fail "aux: --dry-run aux rendering incorrect (stdout: $LAST_STDOUT)"
fi
if [ -f "$WORKDIR/specs/1001_g10_aux/.blocker-research.json" ]; then
  common_test_pass "aux: --dry-run mutates nothing (chain marker file left in place)"
else
  common_test_fail "aux: --dry-run unexpectedly consumed the chain marker file"
fi
rm -f "$WORKDIR/specs/1001_g10_aux/.blocker-research.json"

# ── Case I: REGRESSION -- an aux row is still built even when the ONLY task in the batch is
# terminal/all-terminal THIS SAME cycle. A `blocked` verdict from orchestrate-cycle-postflight.sh
# both (a) records a blocker-research aux_pending signal and (b) charges the task to failed_tasks
# in the SAME cycle -- so the all-terminal short-circuit must never suppress the very aux row that
# task needs to get unstuck. This is a placement regression test: aux emission must happen BEFORE
# the all-terminal check's own emit_and_exit, not after. ─────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1002, "project_name": "g10_terminal_aux", "task_type": "general", "status": "implementing", "description": "aux row survives all-terminal", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/1002_g10_terminal_aux"
mkdir -p "$WORKDIR/specs/1002_g10_terminal_aux"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_j.json"
jq -n --arg t "1002" '{failed_tasks: [1002], aux_pending: {($t): {kind: "blocker-research", blocker_desc: "widget X is missing"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_j.json"
run_sut --session g10_j -- 1002
if [ "$(jqf '.stop.reason')" = "all_terminal" ]; then
  common_test_pass "aux: fixture confirms the all-terminal short-circuit actually fires this cycle (failed_tasks pre-seeded)"
else
  common_test_fail "aux: fixture did not reach the all-terminal short-circuit as expected (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.aux_dispatch | map(select(.task == 1002 and .kind == "blocker-research")) | length')" = "1" ] && \
   [ "$(jqf '.aux_dispatch[0].agent')" = "fork" ]; then
  common_test_pass "aux: REGRESSION -- an aux_dispatch[] row is still built even though this cycle stops for all_terminal"
else
  common_test_fail "aux: REGRESSION -- aux row was suppressed by the all-terminal short-circuit (stdout: $LAST_STDOUT)"
fi

# ── Case J: probe kind -- aux_pending=probe produces one row (agent=fork), confirm-then-clear,
# the composed dispatch file carries the question text. Re-seeds candidate #1001 into
# STATE_FILE first: Case I's own write_state above replaced the whole active_projects array with
# ONLY candidate #1002, so #1001 no longer exists in state.json by this point ──────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1001, "project_name": "g10_aux", "task_type": "general", "status": "implementing", "description": "aux dispatch candidate", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_k.json"
jq -n --arg t "1001" '{aux_pending: {($t): {kind: "probe", question: "Does the vendor API support streaming?"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_k.json"
run_sut --session g10_k -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001 and .kind == "probe")) | length')" = "1" ] && \
   [ "$(jqf '.aux_dispatch[0].agent')" = "fork" ]; then
  common_test_pass "aux: probe aux_pending produces one row, agent=fork"
else
  common_test_fail "aux: probe row missing or malformed (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r --arg t "1001" '.aux_pending[$t].kind // "CLEARED"' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_k.json")" = "probe" ]; then
  common_test_pass "aux: probe emission leaves aux_pending present (confirm-then-clear, same as blocker-research)"
else
  common_test_fail "aux: probe emission unexpectedly cleared aux_pending[t]"
fi
aux_probe_dispatch_file=$(jqf '.aux_dispatch[0].dispatch_file')
if [ -n "$aux_probe_dispatch_file" ] && grep -q "Does the vendor API support streaming?" "$aux_probe_dispatch_file"; then
  common_test_pass "aux: probe dispatch file carries the probe question text"
else
  common_test_fail "aux: probe dispatch file missing or does not carry the question (file: $aux_probe_dispatch_file)"
fi

# ── Case K: probe carrier -- a confirmed .probe-result.json clears aux_pending[t] and produces
# NO new aux_dispatch[] row (unlike blocker-research's chain into plan-revision -- a probe answer
# threads into the ordinary plan dispatch instead, exercised separately in Group 47) ─────────────
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_l.json"
jq -n --arg t "1001" '{aux_pending: {($t): {kind: "probe", question: "Does the vendor API support streaming?"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_l.json"
jq -n '{verdict: "answered", answer: "Yes, via a long-lived SSE connection.", evidence: ["API docs section 4.2"]}' \
  > "$WORKDIR/specs/1001_g10_aux/.probe-result.json"
run_sut --session g10_l -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001)) | length')" = "0" ]; then
  common_test_pass "aux: a confirmed probe carrier produces NO new aux_dispatch[] row (not a chain, unlike blocker-research)"
else
  common_test_fail "aux: confirmed probe carrier unexpectedly emitted an aux_dispatch row (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r --arg t "1001" '.aux_pending[$t] // "CLEARED"' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_l.json")" = "CLEARED" ]; then
  common_test_pass "aux: a confirmed probe carrier clears aux_pending[t]"
else
  common_test_fail "aux: confirmed probe carrier did not clear aux_pending[t]"
fi
if [ ! -f "$WORKDIR/specs/1001_g10_aux/.probe-result.json" ]; then
  common_test_pass "aux: .probe-result.json is consumed (removed) once its answer is captured"
else
  common_test_fail "aux: .probe-result.json was not removed after consumption"
fi
rm -f "$WORKDIR/specs/1001_g10_aux/.probe-result.json"

# ── Case L: scribe-pass kind -- aux_pending=scribe-pass produces one row (agent=scribe-agent),
# cleared at the moment it is read (no confirm-then-clear, unlike blocker-research/probe above
# -- per the implementation plan's own Decisions: "queued at most once per carrier write, never
# re-queued on failure"), and consumes (removes) the durable .scribe-pending.json carrier this
# same aux_pending entry was written alongside. Also asserts no escalation/inspection counter
# moves -- scribe-pass has no cap machinery of its own. ────────────────────────────────────────
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_m.json"
jq -n --arg t "1001" \
  '{aux_pending: {($t): {kind: "scribe-pass", due_layers: [{ext_name: "core", layer_id: "readme-extension-md"}, {ext_name: "core", layer_id: "docs-tree"}]}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_m.json"
jq -n '{task: 1001, due_layers: [{ext_name: "core", layer_id: "readme-extension-md"}, {ext_name: "core", layer_id: "docs-tree"}], written_at: "2026-12-27T00:00:00Z"}' \
  > "$WORKDIR/specs/1001_g10_aux/.scribe-pending.json"
run_sut --session g10_m -- 1001
if [ "$(jqf '.aux_dispatch | map(select(.task == 1001 and .kind == "scribe-pass")) | length')" = "1" ] && \
   [ "$(jqf '.aux_dispatch[0].agent')" = "scribe-agent" ]; then
  common_test_pass "aux: scribe-pass aux_pending produces one row, agent=scribe-agent"
else
  common_test_fail "aux: scribe-pass row missing or malformed (stdout: $LAST_STDOUT)"
fi
aux_scribe_dispatch_file=$(jqf '.aux_dispatch[0].dispatch_file')
if [ -n "$aux_scribe_dispatch_file" ] && grep -qF "core:readme-extension-md,core:docs-tree" "$aux_scribe_dispatch_file"; then
  common_test_pass "aux: scribe-pass dispatch file carries the due-layers list, comma-joined ext_name:layer_id pairs"
else
  common_test_fail "aux: scribe-pass dispatch file missing or does not carry the due-layers list (file: $aux_scribe_dispatch_file)"
fi
if [ "$(jq -r --arg t "1001" '.aux_pending[$t] // "CLEARED"' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_m.json")" = "CLEARED" ]; then
  common_test_pass "aux: scribe-pass emission clears aux_pending[t] immediately (no confirm-then-clear)"
else
  common_test_fail "aux: scribe-pass emission did not clear aux_pending[t] (state: $(cat "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_m.json"))"
fi
if [ ! -f "$WORKDIR/specs/1001_g10_aux/.scribe-pending.json" ]; then
  common_test_pass "aux: .scribe-pending.json carrier is consumed (removed) once the row is emitted"
else
  common_test_fail "aux: .scribe-pending.json carrier was not removed after emission"
fi
if [ "$(jq -r --arg t "1001" '.blocker_escalation_count[$t] // 0' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_m.json")" = "0" ] && \
   [ "$(jq -r --arg t "1001" '.drift_inspection_count[$t] // 0' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_m.json")" = "0" ]; then
  common_test_pass "aux: emitting a scribe-pass row moves neither blocker_escalation_count nor drift_inspection_count"
else
  common_test_fail "aux: a counter moved on scribe-pass emission (state: $(cat "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g10_m.json"))"
fi
rm -f "$WORKDIR/specs/1001_g10_aux/.scribe-pending.json"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 11: Inter-cycle redeploy checkpoint -- the three-branch (a)/(b)/(c) contract, driven with
# a stubbed deploy-headless.sh and a call-counting stubbed verify-deploy.sh (first invocation is
# the PRE snapshot, second is the POST snapshot -- matching the checkpoint's own call order:
# pre_findings, then deploy-headless.sh, then post_findings). SCRIPT_DIR interposition confirmed
# reachable: the checkpoint invokes `bash "$SCRIPT_DIR/deploy-headless.sh"` and
# `deploy_findings_snapshot "$SCRIPT_DIR/verify-deploy.sh"`, and $SCRIPT_DIR resolves to this
# fixture's own $WORKDIR/.claude/scripts (the SUT's own BASH_SOURCE-derived directory) -- so a
# same-named stub dropped there is picked up with no further interposition machinery needed.
#
# Cases (l)-(r) extend this group with the durable cross-invocation redeploy ledger (Phase 1-2 of
# this task): a hash skip for the ordinary unchanged-content case, an attributed-recency skip for
# the self-modifying-task class (a task whose own file_scope IS the orchestrator source store, so
# a content hash can never skip it by construction -- case (r) is the NAMED acceptance criterion
# for this class), the deploy_pending override, and negative-record (never-skip-eligible) ledger
# writes. These cases need a REAL (non-CANNOTVERIFY) source-store root distinct from the
# `.claude/scripts` deploy-mirror tree already set up above: `deploy_ledger_hash_state` hashes
# ONLY `agent-system/extensions/core` under PROJECT_ROOT (here, $WORKDIR), which cases (a)-(k)
# never populate -- confirming, by construction, that cases (a)-(k) exercise the CANNOTVERIFY ->
# run fallback path rather than accidentally exercising a skip.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 11: inter-cycle redeploy checkpoint (three-branch contract + durable ledger skip rules)"

# shellcheck source=/dev/null
source "$CORE_DIR/lib/deploy-ledger-lib.sh"

G11_CALL_MARKER="$WORKDIR/.claude/scripts/.g11_verify_call_count"

# write_g11_verify_stub <pre_findings_line_or_empty> <post_findings_line_or_empty> <exit_code>
#   [confirm_findings_line_or_empty]
# Call-counting, matching the checkpoint's own three-call order once the confirmation/attribution
# filters are reached (pre_findings, then deploy-headless.sh, then post_findings, then --
# ONLY when a candidate new finding is found -- a third confirmation snapshot):
#   1st invocation: prints only the PRE line (if any).
#   2nd invocation: prints PRE + POST lines (if any) -- this is the post-redeploy snapshot.
#   3rd+ invocation: prints PRE + CONFIRM lines (if any) -- this is the confirmation re-run.
# The optional 4th argument defaults to the POST value when omitted, preserving the exact
# pre-Phase-3 two-call behavior for every existing case that never reaches a 3rd call: passing
# an explicit "" for confirm (distinct from omitting it) simulates a finding that does NOT
# reproduce on the confirmation re-run -- i.e. flaky.
write_g11_verify_stub() {
  local pre="$1" post="$2" rc="$3" confirm="${4-__G11_CONFIRM_UNSET__}"
  if [ "$confirm" = "__G11_CONFIRM_UNSET__" ]; then confirm="$post"; fi
  cat > "$WORKDIR/.claude/scripts/verify-deploy.sh" <<EOF
#!/usr/bin/env bash
marker="$G11_CALL_MARKER"
count=0
[ -f "\$marker" ] && count=\$(cat "\$marker")
count=\$((count + 1))
echo "\$count" > "\$marker"
if [ -n "$pre" ]; then echo "$pre"; fi
if [ "\$count" -eq 2 ] && [ -n "$post" ]; then echo "$post"; fi
if [ "\$count" -ge 3 ] && [ -n "$confirm" ]; then echo "$confirm"; fi
exit $rc
EOF
  chmod +x "$WORKDIR/.claude/scripts/verify-deploy.sh"
}

# write_g11_deploy_headless_stub <exit_code> -- call-counting (G11_DEPLOY_CALL_MARKER), so
# cases (l)-(r) can assert the redeploy pipeline was (or, for a skip, was NOT) actually invoked --
# distinct from G11_CALL_MARKER above, which counts verify-deploy.sh calls. Backward-compatible
# with cases (a)-(k): none of them read this new marker, only the (unchanged) exit-code behavior.
G11_DEPLOY_CALL_MARKER="$WORKDIR/.claude/scripts/.g11_deploy_call_count"
write_g11_deploy_headless_stub() {
  local rc="$1"
  cat > "$WORKDIR/.claude/scripts/deploy-headless.sh" <<EOF
#!/usr/bin/env bash
marker="$G11_DEPLOY_CALL_MARKER"
count=0
[ -f "\$marker" ] && count=\$(cat "\$marker")
count=\$((count + 1))
echo "\$count" > "\$marker"
echo "[deploy-headless] (stub) simulated run, exit $rc" >&2
exit $rc
EOF
  chmod +x "$WORKDIR/.claude/scripts/deploy-headless.sh"
}

# write_g11_self_rewriting_deploy_stub <exit_code> [banner_kb] -- SELF-OVERWRITE HAZARD regression
# fixture. Identical call-counting/exit-code contract to write_g11_deploy_headless_stub above, but
# ALSO rewrites the staged SUT ($SUT) IN PLACE -- truncate + rewrite the SAME inode via a plain
# output redirection, matching the real deploy engine's io.open(path, "w") write, never a
# rename/mv -- while the SUT process invoking this stub is still mid-execution. This reproduces
# the observed incident (deploy-headless.sh regenerates the very script that invoked it)
# deterministically, independent of the orchestrator's real timing. The prepended comment banner
# is large enough that every byte offset in the file after the rewrite point moves, so a
# stale-offset resume (the actual bash behavior under test) is forced to read content that no
# longer lines up with a statement boundary, instead of getting lucky and re-aligning. Bump
# banner_kb (default $G11_SELF_REWRITE_BANNER_KB_DEFAULT KiB, set below) if a pre-fix run is ever
# observed to pass despite the unfixed script.
G11_SELF_REWRITE_BANNER_KB_DEFAULT=70
write_g11_self_rewriting_deploy_stub() {
  local rc="$1"
  local banner_kb="${2:-$G11_SELF_REWRITE_BANNER_KB_DEFAULT}"
  local banner_bytes=$((banner_kb * 1024))
  cat > "$WORKDIR/.claude/scripts/deploy-headless.sh" <<EOF
#!/usr/bin/env bash
marker="$G11_DEPLOY_CALL_MARKER"
count=0
[ -f "\$marker" ] && count=\$(cat "\$marker")
count=\$((count + 1))
echo "\$count" > "\$marker"
echo "[deploy-headless] (stub) simulated run, exit $rc" >&2
banner=\$(head -c $banner_bytes /dev/zero | tr '\\0' '#')
{
  printf '# %s\n' "\$banner"
  cat "$SUT_SRC"
} > "$SUT"
exit $rc
EOF
  chmod +x "$WORKDIR/.claude/scripts/deploy-headless.sh"
}

# g11_setup_dispatch_candidate <session_id> <candidate_status> -- like g11_seed_state_and_mt, but
# adds a SECOND, genuinely eligible candidate (project 9111) alongside the terminal fixture task
# 9101, so a case can assert the checkpoint still produces a real, non-empty .dispatch row for a
# live candidate after a mid-run self-rewrite -- not just checkpoint bookkeeping on a terminal-only
# batch, which is all cases (a)-(s) above exercise. Fresh invocation: clears the ledger, same as
# g11_seed_state_and_mt.
g11_setup_dispatch_candidate() {
  local session="$1" status="$2"
  write_state <<EOF
{
  "active_projects": [
    {"project_number": 9101, "project_name": "g11_terminal", "task_type": "general", "status": "abandoned", "description": "terminal fixture task, unrelated to the checkpoint under test", "dependencies": [], "file_scope": []},
    {"project_number": 9111, "project_name": "g11_rewrite_candidate", "task_type": "general", "status": "$status", "description": "eligible candidate proving the checkpoint still produces a real dispatch row after a mid-run self-rewrite", "dependencies": [], "file_scope": []}
  ]
}
EOF
  reset_lock_dirs
  rm -f "$G11_CALL_MARKER" "$G11_DEPLOY_CALL_MARKER"
  rm -f "$WORKDIR/specs/.orchestrator-deploy-ledger.json"
  local mt_file="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-${session}.json"
  rm -f "$mt_file"
  jq -n --argjson tn "[9101,9111]" --argjson cmf '[".claude/scripts/orchestrate-cycle-plan.sh"]' '{
    task_numbers: $tn,
    cycle_modified_files: $cmf
  }' > "$mt_file"
  # Restore $SUT to a pristine copy of $SUT_SRC before every case, so a self-rewriting stub
  # (write_g11_self_rewriting_deploy_stub) always starts from a known, uncorrupted baseline
  # instead of compounding on whatever a PRIOR self-rewriting case already left on disk -- a
  # leftover banner prefix from an earlier case shifts every subsequent case's byte offsets in a
  # way that is not the hazard under test and would make results depend on suite ordering.
  cp "$SUT_SRC" "$SUT"
}

# g11_reset_mt <session_id> <cycle_modified_files_json> -- the state.json + mt_state half of
# g11_seed_state_and_mt below, factored out so cases (q) and (r) can simulate a FRESH
# `/orchestrate` invocation (new session, fresh mt_state) while the durable, specs-root-scoped
# deploy ledger survives across the call, exactly as it does across real invocations. Does NOT
# touch the ledger file.
g11_reset_mt() {
  local session="$1" cmf_json="$2"
  write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9101, "project_name": "g11_terminal", "task_type": "general", "status": "abandoned", "description": "terminal fixture task, unrelated to the checkpoint under test", "dependencies": [], "file_scope": []}
  ]
}
EOF
  reset_lock_dirs
  rm -f "$G11_CALL_MARKER" "$G11_DEPLOY_CALL_MARKER"
  local mt_file="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-${session}.json"
  rm -f "$mt_file"
  jq -n --argjson tn "[9101]" --argjson cmf "$cmf_json" '{
    task_numbers: $tn,
    cycle_modified_files: $cmf
  }' > "$mt_file"
}

g11_seed_state_and_mt() {
  # A single terminal (abandoned) task -- mirrors Group 1's fixture shape -- so the SUT reaches
  # the checkpoint (which runs before any candidate-eligibility work) and then cleanly stops with
  # no dispatch, needing no orchestrate-build-dispatch.sh/update-task-status.sh stubbing.
  # Also clears the durable deploy ledger, unlike g11_reset_mt above -- this is the "brand new
  # invocation, no prior deploy history at all" entry point every one of cases (a)-(p) uses; only
  # (q)'s second run and (r)'s b/c invocations deliberately reuse g11_reset_mt instead, to prove
  # the ledger's cross-invocation durability.
  g11_reset_mt "$1" '[".claude/scripts/orchestrate-cycle-plan.sh"]'
  rm -f "$WORKDIR/specs/.orchestrator-deploy-ledger.json"
}

# g11_set_cycle_modified_files <session_id> <json_array> -- overrides the cycle_modified_files
# g11_seed_state_and_mt/g11_reset_mt seeded, for a case that needs the SOURCE-STORE path itself
# (under agent-system/extensions/core, matching what a real self-modifying task's own
# modified_files would look like) rather than the `.claude` deploy-mirror path cases (a)-(k) use.
g11_set_cycle_modified_files() {
  local session="$1" cmf_json="$2"
  local mt_file="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-${session}.json"
  jq --argjson cmf "$cmf_json" '.cycle_modified_files = $cmf' "$mt_file" > "${mt_file}.tmp" && mv "${mt_file}.tmp" "$mt_file"
}

# G11_SOURCE_ROOT / g11_seed_source_store / g11_mutate_source_file -- the ledger's OWN
# hash-scope root ($WORKDIR/agent-system/extensions/core, per deploy_ledger_hash_state's
# Decision 2 scope), distinct from the pre-existing `.claude/scripts` deploy-mirror tree set up
# earlier in this file. Cases (a)-(k) above deliberately never populate this root -- that is what
# proves they exercise the CANNOTVERIFY -> run fallback, not an accidental skip.
G11_SOURCE_ROOT="$WORKDIR/agent-system/extensions/core"
g11_seed_source_store() {
  # (Re)creates a full fixture source-store root containing a deterministic baseline file for
  # EVERY orchestrator-critical path (fixture content, never copied from the real repository
  # tree), so deploy_ledger_hash_state resolves a real, non-CANNOTVERIFY hash.
  rm -rf "$G11_SOURCE_ROOT"
  mkdir -p "$G11_SOURCE_ROOT"
  local rel
  while IFS= read -r rel; do
    [ -z "$rel" ] && continue
    mkdir -p "$(dirname "$G11_SOURCE_ROOT/$rel")"
    printf 'fixture baseline content for %s\n' "$rel" > "$G11_SOURCE_ROOT/$rel"
  done < <(jq -r '.critical_paths[].path' "$WORKDIR/.claude/context/reference/orchestrator-critical-paths.json")
}
g11_mutate_source_file() {
  # Usage: g11_mutate_source_file <critical-path-relative-path> -- appends a uniquely-timestamped
  # line so the file's sha256 (and therefore the ledger's aggregate) deterministically changes.
  local rel="$1"
  printf 'mutated %s\n' "$(date +%s%N)" >> "$G11_SOURCE_ROOT/$rel"
}

# g11_seed_ledger <task_numbers_json> <verify_outcome> <age_seconds> -- seeds
# specs/.orchestrator-deploy-ledger.json from the LIBRARY's own deploy_ledger_hash_state +
# deploy_ledger_write (this test file sources the real lib above), so no test ever hand-rolls a
# hash; only verified_at is then back-dated by <age_seconds> to control the recency/max-age
# window checks deterministically.
g11_seed_ledger() {
  local tasks="$1" outcome="$2" age="$3"
  local ledger_file="$WORKDIR/specs/.orchestrator-deploy-ledger.json"
  local hs
  hs="$(deploy_ledger_hash_state "$WORKDIR" "$WORKDIR/.claude/context/reference/orchestrator-critical-paths.json")"
  deploy_ledger_write "$ledger_file" "$hs" "$outcome" "$tasks" "sess_ledger_seed" 1
  local now target
  now=$(date +%s)
  target=$((now - age))
  jq --argjson vat "$target" '.verified_at = $vat' "$ledger_file" > "${ledger_file}.tmp" && mv "${ledger_file}.tmp" "$ledger_file"
}

# ── Case (a): deploy-headless.sh exit 1 -- unconditional defer, NO baseline consultation. The
# stubbed verify-deploy.sh below would report a NEW finding on its 2nd call if reached; case (a)
# must never reach that 2nd call at all, which the call-count assertion below also pins. ─────────
g11_seed_state_and_mt "g11_a"
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate2 NEW" 1
write_g11_deploy_headless_stub 1
run_sut --session g11_a -- 9101
mt_a="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_a.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | index(9101) != null' "$mt_a" 2>/dev/null)" = "true" ]; then
  common_test_pass "checkpoint (a): deploy-headless.sh exit 1 defers the batch (deferred_deploy_checkpoint contains the task)"
else
  common_test_fail "checkpoint (a): deferred_deploy_checkpoint does not contain 9101 (mt_state: $(cat "$mt_a" 2>/dev/null))"
fi
if [ "$(jq -r '.verify_deploy_baseline_notices | length' "$mt_a" 2>/dev/null)" = "0" ]; then
  common_test_pass "checkpoint (a): no baseline notice recorded (branch (a) never consults the baseline)"
else
  common_test_fail "checkpoint (a): unexpected verify_deploy_baseline_notices entry recorded"
fi
if [ -f "$G11_CALL_MARKER" ] && [ "$(cat "$G11_CALL_MARKER")" = "1" ]; then
  common_test_pass "checkpoint (a): verify-deploy.sh called exactly once (pre-snapshot only; post-snapshot never taken)"
else
  common_test_fail "checkpoint (a): expected exactly one verify-deploy.sh call, got $(cat "$G11_CALL_MARKER" 2>/dev/null || echo 'none')"
fi

# ── Case (b): deploy-headless.sh exit 3 (landed, gate red) WITH a genuinely new finding relative
# to the pre-redeploy baseline -- defer, same as (a)'s outcome, but reached via the baseline
# comparison this time (this is what the plan calls "the tolerance proven narrow"). ─────────────
g11_seed_state_and_mt "g11_b"
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate2 NEW" 1
write_g11_deploy_headless_stub 3
run_sut --session g11_b -- 9101
mt_b="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_b.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | index(9101) != null' "$mt_b" 2>/dev/null)" = "true" ]; then
  common_test_pass "checkpoint (b): a NEW finding on exit 3 still defers the batch"
else
  common_test_fail "checkpoint (b): deferred_deploy_checkpoint does not contain 9101 (mt_state: $(cat "$mt_b" 2>/dev/null))"
fi
if [ "$(jq -r '.verify_deploy_baseline_notices | length' "$mt_b" 2>/dev/null)" = "0" ]; then
  common_test_pass "checkpoint (b): no baseline notice recorded (a genuinely new failure is not a tolerated pre-existing one)"
else
  common_test_fail "checkpoint (b): unexpected verify_deploy_baseline_notices entry recorded"
fi

# ── Case (c): deploy-headless.sh exit 3 (landed, gate red) with EVERY post-redeploy finding
# already present pre-redeploy -- proceed, record a verify_deploy_baseline_notices entry, do NOT
# defer. This is the exact branch that was UNREACHABLE before this task (the whole point of the
# fix): a pre-existing, unrelated red gate must not defer the batch. ────────────────────────────
g11_seed_state_and_mt "g11_c"
write_g11_verify_stub "FINDING gate1 pre-existing" "" 1
write_g11_deploy_headless_stub 3
run_sut --session g11_c -- 9101
mt_c="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_c.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | index(9101) != null' "$mt_c" 2>/dev/null)" = "false" ] || \
   [ "$(jq -r '.deferred_deploy_checkpoint | length' "$mt_c" 2>/dev/null)" = "0" ]; then
  common_test_pass "checkpoint (c): a pre-existing-only finding set on exit 3 does NOT defer the batch"
else
  common_test_fail "checkpoint (c): batch was unexpectedly deferred (mt_state: $(cat "$mt_c" 2>/dev/null))"
fi
if [ "$(jq -r '.verify_deploy_baseline_notices | length' "$mt_c" 2>/dev/null)" -ge "1" ]; then
  common_test_pass "checkpoint (c): a verify_deploy_baseline_notices entry was recorded"
else
  common_test_fail "checkpoint (c): expected a verify_deploy_baseline_notices entry, found none (mt_state: $(cat "$mt_c" 2>/dev/null))"
fi
if [ "$(jq -r '.deployed_critical_paths | index(".claude/scripts/orchestrate-cycle-plan.sh") != null' "$mt_c" 2>/dev/null)" = "true" ]; then
  common_test_pass "checkpoint (c): deployed_critical_paths records the matched critical path"
else
  common_test_fail "checkpoint (c): deployed_critical_paths does not record the matched path (mt_state: $(cat "$mt_c" 2>/dev/null))"
fi

# ── Case (d): a candidate new finding does NOT reproduce on the confirmation re-run -- FLAKY.
# Must NOT defer the batch; a verify_deploy_baseline_notices entry records it as flaky, and
# deployed_critical_paths is still recorded (proceeding, not skipping the deploy bookkeeping). ──
g11_seed_state_and_mt "g11_d"
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate2 NEW" 1 ""
write_g11_deploy_headless_stub 3
run_sut --session g11_d -- 9101
mt_d="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_d.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | index(9101) != null' "$mt_d" 2>/dev/null)" = "false" ] || \
   [ "$(jq -r '.deferred_deploy_checkpoint | length' "$mt_d" 2>/dev/null)" = "0" ]; then
  common_test_pass "checkpoint (d): a flaky (non-reproducing) new finding does NOT defer the batch"
else
  common_test_fail "checkpoint (d): batch was unexpectedly deferred (mt_state: $(cat "$mt_d" 2>/dev/null))"
fi
if [ "$(jq -r '.verify_deploy_baseline_notices[-1].filtered' "$mt_d" 2>/dev/null)" = "true" ] && \
   [ "$(jq -r '.verify_deploy_baseline_notices[-1].flaky_count' "$mt_d" 2>/dev/null)" -ge "1" ]; then
  common_test_pass "checkpoint (d): notice records the finding as flaky (filtered:true, flaky_count>=1)"
else
  common_test_fail "checkpoint (d): expected a filtered notice with flaky_count>=1 (mt_state: $(cat "$mt_d" 2>/dev/null))"
fi
if [ "$(jq -r '.deployed_critical_paths | index(".claude/scripts/orchestrate-cycle-plan.sh") != null' "$mt_d" 2>/dev/null)" = "true" ]; then
  common_test_pass "checkpoint (d): deployed_critical_paths still recorded when proceeding on a flaky finding"
else
  common_test_fail "checkpoint (d): deployed_critical_paths not recorded (mt_state: $(cat "$mt_d" 2>/dev/null))"
fi

# ── Case (e): a CONFIRMED new finding names an identifier absent from this batch's own
# cycle_modified_files -- UNRELATED. Must NOT defer; notice records it as unrelated. ────────────
g11_seed_state_and_mt "g11_e"
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate8 [FAIL] test-lake-build-guard.sh" 1
write_g11_deploy_headless_stub 3
run_sut --session g11_e -- 9101
mt_e="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_e.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | index(9101) != null' "$mt_e" 2>/dev/null)" = "false" ] || \
   [ "$(jq -r '.deferred_deploy_checkpoint | length' "$mt_e" 2>/dev/null)" = "0" ]; then
  common_test_pass "checkpoint (e): a confirmed but unrelated new finding does NOT defer the batch"
else
  common_test_fail "checkpoint (e): batch was unexpectedly deferred (mt_state: $(cat "$mt_e" 2>/dev/null))"
fi
if [ "$(jq -r '.verify_deploy_baseline_notices[-1].filtered' "$mt_e" 2>/dev/null)" = "true" ] && \
   [ "$(jq -r '.verify_deploy_baseline_notices[-1].unrelated_count' "$mt_e" 2>/dev/null)" -ge "1" ]; then
  common_test_pass "checkpoint (e): notice records the finding as unrelated (filtered:true, unrelated_count>=1)"
else
  common_test_fail "checkpoint (e): expected a filtered notice with unrelated_count>=1 (mt_state: $(cat "$mt_e" 2>/dev/null))"
fi

# ── Case (f): a CONFIRMED new finding names an identifier PRESENT in this batch's own
# cycle_modified_files -- genuinely attributable. Must still defer (the gate is not disabled). ──
g11_seed_state_and_mt "g11_f"
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate3 [FAIL] .claude/scripts/orchestrate-cycle-plan.sh" 1
write_g11_deploy_headless_stub 3
run_sut --session g11_f -- 9101
mt_f="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_f.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | index(9101) != null' "$mt_f" 2>/dev/null)" = "true" ]; then
  common_test_pass "checkpoint (f): a confirmed, attributable new finding still defers the batch"
else
  common_test_fail "checkpoint (f): deferred_deploy_checkpoint does not contain 9101 (mt_state: $(cat "$mt_f" 2>/dev/null))"
fi

# ── Case (g): the defer message (stderr) and defer_ledger[].detail both name the specific
# blocking finding -- Defect B, now against the FILTERED set. Reuses case (f)'s already-run
# fixture and captured $LAST_STDERR (no separate run needed). ──────────────────────────────────
if printf '%s' "$LAST_STDERR" | grep -q "orchestrate-cycle-plan.sh"; then
  common_test_pass "checkpoint (g): defer stderr names the specific blocking finding"
else
  common_test_fail "checkpoint (g): defer stderr does not name the finding (stderr: $LAST_STDERR)"
fi
if [ "$(jq -r '.defer_ledger[-1].detail' "$mt_f" 2>/dev/null | grep -c "orchestrate-cycle-plan.sh")" -ge "1" ]; then
  common_test_pass "checkpoint (g): defer_ledger[].detail names the specific blocking finding"
else
  common_test_fail "checkpoint (g): defer_ledger[].detail does not name the finding (mt_state: $(cat "$mt_f" 2>/dev/null))"
fi

# ── Case (h): a CONFIRMED new finding names NO identifier at all -- the attribution filter must
# NEVER treat an identifier-free finding as unrelated (fail-safe toward blocking). Still defers. ─
g11_seed_state_and_mt "g11_h"
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate2 NEW" 1
write_g11_deploy_headless_stub 3
run_sut --session g11_h -- 9101
mt_h="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_h.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | index(9101) != null' "$mt_h" 2>/dev/null)" = "true" ]; then
  common_test_pass "checkpoint (h): an identifier-free confirmed finding still defers (fail-safe attribution)"
else
  common_test_fail "checkpoint (h): deferred_deploy_checkpoint does not contain 9101 (mt_state: $(cat "$mt_h" 2>/dev/null))"
fi

# ── Case (i): depth-symmetry regression guard -- a gate-8 finding present in BOTH pre and post
# snapshots is NOT treated as new (comm -13 sees it in both sets) and takes the ORIGINAL branch
# (c), never reaching the confirmation call at all (only 2 verify-deploy.sh calls). ─────────────
g11_seed_state_and_mt "g11_i"
write_g11_verify_stub "FINDING gate8 [FAIL] test-lake-build-guard.sh" "FINDING gate8 [FAIL] test-lake-build-guard.sh" 1
write_g11_deploy_headless_stub 3
run_sut --session g11_i -- 9101
mt_i="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_i.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | index(9101) != null' "$mt_i" 2>/dev/null)" = "false" ] || \
   [ "$(jq -r '.deferred_deploy_checkpoint | length' "$mt_i" 2>/dev/null)" = "0" ]; then
  common_test_pass "checkpoint (i): a gate-8 finding present in BOTH pre and post is not treated as new"
else
  common_test_fail "checkpoint (i): batch was unexpectedly deferred (mt_state: $(cat "$mt_i" 2>/dev/null))"
fi
if [ "$(jq -r '.verify_deploy_baseline_notices[-1].filtered' "$mt_i" 2>/dev/null)" = "false" ]; then
  common_test_pass "checkpoint (i): takes the ORIGINAL branch (c) (filtered:false), not the new filtered sub-branch"
else
  common_test_fail "checkpoint (i): expected filtered:false (original branch (c)) (mt_state: $(cat "$mt_i" 2>/dev/null))"
fi
if [ -f "$G11_CALL_MARKER" ] && [ "$(cat "$G11_CALL_MARKER")" = "2" ]; then
  common_test_pass "checkpoint (i): verify-deploy.sh called exactly twice (no confirmation call when new_findings is empty)"
else
  common_test_fail "checkpoint (i): expected exactly two verify-deploy.sh calls, got $(cat "$G11_CALL_MARKER" 2>/dev/null || echo 'none')"
fi

# ── Case (j): call-count guard for the ORIGINAL branch (c) (identical to the pre-existing case
# (c) fixture) -- confirms it makes exactly two verify-deploy.sh calls, i.e. the confirmation
# snapshot is fired ONLY when there is a candidate new finding to confirm. ──────────────────────
g11_seed_state_and_mt "g11_j"
write_g11_verify_stub "FINDING gate1 pre-existing" "" 1
write_g11_deploy_headless_stub 3
run_sut --session g11_j -- 9101
if [ -f "$G11_CALL_MARKER" ] && [ "$(cat "$G11_CALL_MARKER")" = "2" ]; then
  common_test_pass "checkpoint (j): branch (c) (no new findings) makes exactly two verify-deploy.sh calls"
else
  common_test_fail "checkpoint (j): expected exactly two verify-deploy.sh calls, got $(cat "$G11_CALL_MARKER" 2>/dev/null || echo 'none')"
fi

# ── Case (k): Defect A depth-disagreement report -- deploy-headless.sh's OWN internal
# --skip-slow verify reports exit 0 (landed_verify_clean, a fast PASS) for this same tree, yet
# the checkpoint's independent full-depth comparison still finds a confirmed, attributable
# blocking finding. Reported as an explicit depth disagreement, not a silent contradiction. Goes
# beyond the plan's originally-enumerated (d)-(j) letter range per its own Scope Hypothesis note
# ("add ... cases as the wiring actually requires"), since the Testing & Validation section
# separately names this as its own acceptance criterion. ───────────────────────────────────────
g11_seed_state_and_mt "g11_k"
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate3 [FAIL] .claude/scripts/orchestrate-cycle-plan.sh" 1
write_g11_deploy_headless_stub 0
run_sut --session g11_k -- 9101
mt_k="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_k.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | index(9101) != null' "$mt_k" 2>/dev/null)" = "true" ]; then
  common_test_pass "checkpoint (k): still defers despite deploy-headless.sh's own fast verify passing"
else
  common_test_fail "checkpoint (k): deferred_deploy_checkpoint does not contain 9101 (mt_state: $(cat "$mt_k" 2>/dev/null))"
fi
if printf '%s' "$LAST_STDERR" | grep -q "DEPTH NOTE"; then
  common_test_pass "checkpoint (k): stderr carries the explicit depth-disagreement note"
else
  common_test_fail "checkpoint (k): stderr missing the depth-disagreement note (stderr: $LAST_STDERR)"
fi
if [ "$(jq -r '.defer_ledger[-1].depth_disagreement' "$mt_k" 2>/dev/null)" = "true" ]; then
  common_test_pass "checkpoint (k): defer_ledger[].depth_disagreement records the depth disagreement"
else
  common_test_fail "checkpoint (k): defer_ledger[].depth_disagreement is not true (mt_state: $(cat "$mt_k" 2>/dev/null))"
fi

# ── Case (l): skip on unchanged hash -- the ordinary case. Ledger clean, same content, fresh
# (well within DEPLOY_LEDGER_MAX_AGE_SEC's default 86400s) -- must skip via skip_hash without
# ever invoking deploy-headless.sh or verify-deploy.sh at all. Deliberately configured with
# stubs that WOULD defer if reached, so a regression that fails to skip is caught loudly. ───────
g11_seed_state_and_mt "g11_l"
g11_seed_source_store
g11_seed_ledger '[9101]' "clean" 60
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate2 NEW" 1
write_g11_deploy_headless_stub 1
run_sut --session g11_l -- 9101
mt_l="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_l.json"
if [ "$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)" = "0" ]; then
  common_test_pass "checkpoint (l): skip_hash never invokes deploy-headless.sh"
else
  common_test_fail "checkpoint (l): expected deploy-headless.sh to be skipped, got $(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null) call(s)"
fi
if [ "$(jq -r '.deferred_deploy_checkpoint | length' "$mt_l" 2>/dev/null)" = "0" ]; then
  common_test_pass "checkpoint (l): the batch is not deferred on a hash skip"
else
  common_test_fail "checkpoint (l): batch was unexpectedly deferred (mt_state: $(cat "$mt_l" 2>/dev/null))"
fi
if [ "$(jq -r '.redeploy_skip_notices[-1].decision' "$mt_l" 2>/dev/null)" = "skip_hash" ]; then
  common_test_pass "checkpoint (l): redeploy_skip_notices records decision=skip_hash"
else
  common_test_fail "checkpoint (l): expected redeploy_skip_notices[-1].decision=skip_hash (mt_state: $(cat "$mt_l" 2>/dev/null))"
fi
if [ "$(jq -r '.deployed_critical_paths | length' "$mt_l" 2>/dev/null)" = "0" ]; then
  common_test_pass "checkpoint (l): deployed_critical_paths is left unchanged (empty) on a skip"
else
  common_test_fail "checkpoint (l): expected deployed_critical_paths to stay empty on a skip (mt_state: $(cat "$mt_l" 2>/dev/null))"
fi

# ── Case (m): skip within the recency window -- the self-modifying-task case. Content changed
# on a path named in cycle_modified_files, ledger recent, same task number -- must skip via
# skip_attributed, again without ever invoking the (defer-triggering) stubs. ────────────────────
g11_seed_state_and_mt "g11_m"
g11_seed_source_store
g11_seed_ledger '[9101]' "clean" 300
g11_mutate_source_file "scripts/orchestrate-cycle-plan.sh"
g11_set_cycle_modified_files "g11_m" '["agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh"]'
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate2 NEW" 1
write_g11_deploy_headless_stub 1
run_sut --session g11_m -- 9101
mt_m="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_m.json"
if [ "$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)" = "0" ]; then
  common_test_pass "checkpoint (m): skip_attributed never invokes deploy-headless.sh"
else
  common_test_fail "checkpoint (m): expected deploy-headless.sh to be skipped, got $(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null) call(s)"
fi
if [ "$(jq -r '.redeploy_skip_notices[-1].decision' "$mt_m" 2>/dev/null)" = "skip_attributed" ]; then
  common_test_pass "checkpoint (m): redeploy_skip_notices records decision=skip_attributed"
else
  common_test_fail "checkpoint (m): expected redeploy_skip_notices[-1].decision=skip_attributed (mt_state: $(cat "$mt_m" 2>/dev/null))"
fi
if [ "$(jq -r '.redeploy_skip_notices[-1].attributing_tasks | index(9101) != null' "$mt_m" 2>/dev/null)" = "true" ]; then
  common_test_pass "checkpoint (m): the skip notice attributes the skip to project #9101"
else
  common_test_fail "checkpoint (m): expected attributing_tasks to contain 9101 (mt_state: $(cat "$mt_m" 2>/dev/null))"
fi

# ── Case (n): NO skip when the source store genuinely changed OUTSIDE the recency window --
# full pipeline runs, and the ledger is rewritten with the new aggregate and outcome clean. ─────
g11_seed_state_and_mt "g11_n"
g11_seed_source_store
g11_seed_ledger '[9101]' "clean" 5000
g11_mutate_source_file "scripts/orchestrate-cycle-plan.sh"
g11_set_cycle_modified_files "g11_n" '["agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh"]'
write_g11_verify_stub "" "" 0
write_g11_deploy_headless_stub 0
run_sut --session g11_n -- 9101
mt_n="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_n.json"
if [ "$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)" = "1" ]; then
  common_test_pass "checkpoint (n): outside the recency window, the full pipeline runs (deploy-headless.sh called)"
else
  common_test_fail "checkpoint (n): expected exactly one deploy-headless.sh call, got $(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 'none')"
fi
if [ "$(jq -r '.deferred_deploy_checkpoint | length' "$mt_n" 2>/dev/null)" = "0" ]; then
  common_test_pass "checkpoint (n): a clean redeploy does not defer the batch"
else
  common_test_fail "checkpoint (n): batch was unexpectedly deferred (mt_state: $(cat "$mt_n" 2>/dev/null))"
fi
ledger_n_outcome="$(jq -r '.verify_outcome' "$WORKDIR/specs/.orchestrator-deploy-ledger.json" 2>/dev/null)"
expected_hash_n="$(deploy_ledger_hash_state "$WORKDIR" "$WORKDIR/.claude/context/reference/orchestrator-critical-paths.json" | jq -r '.aggregate')"
ledger_n_agg="$(jq -r '.aggregate' "$WORKDIR/specs/.orchestrator-deploy-ledger.json" 2>/dev/null)"
if [ "$ledger_n_outcome" = "clean" ] && [ "$ledger_n_agg" = "$expected_hash_n" ]; then
  common_test_pass "checkpoint (n): the ledger is rewritten with the new aggregate and outcome clean"
else
  common_test_fail "checkpoint (n): expected ledger outcome=clean aggregate=$expected_hash_n, got outcome=$ledger_n_outcome aggregate=$ledger_n_agg"
fi

# ── Case (o): NO skip on a FOREIGN change -- an in-window, shared-task ledger, but the critical
# path that actually changed on disk is absent from cycle_modified_files (something else changed
# the source store) -- the attributed skip must not fire. ───────────────────────────────────────
g11_seed_state_and_mt "g11_o"
g11_seed_source_store
g11_seed_ledger '[9101]' "clean" 300
g11_mutate_source_file "scripts/orchestrate-cycle-plan.sh"
g11_set_cycle_modified_files "g11_o" '["agent-system/extensions/core/scripts/task-lock.sh"]'
write_g11_verify_stub "" "" 0
write_g11_deploy_headless_stub 0
run_sut --session g11_o -- 9101
if [ "$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)" = "1" ]; then
  common_test_pass "checkpoint (o): a foreign changed critical path (not covered by cycle_modified_files) is not skipped"
else
  common_test_fail "checkpoint (o): expected the pipeline to run (not skip) on a foreign change, got $(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 'none') call(s)"
fi

# ── Case (p): deploy_pending override -- a batch task directory's own .return-meta.json carries
# deploy_pending:true, forcing `run` despite an otherwise-matching (skip-eligible) hash. ────────
g11_seed_state_and_mt "g11_p"
g11_seed_source_store
g11_seed_ledger '[9101]' "clean" 60
mkdir -p "$WORKDIR/specs/9101_g11_terminal"
jq -n '{deploy_pending: true}' > "$WORKDIR/specs/9101_g11_terminal/.return-meta.json"
write_g11_verify_stub "" "" 0
write_g11_deploy_headless_stub 0
run_sut --session g11_p -- 9101
if [ "$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)" = "1" ]; then
  common_test_pass "checkpoint (p): a deploy_pending batch task forces run despite an otherwise-matching hash"
else
  common_test_fail "checkpoint (p): expected the pipeline to run under deploy_pending override, got $(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 'none') call(s)"
fi
rm -f "$WORKDIR/specs/9101_g11_terminal/.return-meta.json"
rmdir "$WORKDIR/specs/9101_g11_terminal" 2>/dev/null || true

# ── Case (q): negative record -- a branch (b) defer writes verify_outcome:"blocking" (never
# skip-eligible); a FOLLOWING run with genuinely unchanged content must still NOT skip, and the
# ledger converges back to "clean" once a clean deploy lands. Uses g11_reset_mt (not
# g11_seed_state_and_mt) for the second run so the durable ledger survives across the two
# invocations, exactly as it would across two real /orchestrate runs. ───────────────────────────
g11_seed_state_and_mt "g11_q"
g11_seed_source_store
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate3 [FAIL] .claude/scripts/orchestrate-cycle-plan.sh" 1
write_g11_deploy_headless_stub 3
run_sut --session g11_q -- 9101
LEDGER_FILE_Q="$WORKDIR/specs/.orchestrator-deploy-ledger.json"
if [ -f "$LEDGER_FILE_Q" ] && [ "$(jq -r '.verify_outcome' "$LEDGER_FILE_Q" 2>/dev/null)" = "blocking" ]; then
  common_test_pass "checkpoint (q): a branch (b) defer writes a negative 'blocking' ledger record"
else
  common_test_fail "checkpoint (q): expected ledger verify_outcome=blocking after a branch-(b) defer, got: $(cat "$LEDGER_FILE_Q" 2>/dev/null || echo MISSING)"
fi

g11_reset_mt "g11_q2" '["agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh"]'
write_g11_verify_stub "" "" 0
write_g11_deploy_headless_stub 0
run_sut --session g11_q2 -- 9101
if [ "$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)" = "1" ]; then
  common_test_pass "checkpoint (q): a following run with unchanged content does NOT skip on a non-eligible (blocking) ledger record"
else
  common_test_fail "checkpoint (q): expected the pipeline to run (not skip) despite unchanged content, got $(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 'none') call(s)"
fi
if [ "$(jq -r '.verify_outcome' "$LEDGER_FILE_Q" 2>/dev/null)" = "clean" ]; then
  common_test_pass "checkpoint (q): the ledger converges back to 'clean' once a clean deploy lands"
else
  common_test_fail "checkpoint (q): expected ledger verify_outcome=clean after the follow-up run, got $(jq -c '.' "$LEDGER_FILE_Q" 2>/dev/null)"
fi

# ── Case (r): the NAMED self-modifying-task acceptance criterion. A task whose file_scope and
# cycle_modified_files overlap scripts/orchestrate-cycle-plan.sh. Invocation 1 (empty ledger)
# runs the full redeploy; the fixture source file is then edited (new hash, by construction)
# before invocations 2 and 3, which must both skip via skip_attributed -- so the TOTAL deploy
# count across all three invocations stays 1. The counterfactual re-run with
# DEPLOY_LEDGER_RECENT_SEC=-1 (a hash-only rule, in effect, since the recency window can never be
# satisfied) proves this is the ATTRIBUTED rule doing the work, not the hash rule: the hash
# changes on every one of the three invocations by construction, so a hash-only rule redeploys
# every time (count 3). This is what proves shipping only the hash skip would leave the observed
# failure mode fully intact. ──────────────────────────────────────────────────────────────────
g11_run_self_modifying_sequence() {
  # Usage: g11_run_self_modifying_sequence <label> [recent_sec_override]
  # Fresh baseline + empty ledger, then three invocations (mutating the source file and
  # resetting mt_state, but NOT the ledger, between each), summing the per-invocation
  # deploy-headless.sh call counts. Echoes the total on stdout.
  local label="$1" override="${2:-}"
  local total=0 c

  g11_reset_mt "g11_r_${label}_a" '["agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh"]'
  rm -f "$WORKDIR/specs/.orchestrator-deploy-ledger.json"
  g11_seed_source_store
  write_g11_verify_stub "" "" 0
  write_g11_deploy_headless_stub 0
  if [ -n "$override" ]; then
    DEPLOY_LEDGER_RECENT_SEC="$override" run_sut --session "g11_r_${label}_a" -- 9101
  else
    run_sut --session "g11_r_${label}_a" -- 9101
  fi
  c="$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)"; total=$((total + c))

  g11_mutate_source_file "scripts/orchestrate-cycle-plan.sh"
  g11_reset_mt "g11_r_${label}_b" '["agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh"]'
  write_g11_deploy_headless_stub 0
  if [ -n "$override" ]; then
    DEPLOY_LEDGER_RECENT_SEC="$override" run_sut --session "g11_r_${label}_b" -- 9101
  else
    run_sut --session "g11_r_${label}_b" -- 9101
  fi
  c="$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)"; total=$((total + c))

  g11_mutate_source_file "scripts/orchestrate-cycle-plan.sh"
  g11_reset_mt "g11_r_${label}_c" '["agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh"]'
  write_g11_deploy_headless_stub 0
  if [ -n "$override" ]; then
    DEPLOY_LEDGER_RECENT_SEC="$override" run_sut --session "g11_r_${label}_c" -- 9101
  else
    run_sut --session "g11_r_${label}_c" -- 9101
  fi
  c="$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)"; total=$((total + c))

  echo "$total"
}

g11_r_normal_count="$(g11_run_self_modifying_sequence "normal")"
if [ "$g11_r_normal_count" = "1" ]; then
  common_test_pass "checkpoint (r): self-modifying-task acceptance -- total deploy count stays 1 across 3 invocations (the attributed skip closes the observed failure mode)"
else
  common_test_fail "checkpoint (r): expected total deploy count 1 across 3 self-modifying invocations, got $g11_r_normal_count"
fi

g11_r_counterfactual_count="$(g11_run_self_modifying_sequence "counterfactual" "-1")"
if [ "$g11_r_counterfactual_count" = "3" ]; then
  common_test_pass "checkpoint (r): counterfactual -- a hash-only rule (DEPLOY_LEDGER_RECENT_SEC=-1, recency window unsatisfiable) redeploys on every one of the 3 invocations, proving the attributed rule (not the hash rule) is what closes the failure mode"
else
  common_test_fail "checkpoint (r): expected counterfactual deploy count 3 (a hash-only rule never skips the self-modifying class), got $g11_r_counterfactual_count"
fi

rm -f "$WORKDIR/.claude/scripts/verify-deploy.sh" "$WORKDIR/.claude/scripts/deploy-headless.sh" "$G11_CALL_MARKER" "$G11_DEPLOY_CALL_MARKER"
rm -rf "$G11_SOURCE_ROOT"
rm -f "$WORKDIR/specs/.orchestrator-deploy-ledger.json"

# ── Case (s): WIDENED TRIGGER PREDICATE (this task's Part 1 core change) -- matched_count == 0
# (cycle_modified_files touches a file under agent-system/extensions/** that is NOT one of the
# curated orchestrator-critical-paths.json entries) but deploy_pending:true is set on candidate
# 9101's own .return-meta.json (postflight's completion-deploy gate already refused a prior
# cycle). Before this task's hoist, deploy_pending_any was computed ONLY INSIDE the
# `matched_count -gt 0` branch, so this exact combination never reached the deploy body at all --
# the D6 residual this phase retires. Distinct from case (p) above: case (p)'s default fixture
# cycle_modified_files (`.claude/scripts/orchestrate-cycle-plan.sh`) already matches a curated
# critical path, so matched_count is already >0 there and (p) only proves the LEDGER's own
# deploy_pending override, never the widened OR-predicate itself. This is the refusal-then-
# recovery path named in this task's own dispatch acceptance criterion #2. ──────────────────────
g11_seed_state_and_mt "g11_s"
g11_seed_source_store
g11_set_cycle_modified_files "g11_s" '["agent-system/extensions/core/scripts/foo.sh"]'
mkdir -p "$WORKDIR/specs/9101_g11_terminal"
jq -n '{deploy_pending: true}' > "$WORKDIR/specs/9101_g11_terminal/.return-meta.json"
write_g11_verify_stub "" "" 0
write_g11_deploy_headless_stub 0
run_sut --session g11_s -- 9101
if [ "$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)" = "1" ]; then
  common_test_pass "checkpoint (s): the widened predicate reaches the deploy body when matched_count==0 but deploy_pending_any=true (a non-allowlisted agent-system/extensions/** path)"
else
  common_test_fail "checkpoint (s): expected the pipeline to run under the widened predicate, got $(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 'none') call(s)"
fi
if echo "$LAST_STDERR" | grep -q "REDEPLOY CHECKPOINT: triggered by the deploy_pending marker" && \
   echo "$LAST_STDERR" | grep -q '\[9101\]'; then
  common_test_pass "checkpoint (s): the announcement names its own reason (deploy_pending marker naming the candidate), not a misleading 'touched 0 orchestrator-critical path(s)' line"
else
  common_test_fail "checkpoint (s): expected the deploy_pending-triggered announcement naming the candidate, got: $LAST_STDERR"
fi
if echo "$LAST_STDERR" | grep -q "touched 0 orchestrator-critical path(s)"; then
  common_test_fail "checkpoint (s): the misleading 'touched 0 orchestrator-critical path(s)' line must not appear on the widened path"
else
  common_test_pass "checkpoint (s): no misleading 'touched 0 orchestrator-critical path(s)' line"
fi
mt_s="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_s.json"
if [ "$(jq -r '.cycle_modified_files' "$mt_s" 2>/dev/null)" = "[]" ]; then
  common_test_pass "checkpoint (s): cycle_modified_files is still reset to [] after the widened-path run (unconditional reset preserved)"
else
  common_test_fail "checkpoint (s): expected cycle_modified_files reset to [] after the run, got: $(cat "$mt_s" 2>/dev/null)"
fi
# Ledger-consult assertion (plan verification requirement): the widened path must still ROUTE
# THROUGH deploy_ledger_decide and write the durable ledger on a clean outcome, never bypass it --
# a written ledger record with verify_outcome=clean is only reachable via that consult+write path.
ledger_file_s="$WORKDIR/specs/.orchestrator-deploy-ledger.json"
if [ -f "$ledger_file_s" ] && [ "$(jq -r '.verify_outcome' "$ledger_file_s" 2>/dev/null)" = "clean" ]; then
  common_test_pass "checkpoint (s): the widened path still routes through deploy_ledger_decide (durable ledger written with verify_outcome=clean), not a bypass"
else
  common_test_fail "checkpoint (s): expected the durable ledger to be written with verify_outcome=clean on the widened path, got: $(cat "$ledger_file_s" 2>/dev/null || echo MISSING)"
fi
rm -f "$WORKDIR/specs/9101_g11_terminal/.return-meta.json"
rmdir "$WORKDIR/specs/9101_g11_terminal" 2>/dev/null || true
rm -f "$WORKDIR/.claude/scripts/verify-deploy.sh" "$WORKDIR/.claude/scripts/deploy-headless.sh" "$G11_CALL_MARKER" "$G11_DEPLOY_CALL_MARKER"
rm -rf "$G11_SOURCE_ROOT"
rm -f "$WORKDIR/specs/.orchestrator-deploy-ledger.json"

# ── Case (t): SELF-OVERWRITE HAZARD, deploy-landed branch (exit 3, clean gate) -- the redeploy
# checkpoint's own deploy-headless.sh call rewrites the staged SUT IN PLACE, mid-execution, exactly
# as the observed incident did (bash resumes reading the rewritten file at a stale byte offset and
# dies with a spurious "unbound variable"/syntax error). Pre-fix (this script not yet function-
# wrapped) this case is expected to FAIL -- that failure is the red-first proof the fixture actually
# detects the hazard, not evidence of a fixture defect. Post-fix (Phase 2's function-wrap) it must
# PASS: SUT exits 0, stdout is valid non-empty JSON carrying a REAL dispatch row for the live
# candidate (9111, not just checkpoint bookkeeping on the terminal-only fixture every other case in
# this group uses), and stderr carries none of the incident's crash signatures. ─────────────────
g11_setup_dispatch_candidate "g11_t" "researched"
write_g11_verify_stub "" "" 0
write_g11_self_rewriting_deploy_stub 3
run_sut --session g11_t -- 9101 9111
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "checkpoint (t): SUT exits 0 despite the mid-run self-rewrite (deploy-landed branch)"
else
  common_test_fail "checkpoint (t): SUT exited $LAST_EXIT after the mid-run self-rewrite (stderr: $LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | jq -e . >/dev/null 2>&1; then
  common_test_pass "checkpoint (t): stdout is valid, non-empty JSON after the mid-run self-rewrite"
else
  common_test_fail "checkpoint (t): stdout did not parse as JSON after the mid-run self-rewrite (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 9111)) | length')" = "1" ] && \
   [ "$(jqf '.dispatch | map(select(.task == 9111)) | .[0].phase')" = "plan" ]; then
  common_test_pass "checkpoint (t): a real, non-empty dispatch row for the live candidate survives the mid-run self-rewrite"
else
  common_test_fail "checkpoint (t): expected a dispatch row for candidate #9111 (phase plan), got: $LAST_STDOUT"
fi
if echo "$LAST_STDERR" | grep -qiE 'unbound variable|syntax error|unexpected (token|EOF)'; then
  common_test_fail "checkpoint (t): stderr carries a crash signature from the mid-run self-rewrite: $LAST_STDERR"
else
  common_test_pass "checkpoint (t): stderr carries none of the incident's crash signatures"
fi
if [ "$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)" = "1" ]; then
  common_test_pass "checkpoint (t): deploy-headless.sh was called exactly once"
else
  common_test_fail "checkpoint (t): expected exactly one deploy-headless.sh call, got $(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 'none')"
fi
rm -f "$WORKDIR/.claude/scripts/verify-deploy.sh" "$WORKDIR/.claude/scripts/deploy-headless.sh" "$G11_CALL_MARKER" "$G11_DEPLOY_CALL_MARKER"
rm -f "$WORKDIR/specs/.orchestrator-deploy-ledger.json"

# ── Case (u): SELF-OVERWRITE HAZARD, deploy-failure branch (exit 1) -- the same mid-run self-
# rewrite, but on the branch that must defer remaining tasks rather than proceed. Confirms the
# wrap does not weaken the deploy-failure defer contract even when the rewrite happens: both the
# terminal fixture task (9101) and the live candidate (9111) must land in
# deferred_deploy_checkpoint with an intact defer_ledger entry, and the SUT must still complete
# (exit 0, valid JSON) rather than dying mid-read. ────────────────────────────────────────────────
g11_setup_dispatch_candidate "g11_u" "researched"
write_g11_verify_stub "FINDING gate1 pre-existing" "FINDING gate2 NEW" 1
write_g11_self_rewriting_deploy_stub 1
run_sut --session g11_u -- 9101 9111
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "checkpoint (u): SUT exits 0 despite the mid-run self-rewrite (deploy-failure branch)"
else
  common_test_fail "checkpoint (u): SUT exited $LAST_EXIT after the mid-run self-rewrite (stderr: $LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | jq -e . >/dev/null 2>&1; then
  common_test_pass "checkpoint (u): stdout is valid, non-empty JSON after the mid-run self-rewrite"
else
  common_test_fail "checkpoint (u): stdout did not parse as JSON after the mid-run self-rewrite (stdout: $LAST_STDOUT)"
fi
if echo "$LAST_STDERR" | grep -qiE 'unbound variable|syntax error|unexpected (token|EOF)'; then
  common_test_fail "checkpoint (u): stderr carries a crash signature from the mid-run self-rewrite: $LAST_STDERR"
else
  common_test_pass "checkpoint (u): stderr carries none of the incident's crash signatures"
fi
mt_u="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g11_u.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | index(9101) != null' "$mt_u" 2>/dev/null)" = "true" ] && \
   [ "$(jq -r '.deferred_deploy_checkpoint | index(9111) != null' "$mt_u" 2>/dev/null)" = "true" ]; then
  common_test_pass "checkpoint (u): both the terminal fixture task and the live candidate are deferred (deploy-failure defer not weakened by the rewrite)"
else
  common_test_fail "checkpoint (u): deferred_deploy_checkpoint missing an expected task (mt_state: $(cat "$mt_u" 2>/dev/null))"
fi
if [ "$(jq -r '.defer_ledger[-1].detail' "$mt_u" 2>/dev/null | grep -c "deploy-headless.sh exit 1")" -ge "1" ]; then
  common_test_pass "checkpoint (u): defer_ledger[].detail is intact (names the deploy-headless.sh exit code)"
else
  common_test_fail "checkpoint (u): defer_ledger[].detail missing/incorrect (mt_state: $(cat "$mt_u" 2>/dev/null))"
fi
if [ "$(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 0)" = "1" ]; then
  common_test_pass "checkpoint (u): deploy-headless.sh was called exactly once"
else
  common_test_fail "checkpoint (u): expected exactly one deploy-headless.sh call, got $(cat "$G11_DEPLOY_CALL_MARKER" 2>/dev/null || echo 'none')"
fi
rm -f "$WORKDIR/.claude/scripts/verify-deploy.sh" "$WORKDIR/.claude/scripts/deploy-headless.sh" "$G11_CALL_MARKER" "$G11_DEPLOY_CALL_MARKER"
rm -f "$WORKDIR/specs/.orchestrator-deploy-ledger.json"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 12: --compare forwarding -- an implement-phase candidate's build-dispatch argv gains
# --compare; a plan-phase candidate's does not. The gate is scoped by THIS script (`$g = the
# candidate's dispatched phase`), not by orchestrate-build-dispatch.sh itself (which is
# phase-agnostic and is exercised separately in its own test suite).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 12: --compare forwarding (implement-phase only, never research/plan)"

G12_ARGV_LOG="$WORKDIR/g12-build-dispatch-argv.log"
: > "$G12_ARGV_LOG"
# Real Identity-bearing file (see Group 4/5's stub comment for why).
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$G12_ARGV_LOG"
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"

cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1201, "project_name": "g12_plan_candidate", "task_type": "general", "status": "researched", "description": "plan-phase candidate -- --compare must never reach this dispatch", "dependencies": [], "file_scope": ["specs/g12-scope/1201"]},
    {"project_number": 1202, "project_name": "g12_implement_candidate", "task_type": "general", "status": "implementing", "description": "implement-phase candidate -- --compare must reach this dispatch", "dependencies": [], "file_scope": ["specs/g12-scope/1202"]}
  ]
}
EOF
reset_lock_dirs

run_sut --session g12_sess --compare -- 1201 1202

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 12: SUT exits 0"
else
  common_test_fail "Group 12: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

g12_plan_argv=$(grep '^1201 plan' "$G12_ARGV_LOG" || true)
g12_implement_argv=$(grep '^1202 implement' "$G12_ARGV_LOG" || true)

if echo "$g12_implement_argv" | grep -q -- "--compare"; then
  common_test_pass "Group 12: --compare forwarded into build_args for the implement-phase candidate"
else
  common_test_fail "Group 12: --compare missing from implement-phase build_args (argv: '$g12_implement_argv')"
fi

if echo "$g12_plan_argv" | grep -q -- "--compare"; then
  common_test_fail "Group 12: --compare unexpectedly forwarded into build_args for the plan-phase candidate (argv: '$g12_plan_argv')"
else
  common_test_pass "Group 12: --compare NOT forwarded into build_args for the plan-phase candidate"
fi

# ── --compare --hard together: both flags reach the implement dispatch (composition, never
# competing) ──────────────────────────────────────────────────────────────────────────────────
: > "$G12_ARGV_LOG"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1203, "project_name": "g12_hard_candidate", "task_type": "general", "status": "implementing", "description": "implement-phase candidate exercising --compare --hard composition", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs

run_sut --session g12b_sess --compare --hard -- 1203

g12_hard_argv=$(grep '^1203 implement' "$G12_ARGV_LOG" || true)
if echo "$g12_hard_argv" | grep -q -- "--compare" && echo "$g12_hard_argv" | grep -q -- "--hard"; then
  common_test_pass "Group 12: --compare --hard together both reach the implement dispatch (composition, not competition)"
else
  common_test_fail "Group 12: expected both --compare and --hard in implement build_args, got: '$g12_hard_argv'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 13: degraded-classifier fallback table -- the path taken ONLY when
# orchestrate-triage-classify.sh itself exits non-zero. This is the drift risk the live
# classifier's own header discipline note does not, by itself, prevent: a fourth site
# (orchestrate-cycle-plan.sh's inline fallback `case` statement) that must move in lockstep with
# the live classifier but is normally dormant, so a missed edit here would silently ship a
# not_started->plan fallback while the live path correctly routes to research (or vice versa).
# The `not_started` row is now EFFORT-CONDITIONAL (research-first default, `--fast` preserves the
# prior plan-first behavior); both effort variants are asserted below against the fallback table,
# and Group 20 asserts the SAME two variants against the LIVE classifier so the two never
# silently diverge. --dry-run is sufficient: the decision pass (which the fallback table lives
# inside) runs unconditionally and --dry-run renders its output directly, per this script's own
# header.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 13: degraded-classifier fallback table (orchestrate-triage-classify.sh exit != 0)"

cat > "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh" <<'EOF'
#!/usr/bin/env bash
echo "orchestrate-triage-classify.sh: simulated degraded exit (fixture)" >&2
exit 3
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1301, "project_name": "g13_not_started", "task_type": "general", "status": "not_started", "description": "fresh task, degraded-fallback default-flip check", "dependencies": [], "file_scope": []},
    {"project_number": 1302, "project_name": "g13_researching", "task_type": "general", "status": "researching", "description": "in-flight research, degraded-fallback researching row check", "dependencies": [], "file_scope": []},
    {"project_number": 1303, "project_name": "g13_blocked_no_deps", "task_type": "general", "status": "blocked", "description": "non-discharged blocked, empty dependencies[], degraded-fallback blocked row check", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs

run_sut --session g13_sess --dry-run -- 1301 1302 1303

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 13: SUT exits 0 despite the degraded classifier"
else
  common_test_fail "Group 13: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

if echo "$LAST_STDERR" | grep -q "orchestrate-triage-classify.sh degraded"; then
  common_test_pass "Group 13: degraded-classifier WARNING logged"
else
  common_test_fail "Group 13: no degraded-classifier WARNING in stderr: $LAST_STDERR"
fi

if [ "$(jqf '.dispatch | map(select(.task == 1301)) | .[0].phase')" = "research" ]; then
  common_test_pass "Group 13: fallback table routes not_started -> research (research-first default, no --fast, matching the live classifier)"
else
  common_test_fail "Group 13: expected not_started candidate #1301 to route to research via the fallback table, got: $(jqf '.dispatch | map(select(.task == 1301))')"
fi

if [ "$(jqf '.dispatch | map(select(.task == 1302)) | .[0].phase')" = "research" ]; then
  common_test_pass "Group 13: fallback table keeps researching -> research (load-bearing for the needs_research return path)"
else
  common_test_fail "Group 13: expected researching candidate #1302 to route to research via the fallback table, got: $(jqf '.dispatch | map(select(.task == 1302))')"
fi

if [ "$(jqf '.blocked | map(select(.task == 1303)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 1303)) | .[0].reason')" = "fallback classification (triage-classify.sh degraded): status blocked" ]; then
  common_test_pass "Group 13: fallback table routes a non-discharged blocked/empty-deps candidate to needs_human -> blocked[] (agrees with the live classifier's converged row)"
else
  common_test_fail "Group 13: expected blocked candidate #1303 to surface in blocked[] via the fallback table, got: $(jqf '.blocked | map(select(.task == 1303))')"
fi

# --fast variant: not_started reverts to plan (the pre-research-first escape hatch); researching
# is NEVER skipped by --fast (only not_started reads effort); blocked/empty-deps is unaffected by
# effort either way.
reset_lock_dirs
run_sut --session g13_sess_fast --dry-run --fast -- 1301 1302 1303

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 13 (--fast): SUT exits 0 despite the degraded classifier"
else
  common_test_fail "Group 13 (--fast): SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

if [ "$(jqf '.dispatch | map(select(.task == 1301)) | .[0].phase')" = "plan" ]; then
  common_test_pass "Group 13 (--fast): fallback table routes not_started -> plan, matching the live classifier's --effort fast row"
else
  common_test_fail "Group 13 (--fast): expected not_started candidate #1301 to route to plan via the fallback table, got: $(jqf '.dispatch | map(select(.task == 1301))')"
fi

if [ "$(jqf '.dispatch | map(select(.task == 1302)) | .[0].phase')" = "research" ]; then
  common_test_pass "Group 13 (--fast): fallback table keeps researching -> research even under --fast (planner-requested research never skipped)"
else
  common_test_fail "Group 13 (--fast): expected researching candidate #1302 to route to research via the fallback table, got: $(jqf '.dispatch | map(select(.task == 1302))')"
fi

if [ "$(jqf '.blocked | map(select(.task == 1303)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 1303)) | .[0].reason')" = "fallback classification (triage-classify.sh degraded): status blocked" ]; then
  common_test_pass "Group 13 (--fast): fallback table keeps the blocked/empty-deps candidate in needs_human -> blocked[] under --fast too"
else
  common_test_fail "Group 13 (--fast): expected blocked candidate #1303 to surface in blocked[] via the fallback table, got: $(jqf '.blocked | map(select(.task == 1303))')"
fi

# Restore the real classifier for any test run after this point -- Group 20 below relies on the
# real (non-stubbed) classifier being back in place.
cp "$CORE_DIR/orchestrate-triage-classify.sh" "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 14: research_questions --focus wiring (research on demand, Stage A.8). Tests the WIRING
# only (orchestrate-cycle-plan.sh reads state.json's research_questions, joins them, and forwards
# as --focus to orchestrate-build-dispatch.sh) -- the --focus flag's own rendering into the
# dispatch file's "User focus:" line is orchestrate-build-dispatch.sh's OWN contract, already
# covered by test-orchestrate-build-dispatch.sh (its own "focus_prompt threaded into prompt text"
# assertion). No change was needed inside that script for this task, so this suite does not
# re-test its rendering.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 14: research_questions --focus wiring at the research-dispatch build call"

G14_ARGV_LOG="$WORKDIR/g14-build-dispatch-argv.log"
: > "$G14_ARGV_LOG"
# Real Identity-bearing file (see Group 4/5's stub comment for why).
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$G14_ARGV_LOG"
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1401, "project_name": "g14_needs_research", "task_type": "meta", "status": "researching", "description": "planner requested research", "dependencies": [], "file_scope": [], "research_questions": ["Does library X expose a streaming API?", "Is the retry policy configurable?"]},
    {"project_number": 1402, "project_name": "g14_ordinary_research", "task_type": "meta", "status": "researching", "description": "ordinary in-flight research, no research_questions", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs

run_sut --session g14_sess -- 1401 1402

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 14: SUT exits 0"
else
  common_test_fail "Group 14: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

g14_line_1401=$(grep '^1401 research' "$G14_ARGV_LOG" || true)
if echo "$g14_line_1401" | grep -qF -- "--focus Does library X expose a streaming API?; Is the retry policy configurable?"; then
  common_test_pass "Group 14: research_questions joined and forwarded as --focus for the needs_research-originated task"
else
  common_test_fail "Group 14: expected --focus with the joined research_questions in argv, got: '$g14_line_1401'"
fi

g14_line_1402=$(grep '^1402 research' "$G14_ARGV_LOG" || true)
if [ -n "$g14_line_1402" ] && ! echo "$g14_line_1402" | grep -q -- "--focus"; then
  common_test_pass "Group 14: no research_questions -> no --focus flag passed (byte-for-byte no-op)"
else
  common_test_fail "Group 14: unexpected --focus (or missing argv line) for the ordinary research candidate: '$g14_line_1402'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 15: stdout/stderr stream discipline at every JSON-consuming collaborator call.
#
# This script's output contract reserves stdout for the single-line plan JSON and puts every
# human diagnostic on stderr. Each collaborator it shells out to (orchestrate-build-dispatch.sh,
# orchestrate-build-aux-dispatch.sh, orchestrate-triage-classify.sh, orchestrate-batch-admit.sh)
# holds the same contract for its OWN stdout payload. Capturing any of them with `2>&1` folds
# their diagnostics into the payload, and the jq that parses it then either fails outright (the
# single-object consumers) or -- worse, because the exit status is still 0 and the degraded-path
# warning never fires -- silently ingests a garbage NDJSON row.
#
# These collaborators are chatty on stderr in production: the --lit resolver's [lit:auto]
# rationale alone fires on essentially every literature-mode run. The stubs below therefore make
# each one write to stderr while returning a VALID payload on stdout, and assert (a) stdout is
# still parseable plan JSON and (b) the diagnostic reached stderr rather than vanishing.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 15: stdout stays pure JSON when collaborators write to stderr"

# Real Identity-bearing file (see Group 4/5's stub comment for why). Switched from a quoted to
# an unquoted heredoc so $WORKDIR expands into a real, writable path at write time.
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
echo "[orchestrate-build-dispatch] [lit:auto] simulated resolver rationale (fixture)" >&2
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"

cat > "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh" <<'EOF'
#!/usr/bin/env bash
echo "[triage] simulated classifier diagnostic (fixture)" >&2
for a in "$@"; do
  case "$a" in
    mt) continue ;;
    *) jq -n -c --argjson t "$a" '{task_number: $t, group: "plan", reason: "fixture"}' ;;
  esac
done
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"

cat > "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh" <<'EOF'
#!/usr/bin/env bash
echo "[admit] simulated admission diagnostic (fixture)" >&2
for a in "$@"; do
  case "$a" in
    --*) prev="$a"; continue ;;
    *) if [ "${prev:-}" = "--invocation-count" ] || [ "${prev:-}" = "--session-id" ] || [ "${prev:-}" = "--phase-map" ]; then prev=""; continue; fi
       jq -n -c --argjson t "$a" '{task_number: $t, decision: "admit", reason: "fixture"}' ;;
  esac
done
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1501, "project_name": "g15_chatty_collaborators", "task_type": "general", "status": "not_started", "description": "collaborators write to stderr; stdout must stay pure JSON", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs

run_sut --session g15_sess -- 1501

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 15: SUT exits 0 with chatty collaborators"
else
  common_test_fail "Group 15: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

if echo "$LAST_STDOUT" | jq -e . >/dev/null 2>&1; then
  common_test_pass "Group 15: stdout parses as JSON despite collaborator stderr on all four call sites"
else
  common_test_fail "Group 15: stdout is not parseable JSON -- stderr leaked into the payload: '$LAST_STDOUT'"
fi

g15_dispatch_file=$(jqf '.dispatch[0].dispatch_file')
if [ "$g15_dispatch_file" = "$WORKDIR/fake-dispatch/1501-plan.md" ]; then
  common_test_pass "Group 15: dispatch_file parsed correctly from the stub payload (not corrupted by stderr)"
else
  common_test_fail "Group 15: expected $WORKDIR/fake-dispatch/1501-plan.md, got '$g15_dispatch_file'"
fi

g15_missing=""
for marker in "[lit:auto] simulated resolver rationale" "[triage] simulated classifier diagnostic" "[admit] simulated admission diagnostic"; do
  echo "$LAST_STDERR" | grep -qF "$marker" || g15_missing="${g15_missing}${marker}; "
done
if [ -z "$g15_missing" ]; then
  common_test_pass "Group 15: all three collaborator diagnostics forwarded to stderr (nothing swallowed)"
else
  common_test_fail "Group 15: diagnostics missing from stderr: $g15_missing"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 16: entry-point fd-3 emit discipline (the structural remedy, distinct from Group 15's
# ingest-direction net). skill_preflight_update's underlying `update-task-status.sh preflight`
# call is invoked directly -- NOT through run_capture_stdout, since its own stdout was never a
# JSON/NDJSON payload this script parses -- and after this phase's `exec 3>&1 1>&2` entry-point
# redirect it carries no per-call-site `>&2` guard of its own any more (the prior stopgap was
# removed as redundant). Before that redirect existed, this exact call site was a real source of
# stdout contamination this phase fixes structurally. This stub reproduces that contamination --
# with NO `>&2` of its own, exactly like the pre-fix real script -- and asserts the entry-point
# redirect alone still keeps the emitted plan JSON pure.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 16: entry-point fd-3 redirect keeps plan JSON pure against an uncaptured, chatty collaborator"

# Real Identity-bearing file (see Group 4/5's stub comment for why). Unquoted heredoc so
# $WORKDIR expands into a real, writable path at write time.
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"

cat > "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh" <<'EOF'
#!/usr/bin/env bash
for a in "$@"; do
  case "$a" in
    mt) continue ;;
    *) jq -n -c --argjson t "$a" '{task_number: $t, group: "plan", reason: "fixture"}' ;;
  esac
done
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"

cat > "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh" <<'EOF'
#!/usr/bin/env bash
for a in "$@"; do
  case "$a" in
    --*) prev="$a"; continue ;;
    *) if [ "${prev:-}" = "--invocation-count" ] || [ "${prev:-}" = "--session-id" ] || [ "${prev:-}" = "--phase-map" ]; then prev=""; continue; fi
       jq -n -c --argjson t "$a" '{task_number: $t, decision: "admit", reason: "fixture"}' ;;
  esac
done
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"

cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
# Reproduces the historical stdout contamination this phase fixes structurally: deliberately no
# `>&2` guard here, matching the real script's own confirmation echo before the fix landed (and
# before the per-call-site `>&2` stopgap that has since been removed as redundant).
echo "OK: candidate #$2 state.json already at '$3' (no-op); plan/phase updates re-applied"
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1601, "project_name": "g16_chatty_preflight", "task_type": "general", "status": "not_started", "description": "uncaptured collaborator writes chatty prose to stdout; entry-point redirect must still keep plan JSON pure", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs

run_sut --session g16_sess -- 1601

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 16: SUT exits 0 despite the chatty, uncaptured collaborator"
else
  common_test_fail "Group 16: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

if echo "$LAST_STDOUT" | jq -e . >/dev/null 2>&1; then
  common_test_pass "Group 16: stdout parses as a single JSON object"
else
  common_test_fail "Group 16: stdout is not parseable JSON -- '$LAST_STDOUT'"
fi

g16_lines=$(printf '%s\n' "$LAST_STDOUT" | grep -c . || true)
if [ "$g16_lines" -eq 1 ]; then
  common_test_pass "Group 16: stdout is exactly one line (no prose preamble)"
else
  common_test_fail "Group 16: expected exactly 1 stdout line, got $g16_lines: '$LAST_STDOUT'"
fi

g16_dispatch_file=$(jqf '.dispatch[0].dispatch_file')
if [ "$g16_dispatch_file" = "$WORKDIR/fake-dispatch/1601-plan.md" ]; then
  common_test_pass "Group 16: .dispatch[0] intact and correctly parsed"
else
  common_test_fail "Group 16: expected $WORKDIR/fake-dispatch/1601-plan.md, got '$g16_dispatch_file'"
fi

if echo "$LAST_STDERR" | grep -qF "OK: candidate #1601 state.json already at 'plan'"; then
  common_test_pass "Group 16: the chatty collaborator's prose landed on stderr, not the data channel"
else
  common_test_fail "Group 16: expected the collaborator's prose on stderr; got: '$LAST_STDERR'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 17: --session optionality is dry-run-only. Reconciles commands/orchestrate.md's dry-run
# short-circuit (now a single unconditional invocation) with the script's own flag validation:
# --dry-run with no --session synthesizes an internal, never-persisted identity and still emits
# parseable plan JSON; live mode with no --session is unchanged (still exits 2).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 17: --session is optional under --dry-run, still required in live mode"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1701, "project_name": "g17_no_session", "task_type": "general", "status": "not_started", "description": "--session optionality under --dry-run", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs

run_sut --dry-run -- 1701

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 17: --dry-run with no --session exits 0"
else
  common_test_fail "Group 17: --dry-run with no --session exited $LAST_EXIT ($LAST_STDERR)"
fi

if echo "$LAST_STDOUT" | jq -e . >/dev/null 2>&1; then
  common_test_pass "Group 17: --dry-run with no --session still prints parseable plan JSON on stdout"
else
  common_test_fail "Group 17: --dry-run with no --session did not print parseable JSON: '$LAST_STDOUT'"
fi

run_sut -- 1701

if [ "$LAST_EXIT" -eq 2 ]; then
  common_test_pass "Group 17: live mode with no --session still exits 2"
else
  common_test_fail "Group 17: live mode with no --session exited $LAST_EXIT (expected 2); stderr: '$LAST_STDERR'"
fi

if echo "$LAST_STDERR" | grep -qF -- "--session is required"; then
  common_test_pass "Group 17: live mode's no-session error message is preserved"
else
  common_test_fail "Group 17: expected a '--session is required' message on stderr; got: '$LAST_STDERR'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 18: in-session plan cache -- a composition that dispatched, re-run with nothing consumed
# since, replays verbatim and charges nothing; once the cache is invalidated (simulating a real
# postflight), the next run recomputes and charges normally.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 18: in-session plan cache replay charges nothing; post-invalidation recompute charges normally"

# Real Identity-bearing file (see Group 4/5's stub comment for why). Unquoted heredoc so
# $WORKDIR expands into a real, writable path at write time. Also embeds a per-call nonce
# (PID + nanosecond timestamp) OUTSIDE the two lines cycle_plan_dispatch_hash's normalizer
# strips -- this group's own run 1 and run 3 are both GENUINE, independently-charged
# compositions for the identical candidate/phase with nothing else to vary (unlike real
# production, where territory/focus/model naturally differ call to call), so without this the
# post-D2-realistic stub would make them hash byte-identical and trip Fix 2's unrelated
# identical-dispatch streak guard -- a false collision this group's own scope (in-session
# plan_cache, confirmed unaffected by this task) must not be entangled with.
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
nonce="\$\$-\$(date +%s%N)"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; echo "- call_nonce: \${nonce}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1801, "project_name": "g18_plan_cache", "task_type": "general", "status": "not_started", "description": "in-session plan cache replay/invalidation", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
g18_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g18_sess.json"
rm -f "$g18_mt_state"

run_sut --session g18_sess -- 1801
g18_run1_stdout="$LAST_STDOUT"
g18_run1_dispatch_file=$(jqf '.dispatch[0].dispatch_file')

if [ "$LAST_EXIT" -eq 0 ] && [ "$g18_run1_dispatch_file" = "$WORKDIR/fake-dispatch/1801-plan.md" ]; then
  common_test_pass "Group 18: run 1 genuinely composes and dispatches"
else
  common_test_fail "Group 18: run 1 did not compose/dispatch as expected: $LAST_STDOUT"
fi

g18_cycle_counts_after_1=$(jq -r --arg t "1801" '.cycle_counts[$t] // 0' "$g18_mt_state" 2>/dev/null)
g18_dsc_after_1=$(jq -r '.dispatch_seq_counter // 0' "$g18_mt_state" 2>/dev/null)
if jq -e '.plan_cache != null and .plan_cache.dispatch_seq_counter == .dispatch_seq_counter' "$g18_mt_state" >/dev/null 2>&1; then
  common_test_pass "Group 18: run 1's composition wrote plan_cache keyed at the resulting dispatch_seq_counter"
else
  common_test_fail "Group 18: expected plan_cache written and keyed at the current dispatch_seq_counter after run 1"
fi

run_sut --session g18_sess -- 1801

if [ "$LAST_EXIT" -eq 0 ] && [ "$LAST_STDOUT" = "$g18_run1_stdout" ]; then
  common_test_pass "Group 18: run 2 (nothing consumed since run 1) replays byte-identical stdout"
else
  common_test_fail "Group 18: run 2 stdout differs from run 1 (expected a verbatim replay). run1: '$g18_run1_stdout' run2: '$LAST_STDOUT'"
fi
if echo "$LAST_STDERR" | grep -qF "PLAN CACHE REPLAY"; then
  common_test_pass "Group 18: run 2 logs the PLAN CACHE REPLAY notice on stderr"
else
  common_test_fail "Group 18: expected a PLAN CACHE REPLAY notice on stderr; got: '$LAST_STDERR'"
fi
g18_cycle_counts_after_2=$(jq -r --arg t "1801" '.cycle_counts[$t] // 0' "$g18_mt_state" 2>/dev/null)
if [ "$g18_cycle_counts_after_2" = "$g18_cycle_counts_after_1" ]; then
  common_test_pass "Group 18: run 2 leaves cycle_counts[1801] unchanged (no cycle charged for the replay)"
else
  common_test_fail "Group 18: expected cycle_counts unchanged after replay; before=$g18_cycle_counts_after_1 after=$g18_cycle_counts_after_2"
fi
g18_guard_file="$WORKDIR/specs/1801_g18_plan_cache/.orchestrator-loop-guard"
g18_guard_dsc_after_2=$(jq -r '.dispatch_seq_counter // 0' "$g18_guard_file" 2>/dev/null)
if [ "$g18_guard_dsc_after_2" = "$g18_dsc_after_1" ]; then
  common_test_pass "Group 18: the durable loop-guard file's dispatch_seq_counter is unchanged by the replay (no extra --flush-seq)"
else
  common_test_fail "Group 18: durable loop-guard dispatch_seq_counter ($g18_guard_dsc_after_2) diverged from the pre-replay in-memory value ($g18_dsc_after_1)"
fi
if [ "$(jq -r '.cycle_count // "absent"' "$g18_guard_file" 2>/dev/null)" = "absent" ]; then
  common_test_pass "Group 18: the durable loop-guard file's cycle_count is never written by this engine any more (per-run budget contract)"
else
  common_test_fail "Group 18: durable loop-guard cycle_count is unexpectedly present/written: $(cat "$g18_guard_file" 2>/dev/null)"
fi

# Simulate a postflight: clear plan_cache directly (mirrors orchestrate-cycle-postflight.sh's own
# unconditional `del(.plan_cache)` on any outcome), proving the plan WAS consumed.
jq 'del(.plan_cache)' "$g18_mt_state" > "${g18_mt_state}.tmp" && mv "${g18_mt_state}.tmp" "$g18_mt_state"

run_sut --session g18_sess -- 1801

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 18: run 3 (post-invalidation) exits 0"
else
  common_test_fail "Group 18: run 3 exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -qF "PLAN CACHE REPLAY"; then
  common_test_fail "Group 18: run 3 unexpectedly replayed from cache after invalidation"
else
  common_test_pass "Group 18: run 3 does not replay (cache was invalidated)"
fi
g18_cycle_counts_after_3=$(jq -r --arg t "1801" '.cycle_counts[$t] // 0' "$g18_mt_state" 2>/dev/null)
if [ "$g18_cycle_counts_after_3" -eq "$((g18_cycle_counts_after_1 + 1))" ]; then
  common_test_pass "Group 18: run 3 charges exactly one additional cycle after cache invalidation"
else
  common_test_fail "Group 18: expected cycle_counts[1801] to advance by exactly 1 after invalidation; before=$g18_cycle_counts_after_1 after=$g18_cycle_counts_after_3"
fi

# A composition that dispatches nothing must never write plan_cache at all.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1802, "project_name": "g18_no_dispatch", "task_type": "general", "status": "completed", "description": "terminal candidate; a no-dispatch composition must never cache", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
g18b_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g18b_sess.json"
rm -f "$g18b_mt_state"
run_sut --session g18b_sess -- 1802
if [ "$(jqf '.dispatch | length')" = "0" ]; then
  common_test_pass "Group 18: the no-dispatch fixture composition dispatches nothing (precondition for the next check)"
else
  common_test_fail "Group 18: expected 0 dispatched for the terminal-status fixture; got: $LAST_STDOUT"
fi
if [ ! -f "$g18b_mt_state" ] || jq -e '.plan_cache == null' "$g18b_mt_state" >/dev/null 2>&1; then
  common_test_pass "Group 18: a no-dispatch composition writes no plan_cache"
else
  common_test_fail "Group 18: a no-dispatch composition unexpectedly wrote plan_cache: $(cat "$g18b_mt_state" 2>/dev/null)"
fi

# ── Group 18 (continued) — Part B red-baseline: an aux-only composition (>=1 aux_dispatch row,
# zero dispatch rows) must never write plan_cache either. The write guard's current OR-disjunct
# (`out_dispatch_rows>0 || out_aux_dispatch_rows>0`) treats an aux-only cycle as "charged" and
# caches it keyed at the post-aux dispatch_seq_counter value -- but an aux dispatch structurally
# never reaches orchestrate-cycle-postflight.sh's sole `del(.plan_cache)` site, so that entry can
# never be cleared and becomes replayable indefinitely. Expect RED today (plan_cache IS written).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1803, "project_name": "g18c_aux_only", "task_type": "general", "status": "not_started", "description": "a dangling out-of-batch dependency blocks ordinary dispatch; an aux_pending-only cycle must not cache", "dependencies": [9999999], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
g18c_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g18c_sess.json"
rm -f "$g18c_mt_state"
jq -n --arg t "1803" '{aux_pending: {($t): {kind: "blocker-research", blocker_desc: "aux-only no-cache pin"}}}' \
  > "$g18c_mt_state"
run_sut --session g18c_sess -- 1803
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.aux_dispatch | length')" = "1" ]; then
  common_test_pass "Group 18: aux-only fixture composes zero dispatch rows and exactly one aux_dispatch row (precondition)"
else
  common_test_fail "Group 18: aux-only fixture precondition not met (stdout: $LAST_STDOUT)"
fi
if [ ! -f "$g18c_mt_state" ] || jq -e '.plan_cache == null' "$g18c_mt_state" >/dev/null 2>&1; then
  common_test_pass "Group 18: an aux-only composition (>=1 aux_dispatch row, zero dispatch rows) writes no plan_cache"
else
  common_test_fail "Group 18: an aux-only composition unexpectedly wrote plan_cache (Part B defect): $(cat "$g18c_mt_state" 2>/dev/null)"
fi

# ── Group 18 (continued) — Part B red-baseline: an invocation whose --force-phases value differs
# from the one the cached composition was built with must NOT replay that cache. Run 1 forces
# "research" on a task that would otherwise classify to implement, which dispatches and caches.
# Run 2, same session, same still-unchanged dispatch_seq_counter, but WITHOUT --force-phases (a
# differing canonical_force_phases_json: [] vs ["research"]) must recompute rather than replay --
# which correctly lands the task in forced_round_complete (blocked), not a second "research"
# dispatch. Expect RED today (the cache key is dispatch_seq_counter alone, so run 2 replays the
# run-1 plan verbatim regardless of the differing --force-phases value).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1805, "project_name": "g18d_force_mismatch", "task_type": "general", "status": "implementing", "description": "a differing --force-phases value must break a plan-cache replay", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/1805_g18d_force_mismatch"
g18d_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g18d_sess.json"
rm -f "$g18d_mt_state"

run_sut --session g18d_sess --force-phases research -- 1805
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch[0].phase')" = "research" ] && [ "$(jqf '.dispatch[0].force')" = "true" ]; then
  common_test_pass "Group 18: force-mismatch fixture run 1 (forced research) dispatches and caches (precondition)"
else
  common_test_fail "Group 18: force-mismatch fixture run 1 did not dispatch to research as expected (stdout: $LAST_STDOUT)"
fi

run_sut --session g18d_sess -- 1805
if echo "$LAST_STDERR" | grep -qF "PLAN CACHE REPLAY"; then
  common_test_fail "Group 18: run 2, invoked with a --force-phases value differing from run 1's, incorrectly replayed run 1's cached plan"
else
  common_test_pass "Group 18: run 2, invoked with a --force-phases value differing from run 1's, does not replay run 1's cached plan"
fi
if [ "$(jqf '.blocked | map(select(.task == 1805)) | length')" = "1" ] && [ "$(jqf '.dispatch | map(select(.task == 1805)) | length')" = "0" ]; then
  common_test_pass "Group 18: run 2 correctly recomputes (forced_round_complete -> blocked) instead of replaying run 1's research dispatch"
else
  common_test_fail "Group 18: run 2 did not recompute the correct forced_round_complete outcome (stdout: $LAST_STDOUT)"
fi

# ── Group 18 (continued) — non-regression pin: the no-charge replay benefit survives for a
# matching, NON-EMPTY --force-phases value across two runs (not just the no-flag case already
# pinned above). Expect GREEN today and after the Phase 3 fix.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1806, "project_name": "g18e_force_match", "task_type": "general", "status": "implementing", "description": "a matching --force-phases value across two runs still replays", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/1806_g18e_force_match"
g18e_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g18e_sess.json"
rm -f "$g18e_mt_state"

run_sut --session g18e_sess --force-phases research -- 1806
g18e_run1_stdout="$LAST_STDOUT"
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch[0].phase')" = "research" ]; then
  common_test_pass "Group 18: force-match fixture run 1 (forced research) dispatches and caches (precondition)"
else
  common_test_fail "Group 18: force-match fixture run 1 did not dispatch to research as expected (stdout: $LAST_STDOUT)"
fi

run_sut --session g18e_sess --force-phases research -- 1806
if [ "$LAST_EXIT" -eq 0 ] && [ "$LAST_STDOUT" = "$g18e_run1_stdout" ] && echo "$LAST_STDERR" | grep -qF "PLAN CACHE REPLAY"; then
  common_test_pass "Group 18: a repeated, matching non-empty --force-phases value still replays the cache verbatim (no-charge benefit preserved)"
else
  common_test_fail "Group 18: a repeated, matching --force-phases value unexpectedly failed to replay (stdout: '$LAST_STDOUT', stderr: '$LAST_STDERR')"
fi

# ── Group 18 (continued) — stdout shape: this script's stdout contract is a single-line JSON
# object in BOTH --dry-run and live mode, byte-shape unchanged by any of the Part B edits above.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1807, "project_name": "g18f_stdout_shape", "task_type": "general", "status": "researched", "description": "stdout single-line JSON shape, live and dry-run", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/1807_g18f_stdout_shape"
g18f_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g18f_sess.json"
rm -f "$g18f_mt_state"

run_sut --session g18f_sess --dry-run -- 1807
if [[ "$LAST_STDOUT" != *$'\n'* ]] && echo "$LAST_STDOUT" | jq -e 'type == "object"' >/dev/null 2>&1; then
  common_test_pass "Group 18: --dry-run stdout is exactly one line of a single JSON object"
else
  common_test_fail "Group 18: --dry-run stdout is not single-line JSON (stdout: '$LAST_STDOUT')"
fi

run_sut --session g18f_sess -- 1807
if [[ "$LAST_STDOUT" != *$'\n'* ]] && echo "$LAST_STDOUT" | jq -e 'type == "object"' >/dev/null 2>&1; then
  common_test_pass "Group 18: live-mode stdout is exactly one line of a single JSON object"
else
  common_test_fail "Group 18: live-mode stdout is not single-line JSON (stdout: '$LAST_STDOUT')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 19: durable cross-invocation pending_dispatch and dispatch_seq_counter ledgers (cycle_count
# itself is per-run now, never durable -- see Group 8). A FRESH session (a different session_id
# every time -- a genuinely new mt_state_file, so the in-session plan_cache from Group 18 never
# applies here, and in-session cycle_counts always starts at 0) against a durable guard file
# carrying a matching, file-present pending_dispatch does not charge an in-session cycle nor
# durably flush a new dispatch_seq_counter; a mismatch on phase, a missing dispatch file, or an
# absent pending_dispatch all charge normally (in-session cycle_counts advances by 1, and the
# durable dispatch_seq_counter -- seeded from the guard file and minted onward -- advances too).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 19: durable pending_dispatch ledger -- matched+file-present replays, else charges"

# The stub writes a REAL dispatch file at a real .dispatch/ path, with a byte-compatible
# `## Identity` / `- dispatch_seq: N` line (matching orchestrate-build-dispatch.sh's own Identity
# writer), by parsing its own `--seq` argument out of argv the same way the real script receives
# it from build_args. This lets Group 19 case 1 inspect the composed file's Identity block
# directly, instead of only ever reading state files -- the gap that let the seq-decided-after-
# compose defect ship green (see the comment above the four-leg assertions below).
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/specs/\${proj_num}_g19_pending/.dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${seq}.md"
{
  echo "## Identity"
  echo ""
  echo "- task_number: \${proj_num}"
  echo "- phase: \${phase}"
  echo "- dispatch_seq: \${seq}"
} > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1901, "project_name": "g19_pending", "task_type": "general", "status": "not_started", "description": "durable pending_dispatch ledger", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
g19_guard_file="$WORKDIR/specs/1901_g19_pending/.orchestrator-loop-guard"
g19_real_dispatch_file="$WORKDIR/specs/1901_g19_pending/plans/01_fixture.md"
mkdir -p "$WORKDIR/specs/1901_g19_pending/plans"
echo "fixture" > "$g19_real_dispatch_file"
mkdir -p "$WORKDIR/specs/1901_g19_pending"

# Case 1: matching pending_dispatch (phase=plan, forced=false), dispatch_file present on disk.
cat > "$g19_guard_file" <<EOF
{"dispatch_seq_counter": 3, "cycle_count": 2, "pending_dispatch": {"seq": 3, "phase": "plan", "forced": false, "dispatch_file": "${g19_real_dispatch_file}", "recorded_at": "2026-01-01T00:00:00Z"}}
EOF
run_sut --session g19_sess_case1 -- 1901
g19_case1_dispatch_file=$(jqf '.dispatch[0].dispatch_file')

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 19 case 1: SUT exits 0"
else
  common_test_fail "Group 19 case 1: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -qF "UNCONSUMED DISPATCH REPLAY"; then
  common_test_pass "Group 19 case 1: logs the UNCONSUMED DISPATCH REPLAY notice"
else
  common_test_fail "Group 19 case 1: expected the UNCONSUMED DISPATCH REPLAY notice; got: '$LAST_STDERR'"
fi
if [ "$(jq -r '.cycle_count' "$g19_guard_file" 2>/dev/null)" = "2" ]; then
  common_test_pass "Group 19 case 1: the durable guard file's cycle_count is unchanged (never written by this engine any more)"
else
  common_test_fail "Group 19 case 1: expected cycle_count unchanged at 2; got: $(jq -r '.cycle_count' "$g19_guard_file" 2>/dev/null)"
fi
# Argued correction, as implemented (ACCEPTANCE #7): this assertion is TRUE both BEFORE and
# AFTER the replay-hoist fix -- `--flush-seq` really is skipped on a replay in both versions, so
# the durable guard file's own counter was never where the leak lived. On its own, this
# assertion gave FALSE ASSURANCE that the replay path was handled correctly: a reviewer reading
# only this check would conclude the counter bookkeeping was sound, when in fact the EPHEMERAL
# in-memory `mt_json.dispatch_seq_counter` was silently bumped by an unconditional mint-then-
# discard every time (before the hoist) -- a value this assertion never reads, and which feeds
# both the composed dispatch file's own seq-derived filename and the NEXT invocation's durable
# re-seed (see `--seed`'s running-max logic near the top of `orchestrate-cycle-plan.sh`). This
# assertion is KEPT (it is still a true, necessary fact), not weakened or deleted; the new
# ephemeral-counter assertion a few lines below closes the sufficiency gap it always had.
if [ "$(jq -r '.dispatch_seq_counter' "$g19_guard_file" 2>/dev/null)" = "3" ]; then
  common_test_pass "Group 19 case 1: the durable guard file's dispatch_seq_counter is unchanged by a replay (no extra --flush-seq) -- necessary but, on its own, NOT sufficient: see the ephemeral-counter assertion below for the leak this one cannot see"
else
  common_test_fail "Group 19 case 1: expected durable dispatch_seq_counter unchanged at 3 after a replay; got: $(jq -r '.dispatch_seq_counter' "$g19_guard_file" 2>/dev/null)"
fi
g19_mt_state_1="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g19_sess_case1.json"
if [ "$(jq -r --arg t "1901" '.cycle_counts[$t] // 0' "$g19_mt_state_1" 2>/dev/null)" = "0" ]; then
  common_test_pass "Group 19 case 1: in-memory cycle_counts[1901] starts at 0 THIS run (per-run budget contract; NOT seeded from the durable cycle_count=2)"
else
  common_test_fail "Group 19 case 1: in-memory cycle_counts[1901] diverged from the per-run-zero-start contract: $(cat "$g19_mt_state_1" 2>/dev/null)"
fi
if [ "$(jq -r --arg t "1901" '.dispatch_seq[$t]' "$g19_mt_state_1" 2>/dev/null)" = "3" ]; then
  common_test_pass "Group 19 case 1: the recorded seq (3) is reused for dispatch_seq[1901], not a freshly minted one"
else
  common_test_fail "Group 19 case 1: expected dispatch_seq[1901]=3 (reused); got: $(jq -r --arg t "1901" '.dispatch_seq[$t]' "$g19_mt_state_1" 2>/dev/null)"
fi

# ─── Four-leg seq agreement (the composed dispatch file is read here, not only state files) ────
# Every Group 19 assertion above (and every assertion in this group before this task) reads only
# the durable guard file and the in-session multi-state file -- NEVER the composed dispatch file
# itself. That is precisely why a file-vs-state disagreement (the seq minted and burned into the
# dispatch file's own Identity block AFTER the replay branch had already decided to reuse a
# different, older seq in state) shipped green: nothing in this suite ever looked at the file.
# The four legs below are the ones a real downstream consumer actually checks: the dispatch
# file's own Identity block (Leg 1), state's dispatch_seq[$t] (Leg 2, already asserted above;
# repeated here as an explicit cross-check against Leg 1 so the two cannot drift silently), the
# handoff seq predicate orchestrate-cycle-postflight.sh applies before consuming a handoff (Leg
# 4), and orchestrate-recover-outcome.sh's own dispatch_seq check against a fabricated
# .return-meta.json (Leg 3). Legs 3/4 stand in for a literal state.json transition (D2 in the
# plan): update-task-status.sh is stubbed to a bare `exit 0` in this suite, so no transition can
# be observed directly here -- but postflight attempts no transition at all when recovery is
# declined (have_outcome=false), so Leg 3's recovered=true IS the mechanical precondition the
# observed incident actually failed on.
g19_case1_identity_seq=$(grep -m1 '^- dispatch_seq: ' "$g19_case1_dispatch_file" 2>/dev/null | sed 's/^- dispatch_seq: //')
if [ "$g19_case1_identity_seq" = "3" ]; then
  common_test_pass "Group 19 case 1: Leg 1 -- composed dispatch file's Identity dispatch_seq is 3 (the replayed seq, not a freshly minted one)"
else
  common_test_fail "Group 19 case 1: Leg 1 -- expected composed dispatch file Identity dispatch_seq=3; got '$g19_case1_identity_seq' from $g19_case1_dispatch_file"
fi
g19_case1_state_seq=$(jq -r --arg t "1901" '.dispatch_seq[$t]' "$g19_mt_state_1" 2>/dev/null)
if [ -n "$g19_case1_identity_seq" ] && [ "$g19_case1_identity_seq" = "$g19_case1_state_seq" ]; then
  common_test_pass "Group 19 case 1: Leg 1 and Leg 2 agree ($g19_case1_identity_seq) -- the composed file and mt_json.dispatch_seq[1901] cannot drift silently"
else
  common_test_fail "Group 19 case 1: Leg 1 ($g19_case1_identity_seq) and Leg 2 ($g19_case1_state_seq) disagree -- exactly the defect this task fixes"
fi

# Leg 3: fabricate a .return-meta.json whose dispatch_seq is read FROM the composed dispatch
# file (never from the state file -- that is what makes this non-vacuous), then invoke the REAL,
# unmodified orchestrate-recover-outcome.sh with the expected seq taken from
# mt_json.dispatch_seq[1901] (exactly what orchestrate-cycle-postflight.sh itself passes), and
# assert the real script recovers it.
g19_case1_meta="$WORKDIR/specs/1901_g19_pending/.return-meta.json"
jq -n -c --arg seq "$g19_case1_identity_seq" '{status: "planned", dispatch_seq: ($seq | tonumber)}' \
  > "$g19_case1_meta" 2>/dev/null
g19_case1_recover=$(bash "$WORKDIR/.claude/scripts/orchestrate-recover-outcome.sh" \
  "$WORKDIR/specs/1901_g19_pending" "$(date -u +%s)" "$g19_case1_state_seq" 2>/dev/null)
g19_case1_recovered=$(echo "$g19_case1_recover" | jq -r 'if has("recovered") then (.recovered | tostring) else "unknown" end' 2>/dev/null)
g19_case1_recover_reason=$(echo "$g19_case1_recover" | jq -r '.reason // "unknown"' 2>/dev/null)
if [ "$g19_case1_recovered" = "true" ] && [ "$g19_case1_recover_reason" != "META_DISPATCH_SEQ_MISMATCH" ]; then
  common_test_pass "Group 19 case 1: Leg 3 -- orchestrate-recover-outcome.sh recovers the fabricated .return-meta.json (recovered=true, reason=$g19_case1_recover_reason)"
else
  common_test_fail "Group 19 case 1: Leg 3 -- expected recovered=true and reason != META_DISPATCH_SEQ_MISMATCH; got recovered=$g19_case1_recovered reason=$g19_case1_recover_reason"
fi
rm -f "$g19_case1_meta"

# Leg 4: replicate orchestrate-cycle-postflight.sh's own handoff dispatch_seq equality predicate
# (handoff_dispatch_seq != expected_dispatch_seq -> treated as HANDOFF_STALE_OR_ABSENT, discarding
# an otherwise-valid handoff) inline, over a fabricated handoff seq likewise read from the
# composed file -- exactly what the observed incident's planner-agent did (it echoed the new seq
# from the dispatch file).
g19_case1_handoff_seq="$g19_case1_identity_seq"
if [ -n "$g19_case1_handoff_seq" ] && [ "$g19_case1_handoff_seq" = "$g19_case1_state_seq" ]; then
  common_test_pass "Group 19 case 1: Leg 4 -- handoff dispatch_seq ($g19_case1_handoff_seq) matches mt_json.dispatch_seq[1901] ($g19_case1_state_seq); postflight would CONSUME this handoff rather than discard it"
else
  common_test_fail "Group 19 case 1: Leg 4 -- handoff dispatch_seq ($g19_case1_handoff_seq) does not match mt_json.dispatch_seq[1901] ($g19_case1_state_seq); postflight would discard a valid handoff as HANDOFF_STALE_OR_ABSENT"
fi

# Ephemeral-counter assertion (DELIVERABLE 1b). The durable guard file's dispatch_seq_counter
# (asserted unchanged above) was NEVER the leak -- it really is left alone by a replay both
# before and after this task's fix, because --flush-seq is only ever called on the non-replay
# branch. The actual leak lives in the EPHEMERAL in-memory mt_json.dispatch_seq_counter: today it
# is bumped by the unconditional mint before the replay check ever runs, and the replay branch
# never reverts it -- so it is left at 4 (mint-then-discard) instead of 3 (the replayed seq),
# even though no new seq was genuinely consumed. This value feeds both this composed dispatch
# file's own seq-derived filename and the next invocation's own re-seed, so a leaked 4 here is
# exactly the mechanism that could let a LATER run re-mint and collide with a seq already used as
# a dispatch filename. See the revised comment on the durable-counter assertion above (and the
# plan's Decisions section) for why that older assertion alone gave false assurance.
g19_case1_ephemeral_dsc=$(jq -r '.dispatch_seq_counter // "absent"' "$g19_mt_state_1" 2>/dev/null)
if [ "$g19_case1_ephemeral_dsc" = "3" ]; then
  common_test_pass "Group 19 case 1: ephemeral mt_json.dispatch_seq_counter stays at 3 (the replayed seq) after a replay, not bumped to 4 by a mint-then-discard"
else
  common_test_fail "Group 19 case 1: expected ephemeral mt_json.dispatch_seq_counter=3 after a replay; got '$g19_case1_ephemeral_dsc'"
fi

# Case 2: phase mismatch (pending_dispatch recorded for "research", candidate actually dispatches
# "plan") -- must NOT replay; charges normally.
cat > "$g19_guard_file" <<EOF
{"dispatch_seq_counter": 3, "cycle_count": 2, "pending_dispatch": {"seq": 3, "phase": "research", "forced": false, "dispatch_file": "${g19_real_dispatch_file}", "recorded_at": "2026-01-01T00:00:00Z"}}
EOF
reset_lock_dirs
run_sut --session g19_sess_case2 -- 1901
if echo "$LAST_STDERR" | grep -qF "UNCONSUMED DISPATCH REPLAY"; then
  common_test_fail "Group 19 case 2: unexpectedly replayed despite a phase mismatch"
else
  common_test_pass "Group 19 case 2: a phase mismatch does not replay"
fi
g19_mt_state_2="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g19_sess_case2.json"
if [ "$(jq -r --arg t "1901" '.cycle_counts[$t] // 0' "$g19_mt_state_2" 2>/dev/null)" = "1" ]; then
  common_test_pass "Group 19 case 2: in-session cycle_counts[1901] charges normally (0 -> 1) on a phase mismatch"
else
  common_test_fail "Group 19 case 2: expected in-session cycle_counts[1901]=1 after a genuine charge; got: $(cat "$g19_mt_state_2" 2>/dev/null)"
fi
if [ "$(jq -r '.dispatch_seq_counter' "$g19_guard_file" 2>/dev/null)" = "4" ]; then
  common_test_pass "Group 19 case 2: the durable guard's dispatch_seq_counter durably advances (3 -> 4) on a genuine charge"
else
  common_test_fail "Group 19 case 2: expected durable dispatch_seq_counter=4 after a genuine charge; got: $(jq -r '.dispatch_seq_counter' "$g19_guard_file" 2>/dev/null)"
fi
if [ "$(jq -r '.cycle_count // "absent"' "$g19_guard_file" 2>/dev/null)" = "2" ]; then
  common_test_pass "Group 19 case 2: the durable guard's cycle_count stays untouched (never written by this engine any more)"
else
  common_test_fail "Group 19 case 2: durable cycle_count unexpectedly changed: $(jq -r '.cycle_count // "absent"' "$g19_guard_file" 2>/dev/null)"
fi

# Case 3: matching phase/forced, but the recorded dispatch_file no longer exists on disk -- must
# NOT replay (no proof of non-consumption); charges normally.
cat > "$g19_guard_file" <<EOF
{"dispatch_seq_counter": 3, "cycle_count": 2, "pending_dispatch": {"seq": 3, "phase": "plan", "forced": false, "dispatch_file": "${WORKDIR}/specs/1901_g19_pending/plans/99_never-existed.md", "recorded_at": "2026-01-01T00:00:00Z"}}
EOF
reset_lock_dirs
run_sut --session g19_sess_case3 -- 1901
if echo "$LAST_STDERR" | grep -qF "UNCONSUMED DISPATCH REPLAY"; then
  common_test_fail "Group 19 case 3: unexpectedly replayed despite a missing dispatch_file"
else
  common_test_pass "Group 19 case 3: a missing dispatch_file does not replay"
fi
g19_mt_state_3="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g19_sess_case3.json"
if [ "$(jq -r --arg t "1901" '.cycle_counts[$t] // 0' "$g19_mt_state_3" 2>/dev/null)" = "1" ]; then
  common_test_pass "Group 19 case 3: in-session cycle_counts[1901] charges normally (0 -> 1) when the dispatch_file is missing"
else
  common_test_fail "Group 19 case 3: expected in-session cycle_counts[1901]=1 after a genuine charge; got: $(cat "$g19_mt_state_3" 2>/dev/null)"
fi
if [ "$(jq -r '.dispatch_seq_counter' "$g19_guard_file" 2>/dev/null)" = "4" ]; then
  common_test_pass "Group 19 case 3: the durable guard's dispatch_seq_counter durably advances (3 -> 4) on a genuine charge"
else
  common_test_fail "Group 19 case 3: expected durable dispatch_seq_counter=4 after a genuine charge; got: $(jq -r '.dispatch_seq_counter' "$g19_guard_file" 2>/dev/null)"
fi

# Case 4: no pending_dispatch recorded at all (the ordinary case) -- charges normally, and
# records a fresh pending_dispatch for the NEXT invocation to potentially replay.
cat > "$g19_guard_file" <<EOF
{"dispatch_seq_counter": 3, "cycle_count": 2}
EOF
reset_lock_dirs
run_sut --session g19_sess_case4 -- 1901
g19_mt_state_4="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g19_sess_case4.json"
if [ "$(jq -r --arg t "1901" '.cycle_counts[$t] // 0' "$g19_mt_state_4" 2>/dev/null)" = "1" ]; then
  common_test_pass "Group 19 case 4: no pending_dispatch charges normally in-session (0 -> 1)"
else
  common_test_fail "Group 19 case 4: expected in-session cycle_counts[1901]=1; got: $(cat "$g19_mt_state_4" 2>/dev/null)"
fi
if [ "$(jq -r '.cycle_count // "absent"' "$g19_guard_file" 2>/dev/null)" = "2" ]; then
  common_test_pass "Group 19 case 4: the durable guard's cycle_count stays untouched (never written by this engine any more)"
else
  common_test_fail "Group 19 case 4: durable cycle_count unexpectedly changed: $(jq -r '.cycle_count // "absent"' "$g19_guard_file" 2>/dev/null)"
fi

# Note: dispatch_seq_counter DOES durably cross invocations now (unlike cycle_count): this fresh
# session's own (a2) seeding peeks the durable guard's dispatch_seq_counter=3, takes max(0,3)=3,
# and section (i) mints 3+1=4 -- so the freshly recorded pending_dispatch's seq is 4, matching
# the durable dispatch_seq_counter this same charge flushes via --flush-seq (also 4).
if jq -e '.pending_dispatch.phase == "plan" and .pending_dispatch.seq == 4' "$g19_guard_file" >/dev/null 2>&1; then
  common_test_pass "Group 19 case 4: a fresh pending_dispatch is recorded (seq=4, phase=plan) for a future invocation"
else
  common_test_fail "Group 19 case 4: expected a fresh pending_dispatch to be recorded with seq=4; got: $(cat "$g19_guard_file" 2>/dev/null)"
fi
if [ "$(jq -r '.dispatch_seq_counter' "$g19_guard_file" 2>/dev/null)" = "4" ]; then
  common_test_pass "Group 19 case 4: the durable guard's dispatch_seq_counter durably advances (3 -> 4)"
else
  common_test_fail "Group 19 case 4: expected durable dispatch_seq_counter=4; got: $(jq -r '.dispatch_seq_counter' "$g19_guard_file" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 20: LIVE (non-degraded) classifier forwarding -- proves this script actually forwards
# --fast through to orchestrate-triage-classify.sh as --effort fast, as distinct from Group 13's
# degraded-fallback table merely having the branch hardcoded. Exercised through --dry-run against
# the REAL classifier. Groups 15/16 (upstream) overwrite BOTH orchestrate-triage-classify.sh and
# orchestrate-batch-admit.sh with always-"plan"/always-"admit" stubs and never restore them, so
# both are restored here first -- Group 13's own restore only covers the gap up to Group 14.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 20: live classifier forwarding (not_started research-first default, --fast escape hatch)"

cp "$CORE_DIR/orchestrate-triage-classify.sh" "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"
cp "$CORE_DIR/orchestrate-batch-admit.sh" "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh" "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2001, "project_name": "g20_not_started", "task_type": "general", "status": "not_started", "description": "fresh task, live-classifier research-first default check", "dependencies": [], "file_scope": []},
    {"project_number": 2002, "project_name": "g20_researched", "task_type": "general", "status": "researched", "description": "already researched, must never re-research", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
run_sut --session g20_sess --dry-run -- 2001 2002

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 20: SUT exits 0 (no --fast)"
else
  common_test_fail "Group 20: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

if [ "$(jqf '.dispatch | map(select(.task == 2001)) | .[0].phase')" = "research" ]; then
  common_test_pass "Group 20: live classifier routes not_started -> research with no --fast (research-first default)"
else
  common_test_fail "Group 20: expected not_started candidate #2001 to route to research, got: $(jqf '.dispatch | map(select(.task == 2001))')"
fi

if [ "$(jqf '.dispatch | map(select(.task == 2002)) | .[0].phase')" = "plan" ]; then
  common_test_pass "Group 20: live classifier keeps researched -> plan with no --fast (never re-researches)"
else
  common_test_fail "Group 20: expected researched candidate #2002 to route to plan, got: $(jqf '.dispatch | map(select(.task == 2002))')"
fi

reset_lock_dirs
run_sut --session g20_sess_fast --dry-run --fast -- 2001 2002

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 20 (--fast): SUT exits 0"
else
  common_test_fail "Group 20 (--fast): SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

if [ "$(jqf '.dispatch | map(select(.task == 2001)) | .[0].phase')" = "plan" ]; then
  common_test_pass "Group 20 (--fast): live classifier routes not_started -> plan (the pre-research-first escape hatch), proving --fast actually reaches --effort"
else
  common_test_fail "Group 20 (--fast): expected not_started candidate #2001 to route to plan, got: $(jqf '.dispatch | map(select(.task == 2001))')"
fi

if [ "$(jqf '.dispatch | map(select(.task == 2002)) | .[0].phase')" = "plan" ]; then
  common_test_pass "Group 20 (--fast): live classifier keeps researched -> plan under --fast too (never re-researches)"
else
  common_test_fail "Group 20 (--fast): expected researched candidate #2002 to route to plan, got: $(jqf '.dispatch | map(select(.task == 2002))')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 21: forced phase on terminal and archived tasks (task acceptance, Cases A-E)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 21: forced phase on terminal and archived tasks (Cases A-E)"

# Restore the REAL classify/admit collaborators -- a prior group (13/15/16) may have left a stub
# in place, same precaution Group 20 takes. Also install the REAL orchestrate-build-dispatch.sh,
# update-task-status.sh, state-write.sh, and generate-todo.sh (never stubbed anywhere in this
# file until now) plus lib/status-vocabulary.sh (update-task-status.sh's own VOCAB_LIB
# dependency, not previously needed by any earlier group) and lib/project-number-inuse.sh
# (state-write.sh now sources this unconditionally at startup, not only when `--allocate-into`
# is passed, so every copy of state-write.sh needs it present regardless of which flags this
# suite's own calls use) -- Case B needs the REAL
# orchestrate-build-dispatch.sh to actually resolve TASK_DIR via task_lookup_dir, and Case D
# needs the REAL update-task-status.sh (not Groups 4/5's stub) so the preflight clamp exercises
# real map_status()/state.json read-modify-write, per this phase's own verification requirement.
cp "$CORE_DIR/orchestrate-triage-classify.sh" "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"
cp "$CORE_DIR/orchestrate-batch-admit.sh" "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
cp "$CORE_DIR/state-write.sh" "$WORKDIR/.claude/scripts/state-write.sh"
cp "$CORE_DIR/lib/project-number-inuse.sh" "$WORKDIR/.claude/scripts/lib/project-number-inuse.sh"
# route-verdict-vocabulary.sh is a BRAND-NEW library a later authoring task added:
# update-task-status.sh now sources it unconditionally at startup (not only when
# --route-verdict is passed), so every real copy of update-task-status.sh in this file needs
# it present, or that script fails closed with its "shared library not found" exit 5.
cp "$CORE_DIR/lib/route-verdict-vocabulary.sh" "$WORKDIR/.claude/scripts/lib/route-verdict-vocabulary.sh"
cp "$CORE_DIR/generate-todo.sh" "$WORKDIR/.claude/scripts/generate-todo.sh"
# Transitive collaborators of the two REAL scripts copied just above. Omitting them does not fail
# loudly at copy time -- the sandbox simply lacks them, and the first real invocation dies with a
# 127 that surfaces as an unrelated assertion mismatch much later: generate-todo.sh calls
# generate-task-order.sh (its own Task Order section), and update-task-status.sh calls
# update-plan-status.sh. This is the same hardcoded-copy-list gap that known-failures.txt's header
# records as having produced three earlier phantom "failures" via a missing
# lib/return-meta-status-vocabulary.sh -- not a product defect in either case.
cp "$CORE_DIR/generate-task-order.sh" "$WORKDIR/.claude/scripts/generate-task-order.sh"
cp "$CORE_DIR/update-plan-status.sh" "$WORKDIR/.claude/scripts/update-plan-status.sh"
cp "$CORE_DIR/lib/status-vocabulary.sh" "$WORKDIR/.claude/scripts/lib/status-vocabulary.sh"
chmod +x "$WORKDIR"/.claude/scripts/*.sh

# ── Case A: active terminal, forced -- must dispatch, must NOT stop at all_terminal ─────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2101, "project_name": "g21a_active_completed", "task_type": "general", "status": "completed", "description": "active terminal task, forced research", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g21a.json"
run_sut --session g21a --dry-run --force-phases research -- 2101
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case A: SUT exits 0"
else
  common_test_fail "Case A: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 2101 and .phase == "research" and .force == true)) | length')" = "1" ]; then
  common_test_pass "Case A: active-terminal candidate #2101 dispatches with phase=research, force=true"
else
  common_test_fail "Case A: candidate #2101 did not dispatch as forced research (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.stop')" = "null" ]; then
  common_test_pass "Case A: does NOT stop with all_terminal (the forced-phase exemption keeps all_done false)"
else
  common_test_fail "Case A: unexpectedly stopped: $(jqf '.stop')"
fi

# ── Case B: archived terminal, forced -- dispatches into specs/archive/{NNN}_{slug}/ ────────────
mkdir -p "$WORKDIR/specs/archive"
cat > "$WORKDIR/specs/archive/state.json" <<'EOF'
{
  "completed_projects": [
    {"project_number": 2102, "project_name": "g21b_archived_completed", "status": "completed", "next_artifact_number": 2}
  ]
}
EOF
write_state <<'EOF'
{
  "active_projects": []
}
EOF
rm -rf "$WORKDIR/specs/archive/2102_g21b_archived_completed"
mkdir -p "$WORKDIR/specs/archive/2102_g21b_archived_completed/reports"
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g21b.json"
run_sut --session g21b --force-phases research -- 2102
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case B: SUT exits 0 (LIVE)"
else
  common_test_fail "Case B: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
b_dispatch_file=$(jqf '.dispatch | map(select(.task == 2102)) | .[0].dispatch_file // ""')
if [[ "$b_dispatch_file" == *"/specs/archive/2102_g21b_archived_completed/"* ]]; then
  common_test_pass "Case B: archived-terminal candidate #2102's dispatch_file lands under specs/archive/ (got: $b_dispatch_file)"
else
  common_test_fail "Case B: expected dispatch_file under specs/archive/2102_g21b_archived_completed/, got: '$b_dispatch_file' (stdout: $LAST_STDOUT, stderr: $LAST_STDERR)"
fi
if [ -n "$b_dispatch_file" ] && [ -f "$b_dispatch_file" ]; then
  common_test_pass "Case B: the dispatch file was actually written to disk"
else
  common_test_fail "Case B: dispatch file '$b_dispatch_file' does not exist on disk"
fi
b_status_after=$(jq -r '.completed_projects[] | select(.project_number == 2102) | .status' "$WORKDIR/specs/archive/state.json")
if [ "$b_status_after" = "completed" ]; then
  common_test_pass "Case B: archive/state.json status is untouched (still completed; the archive read is read-only)"
else
  common_test_fail "Case B: archive/state.json status unexpectedly changed to '$b_status_after'"
fi

# ── Case C: unforced terminal -- must still stop at all_terminal, zero dispatch rows ────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2103, "project_name": "g21c_unforced_terminal", "task_type": "general", "status": "completed", "description": "unforced terminal must still stop", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g21c.json"
run_sut --session g21c --dry-run -- 2103
if [ "$(jqf '.stop.reason')" = "all_terminal" ]; then
  common_test_pass "Case C: unforced terminal candidate #2103 stops with all_terminal (Non-Goal regression guard)"
else
  common_test_fail "Case C: expected stop_reason all_terminal, got: $(jqf '.stop') (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | length')" = "0" ]; then
  common_test_pass "Case C: zero dispatch rows for the unforced terminal candidate"
else
  common_test_fail "Case C: expected zero dispatch rows, got: $LAST_STDOUT"
fi

# ── Case D: LIVE no-regression -- REAL update-task-status.sh, status stays completed ────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2105, "project_name": "g21d_live_no_regression", "task_type": "general", "status": "completed", "description": "live forced research round must not regress status", "dependencies": [], "file_scope": [], "next_artifact_number": 2}
  ]
}
EOF
rm -rf "$WORKDIR/specs/2105_g21d_live_no_regression"
mkdir -p "$WORKDIR/specs/2105_g21d_live_no_regression/reports"
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g21d.json"
d_status_before=$(jq -r '.active_projects[] | select(.project_number == 2105) | .status' "$WORKDIR/specs/state.json")
run_sut --session g21d --force-phases research -- 2105
d_status_after=$(jq -r '.active_projects[] | select(.project_number == 2105) | .status' "$WORKDIR/specs/state.json")
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case D: LIVE forced round exits 0"
else
  common_test_fail "Case D: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ "$d_status_before" = "completed" ] && [ "$d_status_after" = "completed" ]; then
  common_test_pass "Case D: state.json status is 'completed' both before and after the LIVE forced round (no regression)"
else
  common_test_fail "Case D: status regressed -- before='$d_status_before' after='$d_status_after' (stderr: $LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -q '\[monotonic-max\]'; then
  common_test_pass "Case D: the preflight clamp actually fired (named [monotonic-max] notice present on stderr)"
else
  common_test_fail "Case D: expected a [monotonic-max] clamp notice on stderr; got: $LAST_STDERR"
fi
if [ "$(jqf '.dispatch | map(select(.task == 2105)) | length')" = "1" ]; then
  common_test_pass "Case D: candidate #2105 still dispatches despite the clamp skipping the status write"
else
  common_test_fail "Case D: candidate #2105 did not dispatch (stdout: $LAST_STDOUT)"
fi

# ── Case E: --force-phases implement on a completed task dispatches (Decision (c)) -- WITH a
# plan artifact present (Phase 5's artifact-based admission rule requires one for implement;
# a terminal status alone is not enough, matching the same rule Group 23 tests in full below).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2104, "project_name": "g21e_forced_implement", "task_type": "general", "status": "completed", "description": "forced implement on completed task", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/2104_g21e_forced_implement"
mkdir -p "$WORKDIR/specs/2104_g21e_forced_implement/plans"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/2104_g21e_forced_implement/plans/01_fixture-plan.md"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g21e.json"
run_sut --session g21e --dry-run --force-phases implement -- 2104
if [ "$(jqf '.dispatch | map(select(.task == 2104 and .phase == "implement" and .force == true)) | length')" = "1" ]; then
  common_test_pass "Case E: --force-phases implement on a completed task WITH a plan dispatches with phase=implement, force=true"
else
  common_test_fail "Case E: candidate #2104 did not dispatch as forced implement (stdout: $LAST_STDOUT)"
fi

# ── Regression guard: Group 10 Case I's failed_tasks-driven all_terminal fixture must remain
# untouched by this group's changes (it is re-run implicitly by being earlier in this same file;
# nothing here re-executes it -- this comment simply records that the assertion was NOT modified
# to accommodate the forced-phase exemption predicate, matching the Verification note above). ────

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 22: --focus threading (Phase 1 of the focus/forced-phase/cycle-budget task) -- the user's
# own free-form --focus text reaches the LIVE dispatch file's "User focus:" block, composed with
# any task-level research_questions without either silently replacing the other, and surfaced
# under --dry-run before any live run. Reuses Group 21's already-installed REAL
# orchestrate-build-dispatch.sh/update-task-status.sh/state-write.sh/generate-todo.sh (no stub
# involvement here -- the whole point is the file actually written to disk). Fixture style
# borrowed from Group 14 (research_questions wiring) and Group 21 Case D (real-collaborator LIVE
# forced round).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 22: --focus threading into the live dispatch file's User focus: block"

# ── Case A: --focus alone (no research_questions) -- forced research dispatch ───────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2201, "project_name": "g22a_focus_only", "task_type": "meta", "status": "not_started", "description": "focus text alone, no research_questions", "dependencies": [], "file_scope": []}
  ]
}
EOF
rm -rf "$WORKDIR/specs/2201_g22a_focus_only"
mkdir -p "$WORKDIR/specs/2201_g22a_focus_only/reports"
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g22a.json"
run_sut --session g22a --force-phases research --focus "Q1? Q2?" -- 2201
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 22 Case A: SUT exits 0"
else
  common_test_fail "Group 22 Case A: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
g22a_dispatch_file=$(jqf '.dispatch | map(select(.task == 2201)) | .[0].dispatch_file // ""')
if [ -n "$g22a_dispatch_file" ] && [ -f "$g22a_dispatch_file" ] && \
   grep -qF "User focus: From the user: Q1? Q2?" "$g22a_dispatch_file"; then
  common_test_pass "Group 22 Case A: dispatch file carries a User focus: block with the --focus text"
else
  common_test_fail "Group 22 Case A: expected 'User focus: From the user: Q1? Q2?' in '$g22a_dispatch_file' (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 2201)) | .[0].focus // ""')" = "From the user: Q1? Q2?" ]; then
  common_test_pass "Group 22 Case A: the composed .dispatch[].focus row field matches"
else
  common_test_fail "Group 22 Case A: unexpected .dispatch[].focus: $(jqf '.dispatch')"
fi

# ── Case B: --focus AND research_questions both present -- both labelled segments appear ───────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2202, "project_name": "g22b_focus_and_rq", "task_type": "meta", "status": "researching", "description": "focus text plus research_questions", "dependencies": [], "file_scope": [], "research_questions": ["Does X exist?", "Is Y true?"]}
  ]
}
EOF
rm -rf "$WORKDIR/specs/2202_g22b_focus_and_rq"
mkdir -p "$WORKDIR/specs/2202_g22b_focus_and_rq/reports"
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g22b.json"
run_sut --session g22b --force-phases research --focus "Extra context here" -- 2202
g22b_dispatch_file=$(jqf '.dispatch | map(select(.task == 2202)) | .[0].dispatch_file // ""')
if [ -n "$g22b_dispatch_file" ] && [ -f "$g22b_dispatch_file" ] && \
   grep -qF "From the user: Extra context here" "$g22b_dispatch_file" && \
   grep -qF "Research questions: Does X exist?; Is Y true?" "$g22b_dispatch_file"; then
  common_test_pass "Group 22 Case B: dispatch file carries BOTH labelled segments; neither replaced the other"
else
  common_test_fail "Group 22 Case B: expected both labelled segments in '$g22b_dispatch_file' (stdout: $LAST_STDOUT)"
fi

# ── Case C: no --focus, research_questions present -- byte-for-byte identical to Group 14's
#    pre-existing (bare, unlabelled) output; this is the Non-Goal regression guard ──────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2203, "project_name": "g22c_rq_only_no_focus", "task_type": "meta", "status": "researching", "description": "research_questions only, no user focus text", "dependencies": [], "file_scope": [], "research_questions": ["Only RQ present"]}
  ]
}
EOF
rm -rf "$WORKDIR/specs/2203_g22c_rq_only_no_focus"
mkdir -p "$WORKDIR/specs/2203_g22c_rq_only_no_focus/reports"
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g22c.json"
run_sut --session g22c --force-phases research -- 2203
g22c_dispatch_file=$(jqf '.dispatch | map(select(.task == 2203)) | .[0].dispatch_file // ""')
if [ -n "$g22c_dispatch_file" ] && [ -f "$g22c_dispatch_file" ] && \
   grep -qxF "User focus: Only RQ present" "$g22c_dispatch_file"; then
  common_test_pass "Group 22 Case C: no --focus -> bare research_questions line, no label (byte-for-byte unchanged)"
else
  common_test_fail "Group 22 Case C: expected exact line 'User focus: Only RQ present' with no label in '$g22c_dispatch_file' (stdout: $LAST_STDOUT)"
fi
if ! grep -qF "From the user:" "$g22c_dispatch_file" 2>/dev/null && ! grep -qF "Research questions:" "$g22c_dispatch_file" 2>/dev/null; then
  common_test_pass "Group 22 Case C: neither label string appears anywhere in the dispatch file"
else
  common_test_fail "Group 22 Case C: an unexpected label string leaked into the dispatch file"
fi

# ── Case D: a --focus value containing spaces AND an embedded double quote survives intact ──────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2204, "project_name": "g22d_focus_quotes_spaces", "task_type": "meta", "status": "not_started", "description": "focus text with spaces and an embedded double quote", "dependencies": [], "file_scope": []}
  ]
}
EOF
rm -rf "$WORKDIR/specs/2204_g22d_focus_quotes_spaces"
mkdir -p "$WORKDIR/specs/2204_g22d_focus_quotes_spaces/reports"
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g22d.json"
run_sut --session g22d --force-phases research --focus 'has "quoted" words and spaces' -- 2204
g22d_dispatch_file=$(jqf '.dispatch | map(select(.task == 2204)) | .[0].dispatch_file // ""')
if [ -n "$g22d_dispatch_file" ] && [ -f "$g22d_dispatch_file" ] && \
   grep -qF 'User focus: From the user: has "quoted" words and spaces' "$g22d_dispatch_file"; then
  common_test_pass "Group 22 Case D: a focus value with spaces and an embedded double quote survives intact"
else
  common_test_fail "Group 22 Case D: expected the quoted/spaced focus text intact in '$g22d_dispatch_file' (stdout: $LAST_STDOUT)"
fi

# ── Case E: --dry-run with --focus surfaces a non-empty .dispatch[].focus before any live run ───
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2205, "project_name": "g22e_dry_run_focus", "task_type": "meta", "status": "not_started", "description": "dry-run focus surfacing", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g22e.json"
run_sut --session g22e --dry-run --force-phases research --focus "dry run focus text" -- 2205
if [ "$(jqf '.dispatch | map(select(.task == 2205)) | .[0].focus // ""')" = "From the user: dry run focus text" ]; then
  common_test_pass "Group 22 Case E: --dry-run emits a non-empty .dispatch[].focus carrying the --focus text"
else
  common_test_fail "Group 22 Case E: expected a non-empty .dispatch[].focus under --dry-run, got: $(jqf '.dispatch')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 23: Phase 5 -- artifact-based admission for forced plan and implement. One admission
# rule, keyed on artifacts alone: implement admitted only when plans/*.md exists (else blocked,
# "no plan artifact; run --plan first"); plan always admitted (reviser-agent when a plan exists,
# planner-agent otherwise). All cases forced (--force-phases), at ordinary AND terminal status,
# proving the rule is artifact-keyed, never status-keyed. Reuses Group 21's already-installed
# REAL orchestrate-build-dispatch.sh/update-task-status.sh/state-write.sh (LIVE dispatch actually
# writes files and reads reviser-agent.md's own field names).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 23: artifact-based admission for forced plan and implement"

# ── Case A: --implement on a RESEARCHED task WITH a plan dispatches implement ───────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2301, "project_name": "g23a_implement_with_plan", "task_type": "general", "status": "researched", "description": "forced implement, plan present", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/2301_g23a_implement_with_plan"
mkdir -p "$WORKDIR/specs/2301_g23a_implement_with_plan/plans"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/2301_g23a_implement_with_plan/plans/01_fixture-plan.md"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g23a.json"
run_sut --session g23a --force-phases implement -- 2301
if [ "$(jqf '.dispatch | map(select(.task == 2301 and .phase == "implement" and .force == true)) | length')" = "1" ]; then
  common_test_pass "Group 23 Case A: --implement on a RESEARCHED task WITH a plan dispatches implement"
else
  common_test_fail "Group 23 Case A: expected a forced implement dispatch for candidate #2301, got: $LAST_STDOUT"
fi

# ── Case B: --implement on a task with NO plan yields exactly one blocked[] row; no dispatch
# file, lock, or status write ────────────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2302, "project_name": "g23b_implement_no_plan", "task_type": "general", "status": "researched", "description": "forced implement, no plan present", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/2302_g23b_implement_no_plan"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g23b.json"
g23b_status_before=$(jq -r '.active_projects[] | select(.project_number == 2302) | .status' "$STATE_FILE")
run_sut --session g23b --force-phases implement -- 2302
g23b_status_after=$(jq -r '.active_projects[] | select(.project_number == 2302) | .status' "$STATE_FILE")
if [ "$(jqf '.blocked | map(select(.task == 2302 and (.reason == "no plan artifact; run --plan first"))) | length')" = "1" ]; then
  common_test_pass "Group 23 Case B: --implement with no plan yields exactly one blocked[] row with the named reason"
else
  common_test_fail "Group 23 Case B: expected the no-plan blocked[] row, got: $LAST_STDOUT"
fi
if [ "$(jqf '.dispatch | map(select(.task == 2302)) | length')" = "0" ]; then
  common_test_pass "Group 23 Case B: no dispatch row for candidate #2302"
else
  common_test_fail "Group 23 Case B: unexpectedly dispatched candidate #2302 (stdout: $LAST_STDOUT)"
fi
if [ ! -d "$WORKDIR/specs/2302_g23b_implement_no_plan/.dispatch" ]; then
  common_test_pass "Group 23 Case B: no .dispatch/ directory or file was created"
else
  common_test_fail "Group 23 Case B: a .dispatch/ directory was unexpectedly created"
fi
if [ ! -d "$WORKDIR/specs/2302_g23b_implement_no_plan/.lock" ]; then
  common_test_pass "Group 23 Case B: no task lock was taken"
else
  common_test_fail "Group 23 Case B: a .lock/ directory was unexpectedly created"
fi
if [ "$g23b_status_before" = "$g23b_status_after" ]; then
  common_test_pass "Group 23 Case B: status unchanged (no status write) -- before='$g23b_status_before' after='$g23b_status_after'"
else
  common_test_fail "Group 23 Case B: status changed -- before='$g23b_status_before' after='$g23b_status_after'"
fi

# ── Case C: --plan with an existing plan resolves reviser-agent; dispatch file carries
# existing_plan_path (the field name agents/reviser-agent.md reads) ────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2303, "project_name": "g23c_plan_revise", "task_type": "general", "status": "researched", "description": "forced plan round, plan present -- revise", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/2303_g23c_plan_revise"
mkdir -p "$WORKDIR/specs/2303_g23c_plan_revise/plans" "$WORKDIR/specs/2303_g23c_plan_revise/reports"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/2303_g23c_plan_revise/plans/01_fixture-plan.md"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g23c.json"
run_sut --session g23c --force-phases plan -- 2303
if [ "$(jqf '.dispatch | map(select(.task == 2303)) | .[0].agent // ""')" = "reviser-agent" ]; then
  common_test_pass "Group 23 Case C: --plan with an existing plan resolves reviser-agent"
else
  common_test_fail "Group 23 Case C: expected agent=reviser-agent for candidate #2303, got: $LAST_STDOUT"
fi
g23c_dispatch_file=$(jqf '.dispatch | map(select(.task == 2303)) | .[0].dispatch_file // ""')
if [ -n "$g23c_dispatch_file" ] && [ -f "$g23c_dispatch_file" ] && \
   grep -qF "existing_plan_path: specs/2303_g23c_plan_revise/plans/01_fixture-plan.md" "$g23c_dispatch_file" && \
   grep -qF "revision_reason: forced --plan round" "$g23c_dispatch_file"; then
  common_test_pass "Group 23 Case C: dispatch file carries existing_plan_path and revision_reason"
else
  common_test_fail "Group 23 Case C: expected existing_plan_path/revision_reason in '$g23c_dispatch_file'"
fi

# ── Case D: --plan with no plan resolves planner-agent (ordinary path, unchanged) ───────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2304, "project_name": "g23d_plan_author", "task_type": "general", "status": "not_started", "description": "forced plan round, no plan present -- author", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/2304_g23d_plan_author"
mkdir -p "$WORKDIR/specs/2304_g23d_plan_author/reports"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g23d.json"
run_sut --session g23d --force-phases plan -- 2304
if [ "$(jqf '.dispatch | map(select(.task == 2304)) | .[0].agent // ""')" = "planner-agent" ]; then
  common_test_pass "Group 23 Case D: --plan with no plan resolves planner-agent"
else
  common_test_fail "Group 23 Case D: expected agent=planner-agent for candidate #2304, got: $LAST_STDOUT"
fi

# ── Case E: both plan admission modes are admitted at TERMINAL status too, proving the rule is
# artifact-keyed, never status-keyed (mirrors Group 21's forced-admits-terminal contract) ──────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2305, "project_name": "g23e_terminal_plan_revise", "task_type": "general", "status": "completed", "description": "terminal task, forced plan round, plan present", "dependencies": [], "file_scope": []},
    {"project_number": 2306, "project_name": "g23f_terminal_plan_author", "task_type": "general", "status": "abandoned", "description": "terminal task, forced plan round, no plan present", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/2305_g23e_terminal_plan_revise" "$WORKDIR/specs/2306_g23f_terminal_plan_author"
mkdir -p "$WORKDIR/specs/2305_g23e_terminal_plan_revise/plans"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/2305_g23e_terminal_plan_revise/plans/01_fixture-plan.md"
mkdir -p "$WORKDIR/specs/2306_g23f_terminal_plan_author"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g23ef.json"
run_sut --session g23ef --dry-run --force-phases plan -- 2305 2306
if [ "$(jqf '.dispatch | map(select(.task == 2305)) | .[0].agent // ""')" = "reviser-agent" ]; then
  common_test_pass "Group 23 Case E: terminal (completed) task with a plan still resolves reviser-agent when forced"
else
  common_test_fail "Group 23 Case E: expected agent=reviser-agent for terminal candidate #2305, got: $LAST_STDOUT"
fi
if [ "$(jqf '.dispatch | map(select(.task == 2306)) | .[0].agent // ""')" = "planner-agent" ]; then
  common_test_pass "Group 23 Case E: terminal (abandoned) task with no plan still resolves planner-agent when forced"
else
  common_test_fail "Group 23 Case E: expected agent=planner-agent for terminal candidate #2306, got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 24: orchestrate-unwind-dispatch.sh pre-image capture -- `pending_dispatch` gains the four
# `prior_*` fields (prior_status, prior_last_updated, prior_session_id, prior_dispatch_seq_counter)
# on a genuine (non-replay) live charge, captured from the task's state.json entry and durable
# guard file BEFORE this cycle's own preflight write / --flush-seq overwrite them. A replay of an
# already-charged, never-consumed dispatch must leave the existing record -- pre-image included --
# completely untouched (Risk table's #1 concern: a replay must never record the CURRENT, already
# in-flight status as if it were the pre-dispatch one). REAL orchestrate-build-dispatch.sh,
# update-task-status.sh, state-write.sh, and generate-todo.sh are already installed by Group 21
# above and never re-stubbed since -- this group relies on that real end-to-end write path.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 24: pending_dispatch pre-image capture (prior_* fields) and replay non-overwrite"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2401, "project_name": "g24_prior_image", "task_type": "general", "status": "researched", "description": "pre-image capture fixture", "dependencies": [], "file_scope": [], "last_updated": "2020-01-01T00:00:00Z", "session_id": "sess_before_case1"}
  ]
}
EOF
rm -rf "$WORKDIR/specs/2401_g24_prior_image"
mkdir -p "$WORKDIR/specs/2401_g24_prior_image"
jq -n '{dispatch_seq_counter: 7}' > "$WORKDIR/specs/2401_g24_prior_image/.orchestrator-loop-guard"
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g24_case1.json"

run_sut --session g24_case1 --force-phases plan -- 2401
g24_guard_file="$WORKDIR/specs/2401_g24_prior_image/.orchestrator-loop-guard"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 24 case 1: LIVE forced plan round exits 0"
else
  common_test_fail "Group 24 case 1: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ "$(jq -r '.pending_dispatch.prior_status // ""' "$g24_guard_file" 2>/dev/null)" = "researched" ]; then
  common_test_pass "Group 24 case 1: pending_dispatch.prior_status captures the pre-dispatch status ('researched')"
else
  common_test_fail "Group 24 case 1: expected prior_status='researched'; got: $(cat "$g24_guard_file" 2>/dev/null)"
fi
if [ "$(jq -r '.pending_dispatch.prior_last_updated // ""' "$g24_guard_file" 2>/dev/null)" = "2020-01-01T00:00:00Z" ]; then
  common_test_pass "Group 24 case 1: pending_dispatch.prior_last_updated captures the pre-dispatch last_updated"
else
  common_test_fail "Group 24 case 1: expected prior_last_updated='2020-01-01T00:00:00Z'; got: $(cat "$g24_guard_file" 2>/dev/null)"
fi
if [ "$(jq -r '.pending_dispatch.prior_session_id // ""' "$g24_guard_file" 2>/dev/null)" = "sess_before_case1" ]; then
  common_test_pass "Group 24 case 1: pending_dispatch.prior_session_id captures the pre-dispatch session_id"
else
  common_test_fail "Group 24 case 1: expected prior_session_id='sess_before_case1'; got: $(cat "$g24_guard_file" 2>/dev/null)"
fi
if [ "$(jq -r '.pending_dispatch.prior_dispatch_seq_counter // -1' "$g24_guard_file" 2>/dev/null)" = "7" ]; then
  common_test_pass "Group 24 case 1: pending_dispatch.prior_dispatch_seq_counter captures the pre-charge durable counter (7)"
else
  common_test_fail "Group 24 case 1: expected prior_dispatch_seq_counter=7; got: $(cat "$g24_guard_file" 2>/dev/null)"
fi
if [ "$(jq -r '.dispatch_seq_counter' "$g24_guard_file" 2>/dev/null)" = "8" ]; then
  common_test_pass "Group 24 case 1: the durable dispatch_seq_counter itself advances normally (7 -> 8) alongside the pre-image"
else
  common_test_fail "Group 24 case 1: expected dispatch_seq_counter=8 after the charge; got: $(cat "$g24_guard_file" 2>/dev/null)"
fi
g24_status_after_case1=$(jq -r '.active_projects[] | select(.project_number == 2401) | .status' "$WORKDIR/specs/state.json")
if [ "$g24_status_after_case1" != "researched" ]; then
  common_test_pass "Group 24 case 1: state.json status actually changed away from the captured pre-image ('$g24_status_after_case1')"
else
  common_test_fail "Group 24 case 1: expected state.json status to change from 'researched'; still researched"
fi

# Snapshot the full pending_dispatch record before the replay run, to prove it is byte-for-byte
# untouched afterward (not merely that the four prior_* fields individually still read the same).
g24_pending_before_case2="$(jq -c '.pending_dispatch' "$g24_guard_file" 2>/dev/null)"

reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g24_case2.json"
run_sut --session g24_case2 --force-phases plan -- 2401

if echo "$LAST_STDERR" | grep -qF "UNCONSUMED DISPATCH REPLAY"; then
  common_test_pass "Group 24 case 2: a same-phase, file-present re-dispatch replays instead of re-charging"
else
  common_test_fail "Group 24 case 2: expected an UNCONSUMED DISPATCH REPLAY notice; got stderr: $LAST_STDERR"
fi
g24_pending_after_case2="$(jq -c '.pending_dispatch' "$g24_guard_file" 2>/dev/null)"
if [ "$g24_pending_after_case2" = "$g24_pending_before_case2" ]; then
  common_test_pass "Group 24 case 2: the replay leaves the ENTIRE pending_dispatch record (pre-image included) byte-for-byte untouched"
else
  common_test_fail "Group 24 case 2: replay unexpectedly mutated pending_dispatch -- before: $g24_pending_before_case2 -- after: $g24_pending_after_case2"
fi
if [ "$(jq -r '.dispatch_seq_counter' "$g24_guard_file" 2>/dev/null)" = "8" ]; then
  common_test_pass "Group 24 case 2: the durable dispatch_seq_counter is unchanged by a replay (no extra --flush-seq)"
else
  common_test_fail "Group 24 case 2: expected dispatch_seq_counter unchanged at 8 after a replay; got: $(cat "$g24_guard_file" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 25: Base-mode sibling territory fixture (the task that carries concurrent-sibling
# territory into base-mode dispatch briefs) -- reproduces the observed batch shape: concurrent
# implement dispatches with mixed declared-scope granularity, one with a narrow file scope, one
# with no declared scope at all, and one with a coarse (directory) scope. orchestrate-build-dispatch.sh
# is stubbed to just echo its argv (this suite's own convention -- Group 9 Case C tests --territory
# the same way), so assertions inspect the exact --territory JSON string the SUT builds and passes,
# rather than a rendered dispatch file (that half -- ## Territory + the territory.md pointer --
# is Group 13 of test-orchestrate-build-dispatch.sh's job, not this suite's).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 25: base-mode sibling territory (mixed granularity, single-task regression, hard-mode merge)"

G25_ARGV_LOG="$WORKDIR/g25-build-dispatch-argv.log"
: > "$G25_ARGV_LOG"
# Real Identity-bearing file (see Group 4/5's stub comment for why).
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$G25_ARGV_LOG"
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

# Cases A-C: three concurrently-scheduled `planned` tasks (all resolve to the implement group).
# 2501 declares a narrow, single-file scope (the observed two-file proof-tactic sweep). 2502
# OMITS the file_scope key entirely (the observed tree-wide rename that declared no scope at all).
# 2503 declares a directory-granularity scope (the RECURRED four-task batch's coarse-declaration
# shape). The fourth scope-shape (2504, an explicitly empty array, proving `[]` renders
# identically to absent) is deliberately run in its OWN separate two-candidate cycle below (Case
# C2), paired with 2501 alone rather than folded into this batch: orchestrate-batch-admit.sh's v6
# admission posture now defers a NON-designated, non-exempt absent-scope candidate when 2+ such
# candidates share one co-dispatched batch, and 2502 (undeclared) and 2504 (empty array) are BOTH
# absent-scope -- co-dispatching all four together would make 2504 defer instead of dispatch,
# which is an admission-posture fact this group is not testing and would silently narrow what
# Case C below can observe. Splitting 2504 into its own pair (where it is the ONLY absent-scope
# candidate, hence trivially this cycle's designated one) preserves every original assertion.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2501, "project_name": "g25_narrow", "task_type": "general", "status": "planned", "description": "narrow single-file scope", "dependencies": [], "file_scope": ["FormalSystem/Metalogic/Soundness.lean"]},
    {"project_number": 2502, "project_name": "g25_undeclared", "task_type": "general", "status": "planned", "description": "no file_scope key at all (tree-wide rename case)"},
    {"project_number": 2503, "project_name": "g25_coarse", "task_type": "general", "status": "planned", "description": "directory-granularity scope", "dependencies": [], "file_scope": ["docs/"]}
  ]
}
EOF
reset_lock_dirs
: > "$G25_ARGV_LOG"
run_sut --session g25_sess -- 2501 2502 2503

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 25 (Cases A-C): SUT exits 0"
else
  common_test_fail "Group 25 (Cases A-C): SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ "$(jqf '.dispatch | length')" = "3" ]; then
  common_test_pass "Group 25 (Cases A-C): all three siblings dispatch this cycle"
else
  common_test_fail "Group 25 (Cases A-C): expected 3 dispatch rows; got: $LAST_STDOUT"
fi

# Case A: #2501's own --territory names #2502 (undeclared) and shows the undeclared sentinel.
g25_2501_argv=$(grep '^2501 implement' "$G25_ARGV_LOG" || true)
if echo "$g25_2501_argv" | grep -q -- "--territory"; then
  common_test_pass "Case A: #2501 receives --territory"
else
  common_test_fail "Case A: --territory missing from #2501's argv ('$g25_2501_argv')"
fi
if echo "$g25_2501_argv" | grep -q '"task_number":2502' && \
   echo "$g25_2501_argv" | grep -q '"scope_declared":false' && \
   echo "$g25_2501_argv" | grep -q '"scope_granularity":"undeclared"'; then
  common_test_pass "Case A: #2501's territory names sibling #2502 as undeclared (scope_declared=false)"
else
  common_test_fail "Case A: #2501's territory missing the undeclared #2502 entry (argv: '$g25_2501_argv')"
fi
if echo "$g25_2501_argv" | grep -q "context/contracts/territory.md"; then
  common_test_pass "Case A: #2501's concurrency_note cites context/contracts/territory.md"
else
  common_test_fail "Case A: territory.md citation missing from #2501's concurrency_note"
fi

# Case B: #2502's own --territory names #2501 with its exact file and granularity=file.
g25_2502_argv=$(grep '^2502 implement' "$G25_ARGV_LOG" || true)
if echo "$g25_2502_argv" | grep -q '"task_number":2501' && \
   echo "$g25_2502_argv" | grep -q "FormalSystem/Metalogic/Soundness.lean" && \
   echo "$g25_2502_argv" | grep -q '"granularity":"file"'; then
  common_test_pass "Case B: #2502's territory names sibling #2501 with its exact file and granularity=file"
else
  common_test_fail "Case B: #2502's territory missing the file-granularity #2501 entry (argv: '$g25_2502_argv')"
fi

# Case C: #2501's territory also names #2503 as coarse/directory.
if echo "$g25_2501_argv" | grep -q '"task_number":2503' && \
   echo "$g25_2501_argv" | grep -q '"granularity":"directory"' && \
   echo "$g25_2501_argv" | grep -q '"scope_granularity":"coarse"'; then
  common_test_pass "Case C: #2501's territory names sibling #2503 as coarse/directory"
else
  common_test_fail "Case C: #2501's territory missing the coarse #2503 entry (argv: '$g25_2501_argv')"
fi

# Case C2: a SEPARATE two-candidate cycle (2501 + 2504 only -- see the comment above Cases A-C for
# why 2504 is not folded into that batch) proving an explicitly empty file_scope array renders
# identically to absent (undeclared), the same claim Case C used to make inline against 2504
# inside the four-candidate batch.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2501, "project_name": "g25_narrow", "task_type": "general", "status": "planned", "description": "narrow single-file scope", "dependencies": [], "file_scope": ["FormalSystem/Metalogic/Soundness.lean"]},
    {"project_number": 2504, "project_name": "g25_empty_array", "task_type": "general", "status": "planned", "description": "explicitly empty file_scope array", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
: > "$G25_ARGV_LOG"
run_sut --session g25_sess_c2 -- 2501 2504
if [ "$(jqf '.dispatch | length')" = "2" ]; then
  common_test_pass "Case C2: both candidates dispatch this cycle (2504 is the sole, hence designated, absent-scope candidate)"
else
  common_test_fail "Case C2: expected 2 dispatch rows; got: $LAST_STDOUT"
fi
g25_2501_c2_argv=$(grep '^2501 implement' "$G25_ARGV_LOG" || true)
if echo "$g25_2501_c2_argv" | grep -q '"task_number":2504' && \
   echo "$g25_2501_c2_argv" | grep -q '"scope_granularity":"undeclared"'; then
  common_test_pass "Case C2: #2501's territory renders #2504's empty-array file_scope identically to absent (undeclared)"
else
  common_test_fail "Case C2: #2501's territory did not render #2504 as undeclared (argv: '$g25_2501_c2_argv')"
fi

# Case D (regression guard): a single-task cycle (same state.json, but only #2501 named on the
# command line) never receives --territory at all -- no siblings are scheduled this cycle.
reset_lock_dirs
: > "$G25_ARGV_LOG"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g25_solo.json"
run_sut --session g25_solo -- 2501
g25_solo_argv=$(grep '^2501 implement' "$G25_ARGV_LOG" || true)
if [ -n "$g25_solo_argv" ] && ! echo "$g25_solo_argv" | grep -q -- "--territory"; then
  common_test_pass "Case D: a single-task cycle never receives --territory (no siblings scheduled)"
else
  common_test_fail "Case D: expected no --territory in a single-task cycle (argv: '$g25_solo_argv')"
fi

# Case E: hard mode -- an H1 implement candidate (#2601, its own plan has an open phase) keeps its
# H1 owned_files literal AND gains concurrent_siblings for #2602 (scheduled the same cycle).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2601, "project_name": "g25_hard_h1", "task_type": "general", "status": "implementing", "description": "H1 candidate with a sibling", "dependencies": [], "file_scope": ["a.lean"]},
    {"project_number": 2602, "project_name": "g25_hard_sibling", "task_type": "general", "status": "planned", "description": "sibling scheduled the same cycle", "dependencies": [], "file_scope": ["b.lean"]}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/2601_g25_hard_h1/plans"
cat > "$WORKDIR/specs/2601_g25_hard_h1/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
### Phase 2: Two [NOT STARTED]
EOF
cat > "$WORKDIR/specs/2601_g25_hard_h1/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "phases_completed": 1, "phases_total": 2}
EOF
: > "$G25_ARGV_LOG"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g25_hard.json"
run_sut --session g25_hard --hard -- 2601 2602
g25_hard_argv=$(grep '^2601 implement' "$G25_ARGV_LOG" || true)
if echo "$g25_hard_argv" | grep -q -- "--phase-number 2"; then
  common_test_pass "Case E: #2601 still receives --phase-number 2 (H1 unaffected by the sibling merge)"
else
  common_test_fail "Case E: --phase-number 2 missing from #2601's argv ('$g25_hard_argv')"
fi
if echo "$g25_hard_argv" | grep -q "owned_files" && echo "$g25_hard_argv" | grep -q '"concurrent_siblings"'; then
  common_test_pass "Case E: #2601's --territory carries BOTH the H1 owned_files literal AND concurrent_siblings"
else
  common_test_fail "Case E: #2601's --territory missing owned_files or concurrent_siblings (argv: '$g25_hard_argv')"
fi
if echo "$g25_hard_argv" | grep -q '"task_number":2602'; then
  common_test_pass "Case E: #2601's concurrent_siblings names sibling #2602"
else
  common_test_fail "Case E: #2601's concurrent_siblings missing sibling #2602 (argv: '$g25_hard_argv')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 26: end-to-end no-redispatch demonstration for a blocker-bearing `partial` outcome --
# orchestrate-cycle-postflight.sh's `partial)` arm (Phase 1) writes status="partial" to
# state.json when the handoff carries a non-empty blockers[]; this group demonstrates that
# orchestrate-cycle-plan.sh, reading a state.json already at that status, never routes the task
# back into `implement` for the rest of the run -- it lands in blocked[] (needs_human, visible),
# never dispatch[] or eligible_tasks. Companion negative case: an empty-blockers[] partial is
# still routed to `implement` unchanged.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 26: a partial+blockers task (status already written by postflight) is excluded from redispatch; an empty-blockers partial still dispatches"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2701, "project_name": "g26_partial_blockers", "task_type": "general", "status": "partial", "description": "postflight already wrote status=partial for a blocker-bearing outcome", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/2701_g26_partial_blockers"
cat > "$WORKDIR/specs/2701_g26_partial_blockers/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 3, "phases_total": 4, "blockers": [{"target": "aeneas-macos-aarch64 asset", "verbatim_goal": "download the release asset", "why_it_failed": "upstream release lacks this asset"}]}
EOF
run_sut --session g26_sess --dry-run -- 2701
if [ "$(jqf '.blocked | map(select(.task == 2701)) | length')" = "1" ]; then
  common_test_pass "Group 26: candidate #2701 (partial+blockers) lands in blocked[] -- visible, never a silent skip"
else
  common_test_fail "Group 26: candidate #2701 not found in blocked[] (stdout: $LAST_STDOUT)"
fi
g26_reason=$(jqf '.blocked | map(select(.task == 2701)) | .[0].reason // ""')
if [[ "$g26_reason" == *"needs human"* ]] || [[ "$g26_reason" == *"unresolved blocker"* ]]; then
  common_test_pass "Group 26: candidate #2701's blocked[] reason names the unresolved-blocker/needs-human cause"
else
  common_test_fail "Group 26: candidate #2701's blocked[] reason missing the expected text (got: '$g26_reason')"
fi
if [ "$(jqf '.dispatch | map(select(.task == 2701)) | length')" = "0" ] && \
   [ "$(jqf '.deferred | map(select(.task == 2701)) | length')" = "0" ]; then
  common_test_pass "Group 26: candidate #2701 is absent from dispatch[] and deferred[] -- not routed back to implement"
else
  common_test_fail "Group 26: candidate #2701 leaked into dispatch or deferred (stdout: $LAST_STDOUT)"
fi

# Companion negative case: the identical fixture shape, but with an empty blockers[] -- still
# routed to `implement`, per the classifier's "partial, neither -> implement" row (Non-Goals: no
# behavior change intended here; this pins that orchestrate-cycle-plan.sh needed no edit).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2702, "project_name": "g26_partial_no_blockers", "task_type": "general", "status": "partial", "description": "an ordinary in-progress partial, no blockers", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/2702_g26_partial_no_blockers"
cat > "$WORKDIR/specs/2702_g26_partial_no_blockers/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 3, "phases_total": 4}
EOF
run_sut --session g26b_sess --dry-run -- 2702
if [ "$(jqf '.dispatch | map(select(.task == 2702)) | length')" = "1" ] && \
   [ "$(jqf '.dispatch | map(select(.task == 2702)) | .[0].phase')" = "implement" ]; then
  common_test_pass "Group 26 (negative): candidate #2702 (partial, no blockers) still dispatches to implement"
else
  common_test_fail "Group 26 (negative): candidate #2702 did not dispatch to implement (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.blocked | map(select(.task == 2702)) | length')" = "0" ]; then
  common_test_pass "Group 26 (negative): candidate #2702 is absent from blocked[]"
else
  common_test_fail "Group 26 (negative): candidate #2702 unexpectedly landed in blocked[] (stdout: $LAST_STDOUT)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 27: Fix 2 (Phase 1) -- identical-dispatch content hashing and per-task streak accounting.
# Log-only: no dispatch is blocked and no behavior changes (Phase 2 adds the halt).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 27: identical-dispatch content hashing and streak accounting (log-only)"

# Restore the REAL orchestrate-build-dispatch.sh AND update-task-status.sh -- Group 25
# (immediately prior) installs its own stubs (a fixed "/fake/<n>-<phase>.md" dispatch_file that
# never exists on disk, and a bare `exit 0` in place of the real preflight/postflight status
# writer) for its own sibling-territory assertions and never restores either afterward. Cases C-E
# below (and Group 28's) need the REAL scripts: a dispatch file that actually exists on disk for
# cycle_plan_dispatch_hash to hash, and a real preflight status write for the back-out assertions
# to have something genuine to restore. Same precaution Group 21 already takes for itself against
# Groups 13/15/16.
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"

# ── Case A: the normalizer -- byte-extracts the REAL cycle_plan_dispatch_hash() function from the
# SUT source (isolated unit test of the normalizer's own behavior, independent of the full live
# dispatch pipeline exercised in Cases C-E below). Same digest when only the two per-cycle-varying
# lines (dispatch_seq, dispatch_start_ts) differ; a different digest when any other line differs.
g27_hash_fn=$(sed -n '/^cycle_plan_dispatch_hash() {/,/^}/p' "$SUT_SRC")
if [ -n "$g27_hash_fn" ]; then
  common_test_pass "Group 27 Case A: cycle_plan_dispatch_hash() found in SUT source"
else
  common_test_fail "Group 27 Case A: could not extract cycle_plan_dispatch_hash() from $SUT_SRC"
fi

g27_f1="$WORKDIR/g27_dispatch_a.md"
cat > "$g27_f1" <<'EOF'
# Dispatch Context: candidate 9001, phase=implement

## Identity

- candidate_number: 9001
- phase: implement
- candidate_type: general
- session_id: sess_abc
- dispatch_seq: 4
- dispatch_start_ts: 1000000

## Description

Some description.
EOF
g27_f2="$WORKDIR/g27_dispatch_b.md"
sed -e 's/dispatch_seq: 4/dispatch_seq: 5/' -e 's/dispatch_start_ts: 1000000/dispatch_start_ts: 1000099/' "$g27_f1" > "$g27_f2"
g27_f3="$WORKDIR/g27_dispatch_c.md"
sed 's/Some description\./A different description./' "$g27_f1" > "$g27_f3"

g27_h1=$(bash -c "$g27_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f1")
g27_h2=$(bash -c "$g27_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f2")
g27_h3=$(bash -c "$g27_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f3")
if [ -n "$g27_h1" ] && [ "$g27_h1" = "$g27_h2" ]; then
  common_test_pass "Group 27 Case A: identical digest for two files differing only in dispatch_seq/dispatch_start_ts"
else
  common_test_fail "Group 27 Case A: expected matching digests, got '$g27_h1' vs '$g27_h2'"
fi
if [ -n "$g27_h3" ] && [ "$g27_h3" != "$g27_h1" ]; then
  common_test_pass "Group 27 Case A: different digest when a non-varying line (Description) differs"
else
  common_test_fail "Group 27 Case A: expected a different digest for a genuinely different dispatch, got '$g27_h3' (same as '$g27_h1')"
fi

# ── Case B: sha256sum-absent degrade path -- returns exit 2 (never a crash, never a fatal), no
# digest emitted. An absolute path to bash bypasses the emptied PATH for the interpreter itself;
# PATH="" inside that bash instance is what makes `command -v sha256sum` fail.
g27_bash_abs="$(command -v bash)"
g27_degrade_out=$(PATH="" "$g27_bash_abs" -c "$g27_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f1" 2>/dev/null)
g27_degrade_rc=$?
if [ "$g27_degrade_rc" -eq 2 ] && [ -z "$g27_degrade_out" ]; then
  common_test_pass "Group 27 Case B: cycle_plan_dispatch_hash returns 2 (degrade, not crash) when sha256sum is unavailable"
else
  common_test_fail "Group 27 Case B: expected exit 2 and empty output with sha256sum unavailable, got rc=$g27_degrade_rc out='$g27_degrade_out'"
fi

# ── Cases C-D: full LIVE pipeline -- `--no-plan-cache` forces a genuinely fresh composition on
# each call (mirroring orchestrate-cycle-postflight.sh clearing plan_cache unconditionally after
# any real postflight, so a same-content redispatch is never short-circuited by the in-session
# cache the way two bare back-to-back calls in this same process otherwise would be). Neither case
# repeats identical content twice in a row -- reaching streak=2 and halting is Group 28's own
# scope (Fix 2, Phase 2), landing in a later commit; these two cases pin Phase 1's accounting in
# isolation, one live call at a time.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2703, "project_name": "g27_live", "task_type": "general", "status": "implementing", "description": "live streak test", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/2703_g27_live"
mkdir -p "$WORKDIR/specs/2703_g27_live/plans"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/2703_g27_live/plans/01_fixture-plan.md"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g27live.json"

run_sut --session g27live --no-plan-cache -- 2703
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch | map(select(.task == 2703)) | length')" = "1" ]; then
  common_test_pass "Group 27 Case C: cycle 1 dispatches candidate #2703 normally"
else
  common_test_fail "Group 27 Case C: cycle 1 did not dispatch candidate #2703 (exit=$LAST_EXIT stdout: $LAST_STDOUT)"
fi
g27_streak_after_1=$(jq -r '.identical_dispatch_streak["2703"] // 0' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g27live.json")
if [ "$g27_streak_after_1" = "1" ]; then
  common_test_pass "Group 27 Case C: streak recorded as 1 after the first dispatch"
else
  common_test_fail "Group 27 Case C: expected streak 1 after cycle 1, got '$g27_streak_after_1'"
fi
if [[ "$LAST_STDERR" != *"IDENTICAL DISPATCH:"* ]]; then
  common_test_pass "Group 27 Case C: no IDENTICAL DISPATCH notice on a first-ever dispatch (streak=1)"
else
  common_test_fail "Group 27 Case C: unexpected IDENTICAL DISPATCH notice on the first dispatch: $LAST_STDERR"
fi

# ── Case D: a genuinely different dispatch (description changed) still records streak=1 -- never
# a repeat of cycle 1's own content, so this never reaches the halt threshold. ────────────────────
g27_desc_filter='(.active_projects[] | select(.project_number == 2703)).description = "a genuinely different description"'
jq "$g27_desc_filter" "$STATE_FILE" > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"
run_sut --session g27live --no-plan-cache -- 2703
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch | map(select(.task == 2703)) | length')" = "1" ]; then
  common_test_pass "Group 27 Case D: a genuinely different dispatch still dispatches normally"
else
  common_test_fail "Group 27 Case D: expected a normal dispatch for genuinely different content, got exit=$LAST_EXIT stdout: $LAST_STDOUT"
fi
g27_streak_after_2=$(jq -r '.identical_dispatch_streak["2703"] // 0' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g27live.json")
if [ "$g27_streak_after_2" = "1" ]; then
  common_test_pass "Group 27 Case D: streak stays at 1 when the dispatch content genuinely differs from the previous cycle"
else
  common_test_fail "Group 27 Case D: expected streak 1, got '$g27_streak_after_2'"
fi
if [[ "$LAST_STDERR" != *"IDENTICAL DISPATCH:"* ]]; then
  common_test_pass "Group 27 Case D: no IDENTICAL DISPATCH notice on a streak of 1"
else
  common_test_fail "Group 27 Case D: unexpected IDENTICAL DISPATCH notice on a genuinely different dispatch: $LAST_STDERR"
fi

# ── Case E: --dry-run composition is untouched -- the guard lives entirely in the live-only half.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2704, "project_name": "g27_dryrun", "task_type": "general", "status": "not_started", "description": "dry-run must be byte-unaffected by the accounting guard", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g27dry.json"
run_sut --session g27dry --dry-run -- 2704
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch | map(select(.task == 2704 and .phase == "research")) | length')" = "1" ]; then
  common_test_pass "Group 27 Case E: --dry-run still dispatches normally"
else
  common_test_fail "Group 27 Case E: --dry-run behavior changed (exit=$LAST_EXIT stdout: $LAST_STDOUT)"
fi
if [ ! -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g27dry.json" ]; then
  common_test_pass "Group 27 Case E: --dry-run never persists a multi-state file (no accounting side effect)"
else
  common_test_fail "Group 27 Case E: --dry-run unexpectedly wrote a multi-state file"
fi

# ── Case F: all THREE per-cycle-varying locations are normalized away (the Identity pair plus the
# Issue Log's `[--dispatch-seq N]` placeholder). Regression fixture for the found failure mode:
# orchestrate-build-dispatch.sh's Issue Log block (~line 512) added a THIRD per-cycle-varying
# line to every composed dispatch file -- `[--dispatch-seq ${dispatch_seq}]` on the
# `--what-happened` boilerplate -- without the normalizer's strip pattern ever being extended to
# cover it, so two genuinely identical dispatches hash UNEQUAL and the IDENTICAL DISPATCH HALT's
# `_idh_streak` never reaches 2. The boilerplate line below is copied byte-for-byte from that
# writer's rendered output (`echo "    --what-happened \"...\" [--phase \${phase}]
# [--dispatch-seq \${dispatch_seq}] \\"`).
g27_f4="$WORKDIR/g27_dispatch_d.md"
cat > "$g27_f4" <<'EOF'
# Dispatch Context: candidate 9001, phase=implement

## Identity

- candidate_number: 9001
- phase: implement
- candidate_type: general
- session_id: sess_abc
- dispatch_seq: 4
- dispatch_start_ts: 1000000

## Description

Some description.

## Issue Log

  bash .claude/scripts/issue-record.sh --task-dir "/abs/path" \
    --kind issue|win --class "..." --severity blocking|costly|minor|none \
    --what-happened "..." [--phase implement] [--dispatch-seq 4] \
    [other optional fields] \
    >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
EOF
g27_f5="$WORKDIR/g27_dispatch_e.md"
sed -e 's/dispatch_seq: 4/dispatch_seq: 5/' -e 's/dispatch_start_ts: 1000000/dispatch_start_ts: 1000099/' \
  -e 's/\[--dispatch-seq 4\]/[--dispatch-seq 5]/' "$g27_f4" > "$g27_f5"
g27_f6="$WORKDIR/g27_dispatch_f.md"
sed 's/Some description\./A different description./' "$g27_f4" > "$g27_f6"

g27_h4=$(bash -c "$g27_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f4")
g27_h5=$(bash -c "$g27_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f5")
g27_h6=$(bash -c "$g27_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f6")
if [ -n "$g27_h4" ] && [ "$g27_h4" = "$g27_h5" ]; then
  common_test_pass "Group 27 Case F: identical digest when all three per-cycle-varying locations differ (Identity pair + Issue Log [--dispatch-seq N] placeholder)"
else
  common_test_fail "Group 27 Case F: expected matching digests for a genuinely identical dispatch, got '$g27_h4' vs '$g27_h5'"
fi
if [ -n "$g27_h6" ] && [ "$g27_h6" != "$g27_h4" ]; then
  common_test_pass "Group 27 Case F: different digest when a non-varying line (Description) differs, even with the Issue Log line present"
else
  common_test_fail "Group 27 Case F: expected a different digest for a genuinely different dispatch, got '$g27_h6' (same as '$g27_h4')"
fi

# ── Case G: the batch-gate deferral directive (orchestrate-build-dispatch.sh's "## Batch Gate
# Deferral" section) is DELIBERATELY NOT added to the strip pattern -- its presence tracks real
# batch membership exactly like the unstripped "## Territory" block, so two dispatch files for
# the same task/phase differing ONLY in whether that section is present must hash UNEQUAL. This
# pins the decision recorded at cycle_plan_dispatch_hash()'s own header comment.
g27_f7="$WORKDIR/g27_dispatch_g_no_bgd.md"
cat > "$g27_f7" <<'EOF'
# Dispatch Context: candidate 9001, phase=implement

## Identity

- candidate_number: 9001
- phase: implement
- candidate_type: general
- session_id: sess_abc
- dispatch_seq: 4
- dispatch_start_ts: 1000000

## Description

Some description.
EOF
g27_f8="$WORKDIR/g27_dispatch_g_with_bgd.md"
cat > "$g27_f8" <<'EOF'
# Dispatch Context: candidate 9001, phase=implement

## Identity

- candidate_number: 9001
- phase: implement
- candidate_type: general
- session_id: sess_abc
- dispatch_seq: 4
- dispatch_start_ts: 1000000

## Description

Some description.

## Batch Gate Deferral

This task is one of several `implement`-phase dispatches inside one multi-task batch invocation.
EOF
g27_h7=$(bash -c "$g27_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f7")
g27_h8=$(bash -c "$g27_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f8")
if [ -n "$g27_h7" ] && [ -n "$g27_h8" ] && [ "$g27_h7" != "$g27_h8" ]; then
  common_test_pass "Group 27 Case G: dispatch hashes differ when only the Batch Gate Deferral section's presence differs (deliberately unstripped, like Territory)"
else
  common_test_fail "Group 27 Case G: expected different digests for presence/absence of Batch Gate Deferral, got '$g27_h7' vs '$g27_h8'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 28: Fix 2 (Phase 2) -- halt on a second consecutive identical dispatch (N=2). Verification
# arm (5): the same dispatch fired twice with identical content stops the run for that task.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 28: identical-dispatch halt, inline back-out, and the halted-set exclusion"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2801, "project_name": "g28_halt", "task_type": "general", "status": "not_started", "description": "halt-on-repeat test", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/2801_g28_halt"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g28halt.json"

# Cycle 1: an ordinary, first-ever dispatch -- dispatches ok, streak=1, no halt.
run_sut --session g28halt --no-plan-cache -- 2801
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch | map(select(.task == 2801 and .phase == "research")) | length')" = "1" ]; then
  common_test_pass "Group 28: cycle 1 dispatches candidate #2801 normally"
else
  common_test_fail "Group 28: cycle 1 did not dispatch candidate #2801 (exit=$LAST_EXIT stdout: $LAST_STDOUT)"
fi
g28_status_after_1=$(jq -r '.active_projects[] | select(.project_number == 2801) | .status' "$STATE_FILE")
if [ "$g28_status_after_1" = "researching" ]; then
  common_test_pass "Group 28: cycle 1's preflight write actually changed status to 'researching'"
else
  common_test_fail "Group 28: expected status 'researching' after cycle 1's preflight write, got '$g28_status_after_1'"
fi
# Snapshot the exact pre-image cycle 2's own halt must restore -- cycle 2's own preflight write
# would have overwritten last_updated/session_id with ITS OWN fresh values even though status is
# already 'researching' (a same-value status write still refreshes last_updated/session_id), so
# the correct restore target is cycle 1's post-write state, not the original not_started fixture.
g28_entry_after_1=$(jq -c '.active_projects[] | select(.project_number == 2801)' "$STATE_FILE")
g28_lu_after_1=$(echo "$g28_entry_after_1" | jq -r '.last_updated // ""')
g28_sid_after_1=$(echo "$g28_entry_after_1" | jq -r '.session_id // ""')
g28_seq_counter_after_1=$(jq -r '.dispatch_seq_counter // 0' "$WORKDIR/specs/2801_g28_halt/.orchestrator-loop-guard")
g28_cycle_count_after_1=$(jq -r '.cycle_counts["2801"] // 0' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g28halt.json")
g28_dispatch_1_present=1
[ -d "$WORKDIR/specs/2801_g28_halt/.dispatch" ] && [ -f "$WORKDIR/specs/2801_g28_halt/.dispatch/1.md" ] && g28_dispatch_1_present=0

# Cycle 2: IDENTICAL content -- must halt: no dispatch row, a blocked[] row instead, every side
# effect from this cycle backed out.
run_sut --session g28halt --no-plan-cache -- 2801
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch | length')" = "0" ]; then
  common_test_pass "Group 28: cycle 2 (identical content) issues ZERO dispatch rows -- halted, not re-dispatched"
else
  common_test_fail "Group 28: cycle 2 unexpectedly dispatched (exit=$LAST_EXIT stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.blocked | map(select(.task == 2801)) | length')" = "1" ]; then
  common_test_pass "Group 28: cycle 2 reports candidate #2801 in blocked[] -- visible, never a silent skip"
else
  common_test_fail "Group 28: expected candidate #2801 in blocked[] after the halt, got: $LAST_STDOUT"
fi
g28_blocked_reason=$(jqf '.blocked | map(select(.task == 2801)) | .[0].reason // ""')
if [[ "$g28_blocked_reason" == *"identical-dispatch convergence guard"* ]] && [[ "$g28_blocked_reason" == *"2 times in a row"* ]]; then
  common_test_pass "Group 28: the blocked[] reason names the guard and the streak"
else
  common_test_fail "Group 28: blocked[] reason missing the expected text, got: '$g28_blocked_reason'"
fi
if [[ "$LAST_STDERR" == *"IDENTICAL DISPATCH HALT:"* ]]; then
  common_test_pass "Group 28: the named IDENTICAL DISPATCH HALT notice fires on stderr"
else
  common_test_fail "Group 28: expected the IDENTICAL DISPATCH HALT notice on stderr, got: $LAST_STDERR"
fi

# Back-out assertion 1: state.json status/last_updated/session_id restored to the EXACT pre-image
# cycle 2's own preflight write would otherwise have overwritten -- i.e. byte-identical to cycle
# 1's own post-write state, not the original not_started fixture (cycle 1 already advanced status
# to 'researching' before cycle 2 ever ran; cycle 2's back-out only undoes ITS OWN write).
g28_status_after_2=$(jq -r '.active_projects[] | select(.project_number == 2801) | .status' "$STATE_FILE")
g28_lu_after_2=$(jq -r '.active_projects[] | select(.project_number == 2801) | .last_updated // ""' "$STATE_FILE")
g28_sid_after_2=$(jq -r '.active_projects[] | select(.project_number == 2801) | .session_id // ""' "$STATE_FILE")
if [ "$g28_status_after_2" = "$g28_status_after_1" ] && [ "$g28_lu_after_2" = "$g28_lu_after_1" ] && [ "$g28_sid_after_2" = "$g28_sid_after_1" ]; then
  common_test_pass "Group 28: state.json status/last_updated/session_id restored to cycle 1's exact post-write pre-image"
else
  common_test_fail "Group 28: expected status='$g28_status_after_1' last_updated='$g28_lu_after_1' session_id='$g28_sid_after_1', got status='$g28_status_after_2' last_updated='$g28_lu_after_2' session_id='$g28_sid_after_2'"
fi

# Back-out assertion 2: the just-written .dispatch/2.md file is gone.
if [ ! -f "$WORKDIR/specs/2801_g28_halt/.dispatch/2.md" ]; then
  common_test_pass "Group 28: the halted cycle's .dispatch/2.md file was removed"
else
  common_test_fail "Group 28: .dispatch/2.md unexpectedly still exists after the halt"
fi
# Cycle 1's own dispatch file is untouched -- the back-out only removes THIS cycle's own file.
if [ "$g28_dispatch_1_present" -eq 0 ] && [ -f "$WORKDIR/specs/2801_g28_halt/.dispatch/1.md" ]; then
  common_test_pass "Group 28: cycle 1's own .dispatch/1.md file is untouched by cycle 2's back-out"
else
  common_test_fail "Group 28: cycle 1's .dispatch/1.md file was unexpectedly affected"
fi

# Back-out assertion 3: the task lock is released.
if [ ! -d "$WORKDIR/specs/2801_g28_halt/.lock" ]; then
  common_test_pass "Group 28: the task lock was released by the halt back-out"
else
  common_test_fail "Group 28: the task lock is still held after the halt back-out"
fi

# Back-out assertion 4: the durable dispatch_seq_counter did NOT advance past cycle 1's value --
# the halted cycle never flushed a second charge.
g28_seq_counter_after_2=$(jq -r '.dispatch_seq_counter // 0' "$WORKDIR/specs/2801_g28_halt/.orchestrator-loop-guard")
if [ "$g28_seq_counter_after_2" = "$g28_seq_counter_after_1" ]; then
  common_test_pass "Group 28: the durable dispatch_seq_counter did not advance past the halted cycle ($g28_seq_counter_after_1 -> $g28_seq_counter_after_2)"
else
  common_test_fail "Group 28: expected the durable dispatch_seq_counter to stay at $g28_seq_counter_after_1, got $g28_seq_counter_after_2"
fi

# Back-out assertion 5: the per-task cycle budget was not charged a second time.
g28_cycle_count_after_2=$(jq -r '.cycle_counts["2801"] // 0' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g28halt.json")
if [ "$g28_cycle_count_after_2" = "$g28_cycle_count_after_1" ]; then
  common_test_pass "Group 28: the per-task cycle budget was not charged for the halted cycle ($g28_cycle_count_after_1 -> $g28_cycle_count_after_2)"
else
  common_test_fail "Group 28: expected cycle_counts unchanged at $g28_cycle_count_after_1, got $g28_cycle_count_after_2"
fi

# Cycle 3: a subsequent cycle emits the same blocked[] reason and dispatches nothing for this
# task -- the halted-set exclusion persists for the rest of the run, visible every cycle.
run_sut --session g28halt --no-plan-cache -- 2801
if [ "$(jqf '.dispatch | map(select(.task == 2801)) | length')" = "0" ] && \
   [ "$(jqf '.blocked | map(select(.task == 2801)) | length')" = "1" ]; then
  common_test_pass "Group 28: cycle 3 (a later cycle) still excludes candidate #2801 via blocked[], dispatching nothing"
else
  common_test_fail "Group 28: cycle 3 did not keep candidate #2801 excluded (stdout: $LAST_STDOUT)"
fi

# ── Regression guard: a non-repeating multi-task composition is unaffected -- two brand-new
# candidates, neither repeating, both dispatch normally with no halted rows at all. ───────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 2802, "project_name": "g28_norepeat_a", "task_type": "general", "status": "not_started", "description": "first-ever dispatch, never repeated", "dependencies": [], "file_scope": []},
    {"project_number": 2803, "project_name": "g28_norepeat_b", "task_type": "general", "status": "not_started", "description": "first-ever dispatch, never repeated", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/2802_g28_norepeat_a" "$WORKDIR/specs/2803_g28_norepeat_b"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g28norepeat.json"
run_sut --session g28norepeat --no-plan-cache -- 2802 2803
if [ "$(jqf '.dispatch | length')" = "2" ] && [ "$(jqf '.blocked | length')" = "0" ]; then
  common_test_pass "Group 28: a non-repeating two-candidate composition dispatches both, with zero blocked[] rows"
else
  common_test_fail "Group 28: non-repeating composition regression -- expected 2 dispatch rows and 0 blocked rows, got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 29: deploy_pending vs identical-dispatch guard composition -- reproduces the defect
# characterized in this group's own originating research (a candidate refused by the postflight
# completion-deploy gate necessarily re-derives a byte-identical dispatch next cycle, which the
# identical-dispatch guard then misreads as churn) and pins its resolution: the Group 2 post-
# deploy reconcile pass (a clean-success checkpoint promotes a deploy-pending candidate within
# the SAME cycle, before any second dispatch is derived) plus the Group 3 streak-freeze backstop
# (for the residual paths where that reconcile cannot conclude). Five arms map onto the dispatch's
# own five-item verification list; see each arm's own header for its mapping.
#
# Fixture numbering note: project_number values below are synthetic fixture data for this suite
# only (see this file's own numbering convention note above Group 11) -- messages accordingly say
# "candidate #N", never "task N". A handful of assertions below match the SUT's own REAL stderr
# wording verbatim, which legitimately contains "task #N" as literal runtime output; those lines
# carry an inline task-ref-ok marker.
#
# Additive only: every assertion below is new. No existing Group 1-28 case is modified.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 29: deploy_pending vs identical-dispatch guard composition (reproduction + regression)"

# Install the REAL reconcile-task-status.sh and its own remaining dependency chain (state-write.sh,
# generate-todo.sh, update-task-status.sh, and lib/status-vocabulary.sh are already real as of
# Group 21/27's own restorations above and are never re-stubbed after that point in this file).
cp "$CORE_DIR/reconcile-task-status.sh" "$WORKDIR/.claude/scripts/reconcile-task-status.sh"
cp "$CORE_DIR/generate-task-order.sh" "$WORKDIR/.claude/scripts/generate-task-order.sh"
cp "$CORE_DIR/update-plan-status.sh" "$WORKDIR/.claude/scripts/update-plan-status.sh"
cp "$CORE_DIR/update-phase-status.sh" "$WORKDIR/.claude/scripts/update-phase-status.sh"
cp "$CORE_DIR/lib/deploy-freshness-lib.sh" "$WORKDIR/.claude/scripts/lib/deploy-freshness-lib.sh"
# git-commit-scoped.sh, for Arm F below (the post-deploy reconcile promotion's own scoped
# commit). Its own dependencies -- lib/common.sh, deploy-root-guard.sh, task-lock.sh -- are
# already real in this sandbox as of the suite's own preamble copy loop above. check-staged-
# citations.sh and its two pattern libraries are git-commit-scoped.sh's own newer V15-gate
# dependency -- without them, any real (non-empty-diff) commit attempt here refuses with exit 11
# ("could not run cleanly") rather than landing.
cp "$CORE_DIR/git-commit-scoped.sh" "$WORKDIR/.claude/scripts/git-commit-scoped.sh"
cp "$CORE_DIR/check-staged-citations.sh" "$WORKDIR/.claude/scripts/check-staged-citations.sh"
cp "$CORE_DIR/lib/task-reference-patterns.sh" "$WORKDIR/.claude/scripts/lib/task-reference-patterns.sh"
cp "$CORE_DIR/lib/record-version-patterns.sh" "$WORKDIR/.claude/scripts/lib/record-version-patterns.sh"
# scribe-prose-patterns.sh: git-commit-scoped.sh's own V16-gate dependency (the commit-MESSAGE
# content check) -- without it, any real commit attempt here refuses with exit 12.
cp "$CORE_DIR/lib/scribe-prose-patterns.sh" "$WORKDIR/.claude/scripts/lib/scribe-prose-patterns.sh"
chmod +x "$WORKDIR"/.claude/scripts/*.sh

# g29_build_source_and_extensions: a throwaway git repo standing in for the source store, plus a
# FRESH .claude-extensions.json (source_git_head already matches current HEAD) -- representing
# "the deploy has landed" the same way test-postflight-deploy-gate.sh's own
# build_source_and_extensions does, but rooted under $WORKDIR (this suite's own PROJECT_ROOT) so
# update-task-status.sh's PHASE 0.5 gate resolves it. Distinct from this suite's PRE-EXISTING
# G11_SOURCE_ROOT ($WORKDIR/agent-system/extensions/core, the deploy LEDGER's own hash-scope
# root) -- deliberately never populated here, so deploy_ledger_hash_state stays CANNOTVERIFY and
# every arm below falls through to "run" on ledger grounds alone, independent of the
# deploy_pending override this group is actually testing.
G29_SRC_REPO=""
g29_build_source_and_extensions() {
  G29_SRC_REPO="$WORKDIR/g29-source-repo"
  rm -rf "$G29_SRC_REPO"
  mkdir -p "$G29_SRC_REPO/agent-system/extensions/core/scripts"
  git init -q "$G29_SRC_REPO"
  git -C "$G29_SRC_REPO" config user.email "test@example.com"
  git -C "$G29_SRC_REPO" config user.name "Test"
  echo "v1" > "$G29_SRC_REPO/agent-system/extensions/core/scripts/foo.sh"
  git -C "$G29_SRC_REPO" add agent-system/extensions/core/scripts/foo.sh
  git -C "$G29_SRC_REPO" commit -q -m "initial"
  local head
  head="$(git -C "$G29_SRC_REPO" log -1 --format=%H -- agent-system/extensions/core/scripts/foo.sh)"
  cat > "$WORKDIR/.claude-extensions.json" <<EOF
{"version":"1.0.0","extensions":{"core":{"version":"1.0.0","source_dir":"${G29_SRC_REPO}/agent-system/extensions/core","source_git_head":"${head}"}}}
EOF
}
g29_build_source_and_extensions

# g29_write_task_fixture <task_num> <project_name> <deploy_pending:true|false> <modified_files_json>
# [with_summary:true|false, default true] -- an "implementing" candidate directory with a fully
# COMPLETED plan (so reconcile-task-status.sh's own --phase-check=refuse never refuses the
# promotion) and, when with_summary=true, a summary artifact plus a `.orchestrator-handoff.json`
# reporting `implemented` (so reconcile actually promotes rather than no-op'ing). with_summary=
# false fixtures the "reconcile cannot conclude" residual path Group 3's freeze exists for.
g29_write_task_fixture() {
  local num="$1" pname="$2" dp="$3" mf="$4" with_summary="${5:-true}"
  local padded task_dir
  padded=$(printf "%03d" "$num")
  task_dir="$WORKDIR/specs/${padded}_${pname}"
  rm -rf "$task_dir"
  mkdir -p "$task_dir/plans"
  cat > "$task_dir/plans/01_fixture-plan.md" <<'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: Only phase [COMPLETED]
PLANEOF
  if [ "$with_summary" = "true" ]; then
    mkdir -p "$task_dir/summaries"
    echo "fixture summary" > "$task_dir/summaries/01_fixture-summary.md"
    cat > "$task_dir/.orchestrator-handoff.json" <<'HOFEOF'
{"status": "implemented", "phases_completed": 1, "phases_total": 1}
HOFEOF
  fi
  local dp_json=""
  if [ "$dp" = "true" ]; then
    dp_json=', "deploy_pending": true, "deploy_pending_reason": "postflight completion-deploy gate refused (exit 6): modified_files overlap agent-system/extensions/** and the deploy is stale"'
  fi
  cat > "$task_dir/.return-meta.json" <<EOF
{"status": "implemented", "modified_files": ${mf}${dp_json}}
EOF
}

# g29_seed_state_and_mt <session> <cmf_json> <task_num> <project_name> <status> [<task_num2> <project_name2> <status2> ...]
# -- writes state.json with one or more active_projects and a fresh mt_state file naming every
# given task_num in .task_numbers, clearing lock dirs and the durable deploy ledger.
g29_seed_state_and_mt() {
  local session="$1" cmf="$2"; shift 2
  local projects="[]" tns="[]"
  while [ "$#" -ge 3 ]; do
    local n="$1" p="$2" s="$3"; shift 3
    # Distinct, disjoint file_scope per seeded candidate (NOT an empty array) -- this helper can
    # seed 2+ candidates into one batch (see Arm C below), and an empty/absent file_scope shared
    # by 2+ non-exempt candidates in one cycle now triggers the absent_file_scope in-batch defer
    # (orchestrate-batch-admit.sh's v6 admission posture). None of this group's assertions concern
    # file_scope content, so a synthetic per-task path avoids that collision without changing what
    # any Arm actually tests.
    projects=$(jq -n -c --argjson prev "$projects" --argjson n "$n" --arg p "$p" --arg s "$s" \
      '$prev + [{project_number: $n, project_name: $p, task_type: "general", status: $s, description: "g29 fixture", dependencies: [], file_scope: [("specs/g29-synthetic-scope/" + ($n|tostring))]}]')
    tns=$(jq -n -c --argjson prev "$tns" --argjson n "$n" '$prev + [$n]')
  done
  jq -n --argjson ap "$projects" '{active_projects: $ap}' > "$STATE_FILE"
  reset_lock_dirs
  rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-${session}.json"
  rm -f "$WORKDIR/specs/.orchestrator-deploy-ledger.json"
  # Group 11 hygiene, applied here too (per-group hygiene convention this file already follows):
  # a leftover call-count marker from Group 11's own many cases must never leak into this new
  # group's fresh write_g11_verify_stub/write_g11_deploy_headless_stub invocations below.
  rm -f "$G11_CALL_MARKER" "$G11_DEPLOY_CALL_MARKER"
  jq -n --argjson tn "$tns" --argjson cmf "$cmf" '{task_numbers: $tn, cycle_modified_files: $cmf}' \
    > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-${session}.json"
}

# ── Arm A (dispatch verification item 1): the defect, resolved -- a deploy-pending candidate with
# a complete summary+handoff converges to 'completed' WITHIN A SINGLE RUN, via the post-deploy
# reconcile pass, with ZERO implement dispatch rows ever derived for it. ────────────────────────
g29_seed_state_and_mt "g29_a" '[".claude/scripts/orchestrate-cycle-plan.sh"]' 9201 "g29_arm_a" "implementing"
g29_write_task_fixture 9201 "g29_arm_a" "true" '["agent-system/extensions/core/scripts/foo.sh"]' "true"
write_g11_verify_stub "" "" 0
write_g11_deploy_headless_stub 0
run_sut --session g29_a --no-plan-cache -- 9201
if [[ "$LAST_STDERR" == *"post-deploy reconcile for task #9201"*"promoted"* ]]; then  # task-ref-ok test fixture asserting exact literal orchestrator stderr wording
  common_test_pass "Arm A: the post-deploy reconcile line fires and reports 'promoted'"
else
  common_test_fail "Arm A: expected a promoted post-deploy reconcile line on stderr, got: $LAST_STDERR"
fi
a_status="$(jq -r '.active_projects[] | select(.project_number == 9201) | .status' "$STATE_FILE")"
if [ "$a_status" = "completed" ]; then
  common_test_pass "Arm A: candidate #9201's state.json status becomes 'completed' within this single run"
else
  common_test_fail "Arm A: expected status 'completed', got '$a_status'"
fi
if [ "$(jqf '.dispatch | map(select(.task == 9201 and .phase == "implement")) | length')" = "0" ]; then
  common_test_pass "Arm A: zero implement dispatch rows are emitted for candidate #9201"
else
  common_test_fail "Arm A: an implement dispatch row was unexpectedly emitted for candidate #9201 (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r '.deploy_pending // "absent"' "$WORKDIR/specs/9201_g29_arm_a/.return-meta.json")" = "absent" ]; then
  common_test_pass "Arm A: deploy_pending is cleared from .return-meta.json after the promotion"
else
  common_test_fail "Arm A: deploy_pending was not cleared from .return-meta.json after the promotion"
fi

# ── Arm B (dispatch verification item 2): guard still live -- a candidate with a complete plan
# and NO deploy_pending marker that genuinely re-derives an identical implement dispatch across
# two cycles is still halted, exactly as Group 28 already establishes for the research phase. ───
g29_seed_state_and_mt "g29_b" '[]' 9202 "g29_arm_b" "implementing"
g29_write_task_fixture 9202 "g29_arm_b" "false" '[]' "false"
run_sut --session g29_b --no-plan-cache -- 9202
if [ "$(jqf '.dispatch | map(select(.task == 9202 and .phase == "implement")) | length')" = "1" ]; then
  common_test_pass "Arm B: cycle 1 dispatches the non-deploy-pending candidate normally"
else
  common_test_fail "Arm B: cycle 1 did not dispatch candidate #9202 (stdout: $LAST_STDOUT)"
fi
run_sut --session g29_b --no-plan-cache -- 9202
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.blocked | map(select(.task == 9202)) | length')" = "1" ]; then
  common_test_pass "Arm B: cycle 2 (identical content, no deploy_pending marker) is halted -- guard fully live"
else
  common_test_fail "Arm B: expected cycle 2 to halt candidate #9202, got: $LAST_STDOUT"
fi
if [[ "$LAST_STDERR" == *"IDENTICAL DISPATCH HALT: task #9202"* ]]; then  # task-ref-ok test fixture asserting exact literal orchestrator stderr wording
  common_test_pass "Arm B: the IDENTICAL DISPATCH HALT notice fires on stderr"
else
  common_test_fail "Arm B: expected the IDENTICAL DISPATCH HALT notice for candidate #9202, got: $LAST_STDERR"
fi

# ── Arm C (streak-freeze, per-candidate scope): a two-candidate fixture where only ONE carries
# deploy_pending:true, on a path where reconcile cannot conclude (no summary artifact -> no-op,
# never a promotion, so neither candidate leaves 'implementing'). Two identical cycles: the
# deploy-pending candidate's streak is frozen (never halted); the sibling WITHOUT the marker
# halts normally -- proving the freeze reads the candidate's OWN marker, never a batch-wide
# signal. ─────────────────────────────────────────────────────────────────────────────────────
g29_seed_state_and_mt "g29_c" '[]' \
  9203 "g29_arm_c_dp" "implementing" \
  9204 "g29_arm_c_plain" "implementing"
g29_write_task_fixture 9203 "g29_arm_c_dp" "true" '["agent-system/extensions/core/scripts/foo.sh"]' "false"
g29_write_task_fixture 9204 "g29_arm_c_plain" "false" '[]' "false"
run_sut --session g29_c --no-plan-cache -- 9203 9204
c_dispatch_count_1=$(jqf '.dispatch | length')
if [ "$c_dispatch_count_1" = "2" ]; then
  common_test_pass "Arm C: cycle 1 dispatches both candidates normally"
else
  common_test_fail "Arm C: cycle 1 expected 2 dispatch rows, got $c_dispatch_count_1 (stdout: $LAST_STDOUT)"
fi
mt_c="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g29_c.json"
c_streak_9203_after_1=$(jq -r '.identical_dispatch_streak["9203"] // 0' "$mt_c")

run_sut --session g29_c --no-plan-cache -- 9203 9204
if [ "$(jqf '.dispatch | map(select(.task == 9203 and .phase == "implement")) | length')" = "1" ]; then
  common_test_pass "Arm C: cycle 2 still dispatches the deploy-pending candidate #9203 -- not halted by the freeze"
else
  common_test_fail "Arm C: candidate #9203 was unexpectedly halted or missing from dispatch (stdout: $LAST_STDOUT)"
fi
c_streak_9203_after_2=$(jq -r '.identical_dispatch_streak["9203"] // 0' "$mt_c")
if [ "$c_streak_9203_after_2" = "$c_streak_9203_after_1" ]; then
  common_test_pass "Arm C: candidate #9203's identical_dispatch_streak is unchanged by the second identical cycle (frozen at $c_streak_9203_after_1)"
else
  common_test_fail "Arm C: expected identical_dispatch_streak unchanged at $c_streak_9203_after_1, got $c_streak_9203_after_2"
fi
if [[ "$LAST_STDERR" == *"task #9203 implement content matches the previous one, but the task is deploy-pending"* ]]; then  # task-ref-ok test fixture asserting exact literal orchestrator stderr wording
  common_test_pass "Arm C: the distinct streak-freeze stderr notice fires for candidate #9203"
else
  common_test_fail "Arm C: expected the streak-freeze notice for candidate #9203, got: $LAST_STDERR"
fi
if [ "$(jqf '.dispatch | map(select(.task == 9204)) | length')" = "0" ] && \
   [ "$(jqf '.blocked | map(select(.task == 9204)) | length')" = "1" ]; then
  common_test_pass "Arm C: the sibling WITHOUT a deploy_pending marker (candidate #9204) still halts normally"
else
  common_test_fail "Arm C: expected candidate #9204 to halt on cycle 2 same as Arm B, got: $LAST_STDOUT"
fi

# ── Arm D (marker clearing closes the freeze): simulates the POST-clearing state Phase 1's
# chokepoint produces (deploy_pending absent, as Arm A already proved it ends up) directly on a
# fresh candidate fixture -- a genuine implement-phase promotion is terminal (candidate #9201
# above is now 'completed' and cannot be re-dispatched to demonstrate a REPEAT), so this arm
# isolates the guard's own post-clearing behavior instead: with no deploy_pending marker at all
# (the same state Phase 1 leaves behind), two genuinely identical cycles halt exactly like Arm B
# -- proving the freeze does not persist past the episode that set it. ──────────────────────────
g29_seed_state_and_mt "g29_d" '[]' 9205 "g29_arm_d" "implementing"
g29_write_task_fixture 9205 "g29_arm_d" "false" '[]' "false"
run_sut --session g29_d --no-plan-cache -- 9205
run_sut --session g29_d --no-plan-cache -- 9205
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.blocked | map(select(.task == 9205)) | length')" = "1" ]; then
  common_test_pass "Arm D: once deploy_pending is absent (the post-clearing state), a genuine identical-dispatch repeat halts normally"
else
  common_test_fail "Arm D: expected candidate #9205 to halt on cycle 2 with no deploy_pending marker present, got: $LAST_STDOUT"
fi

# ── Arm E (dispatch verification item 3, negative control): failure path -- deploy-headless.sh
# exits 1 (branch (a), the deploy did NOT land) with a deploy_pending candidate present. No
# reconcile line may fire (nothing was actually deployed) and the candidate's status must be left
# unchanged. ──────────────────────────────────────────────────────────────────────────────────
g29_seed_state_and_mt "g29_e" '[".claude/scripts/orchestrate-cycle-plan.sh"]' 9206 "g29_arm_e" "implementing"
g29_write_task_fixture 9206 "g29_arm_e" "true" '["agent-system/extensions/core/scripts/foo.sh"]' "true"
write_g11_verify_stub "" "" 0
write_g11_deploy_headless_stub 1
run_sut --session g29_e --no-plan-cache -- 9206
if [[ "$LAST_STDERR" != *"post-deploy reconcile for task #9206"* ]]; then  # task-ref-ok test fixture asserting exact literal orchestrator stderr wording
  common_test_pass "Arm E: no post-deploy reconcile line fires when the deploy itself did not land"
else
  common_test_fail "Arm E: an unexpected post-deploy reconcile line fired despite deploy-headless.sh exit 1, got: $LAST_STDERR"
fi
e_status="$(jq -r '.active_projects[] | select(.project_number == 9206) | .status' "$STATE_FILE")"
if [ "$e_status" = "implementing" ]; then
  common_test_pass "Arm E: candidate #9206's status is left unchanged (still implementing) when the deploy did not land"
else
  common_test_fail "Arm E: expected status 'implementing' unchanged, got '$e_status'"
fi

# ── Arm F (dispatch verification item 4 -- NEW: batch ledger + scoped commit): a post-deploy
# reconcile promotion must ALSO (i) append the promoted task number to the multi-state file's own
# `.completed_tasks` accumulator -- the array skill-orchestrate/SKILL.md's Move 4 derives its
# `### Succeeded` table and `.dispatch/` cleanup set from -- and (ii) commit its own
# `specs/state.json` + `specs/TODO.md` transition via `git-commit-scoped.sh` before this SAME
# invocation can stop on `all_terminal` with no intervening postflight. Neither is exercised by
# Arm A above (same promotion, but no git repository and no ledger assertion), which is exactly
# why this is a separate arm rather than an addition to Arm A.
#
# $WORKDIR is made a REAL git repository SCOPED TO THIS ARM ONLY (git init here, `rm -rf
# "$WORKDIR/.git"` at the arm's end below) so Groups 31-33b after it see the same non-git sandbox
# they always have -- mirroring test-orchestrate-cycle-postflight.sh:86-121's own git-fixture
# precedent, not introducing a new one.
g29_seed_state_and_mt "g29_f" '[".claude/scripts/orchestrate-cycle-plan.sh"]' 9207 "g29_arm_f" "implementing"
g29_write_task_fixture 9207 "g29_arm_f" "true" '["agent-system/extensions/core/scripts/foo.sh"]' "true"
( cd "$WORKDIR" && git init -q && git config user.email "test@example.com" && git config user.name "Test" )
# g29-source-repo is a NESTED git repository (its own .git/, created by
# g29_build_source_and_extensions above) sitting directly under $WORKDIR; `git add specs .claude`
# never traverses into it (it is outside both pathspecs), so no exclusion is needed in practice --
# named here only because the originating task called for confirming that, not because it fired.
( cd "$WORKDIR" && git add specs .claude >/dev/null 2>&1 && git commit -q -m "g29 arm f fixture" >/dev/null 2>&1 )
g29_f_before_head="$(cd "$WORKDIR" && git rev-parse HEAD)"

write_g11_verify_stub "" "" 0
write_g11_deploy_headless_stub 0
run_sut --session g29_f --no-plan-cache -- 9207

# Baseline (same shape as Arm A): the promotion itself must still fire and land, independent of
# the new ledger/commit assertions below -- so a RED result on those is attributable to the
# missing ledger-append/commit, never to a broken fixture.
if [[ "$LAST_STDERR" == *"post-deploy reconcile for task #9207"*"promoted"* ]]; then  # task-ref-ok test fixture asserting exact literal orchestrator stderr wording
  common_test_pass "Arm F: the post-deploy reconcile line fires and reports 'promoted' (baseline)"
else
  common_test_fail "Arm F: expected a promoted post-deploy reconcile line on stderr, got: $LAST_STDERR"
fi
f_status="$(jq -r '.active_projects[] | select(.project_number == 9207) | .status' "$STATE_FILE")"
if [ "$f_status" = "completed" ]; then
  common_test_pass "Arm F: candidate #9207's state.json status becomes 'completed' within this single run (baseline)"
else
  common_test_fail "Arm F: expected status 'completed', got '$f_status' (baseline)"
fi

# NEW assertion (i): the batch ledger reflects the promotion.
mt_f="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g29_f.json"
if jq -e '(.completed_tasks // []) | index(9207) != null' "$mt_f" >/dev/null 2>&1; then
  common_test_pass "Arm F: candidate #9207 is appended to the batch's .completed_tasks ledger"
else
  common_test_fail "Arm F: expected 9207 in .completed_tasks, got: $(jq -c '.completed_tasks // []' "$mt_f" 2>/dev/null)"
fi

# NEW assertion (ii): the promotion issues its own scoped commit -- HEAD must advance.
g29_f_after_head="$(cd "$WORKDIR" && git rev-parse HEAD)"
if [ "$g29_f_before_head" != "$g29_f_after_head" ]; then
  common_test_pass "Arm F: the promotion's own scoped commit advances HEAD"
else
  common_test_fail "Arm F: expected HEAD to advance from the promotion's own commit, still at $g29_f_before_head"
fi

# NEW assertion (iii): no uncommitted completion transition is left behind.
g29_f_porcelain="$(cd "$WORKDIR" && git status --porcelain -- specs/state.json specs/TODO.md)"
if [ -z "$g29_f_porcelain" ]; then
  common_test_pass "Arm F: no uncommitted residue in specs/state.json or specs/TODO.md after the promotion"
else
  common_test_fail "Arm F: expected no uncommitted residue, got: $g29_f_porcelain"
fi

# ── Arm G (this task's own acceptance fixture -- checkpoint branch (c), self-attribution
# screen): TWO deploy-pending candidates in the SAME batch. #9208's own modified_files names an
# unregistered scripts/tests/test-*.sh that is EXACTLY the Rule Q FINDING both pre- and post-
# redeploy snapshots report (so branch (c), the temporally-pre-existing path, is the branch under
# test -- write_g11_verify_stub's post arg is "", meaning the 2nd call echoes the SAME pre line,
# making new_findings empty by construction). #9209's modified_files names something unrelated.
# Expected: the batch is NOT deferred (branch (c)'s batch-level verdict is unchanged); #9208 is
# WITHHELD from post_deploy_reconcile_json (stays 'implementing'); #9209 -- despite being in the
# very same batch and the very same verify_deploy_baseline_notices entry -- still reconciles to
# 'completed', proving the screen is per-task self-attribution, never a batch-wide defer. ───────
G29_ARM_G_RULEQ_FINDING='FINDING gate3 [core] FAIL: script file on disk NOT in provides.scripts: scripts/tests/test-g29-arm-g.sh'
g29_seed_state_and_mt "g29_g" '[".claude/scripts/orchestrate-cycle-plan.sh"]' \
  9208 "g29_arm_g_self" "implementing" \
  9209 "g29_arm_g_sibling" "implementing"
g29_write_task_fixture 9208 "g29_arm_g_self" "true" \
  '["agent-system/extensions/core/scripts/tests/test-g29-arm-g.sh"]' "true"
g29_write_task_fixture 9209 "g29_arm_g_sibling" "true" '["lua/neotex/core/options.lua"]' "true"
write_g11_verify_stub "$G29_ARM_G_RULEQ_FINDING" "" 1
write_g11_deploy_headless_stub 3
run_sut --session g29_g --no-plan-cache -- 9208 9209
mt_g="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g29_g.json"
if [ "$(jq -r '.deferred_deploy_checkpoint | length' "$mt_g" 2>/dev/null)" = "0" ]; then
  common_test_pass "Arm G: the batch is NOT deferred (branch (c)'s own batch-level verdict is unchanged)"
else
  common_test_fail "Arm G: batch was unexpectedly deferred (mt_state: $(cat "$mt_g" 2>/dev/null))"
fi
g_status_9208="$(jq -r '.active_projects[] | select(.project_number == 9208) | .status' "$STATE_FILE")"
if [ "$g_status_9208" = "implementing" ]; then
  common_test_pass "Arm G: self-attributed candidate #9208 is WITHHELD -- stays 'implementing', not promoted"
else
  common_test_fail "Arm G: expected #9208 to stay 'implementing' (withheld), got '$g_status_9208'"
fi
g_status_9209="$(jq -r '.active_projects[] | select(.project_number == 9209) | .status' "$STATE_FILE")"
if [ "$g_status_9209" = "completed" ]; then
  common_test_pass "Arm G: the non-self-attributed sibling #9209, in the SAME batch, still reconciles to 'completed'"
else
  common_test_fail "Arm G: expected sibling #9209 to reconcile to 'completed', got '$g_status_9209'"
fi
if [ "$(jq -r '.verify_deploy_baseline_notices[-1].self_attributed_withheld | index(9208) != null' "$mt_g" 2>/dev/null)" = "true" ]; then
  common_test_pass "Arm G: the baseline notice names #9208 in self_attributed_withheld"
else
  common_test_fail "Arm G: expected #9208 in the baseline notice's self_attributed_withheld (mt_state: $(cat "$mt_g" 2>/dev/null))"
fi
if [ "$(jq -r '.verify_deploy_baseline_notices[-1].self_attribution_notices | map(select(.task == 9208)) | length' "$mt_g" 2>/dev/null)" = "1" ]; then
  common_test_pass "Arm G: the baseline notice's self_attribution_notices names #9208's attributing finding"
else
  common_test_fail "Arm G: expected exactly one self_attribution_notices entry for #9208 (mt_state: $(cat "$mt_g" 2>/dev/null))"
fi
if [ "$(jq -r '.deploy_pending // "absent"' "$WORKDIR/specs/9209_g29_arm_g_sibling/.return-meta.json")" = "absent" ]; then
  common_test_pass "Arm G: deploy_pending is cleared from #9209's .return-meta.json after its promotion"
else
  common_test_fail "Arm G: deploy_pending was not cleared from #9209's .return-meta.json"
fi
if [ "$(jq -r '.deploy_pending // "absent"' "$WORKDIR/specs/9208_g29_arm_g_self/.return-meta.json")" = "true" ]; then
  common_test_pass "Arm G: deploy_pending remains true on #9208's .return-meta.json (withheld, not promoted, not cleared)"
else
  common_test_fail "Arm G: expected deploy_pending to remain true on #9208's .return-meta.json (withheld)"
fi

# Arm G negative control -- SELF_ATTRIBUTION_GATE_MODE=off restores the exact pre-screen
# behavior at this call site: the escape hatch this task's plan names as the live rollback.
g29_seed_state_and_mt "g29_g_off" '[".claude/scripts/orchestrate-cycle-plan.sh"]' \
  9210 "g29_arm_g_off" "implementing"
g29_write_task_fixture 9210 "g29_arm_g_off" "true" \
  '["agent-system/extensions/core/scripts/tests/test-g29-arm-g.sh"]' "true"
write_g11_verify_stub "$G29_ARM_G_RULEQ_FINDING" "" 1
write_g11_deploy_headless_stub 3
SELF_ATTRIBUTION_GATE_MODE=off run_sut --session g29_g_off --no-plan-cache -- 9210
g_off_status_9210="$(jq -r '.active_projects[] | select(.project_number == 9210) | .status' "$STATE_FILE")"
if [ "$g_off_status_9210" = "completed" ]; then
  common_test_pass "Arm G (off mode): SELF_ATTRIBUTION_GATE_MODE=off restores the pre-screen behavior -- #9210 promotes despite self-attribution"
else
  common_test_fail "Arm G (off mode): expected #9210 to promote under mode=off, got '$g_off_status_9210'"
fi

# Arm-scoped git repo teardown -- Groups 31-33b below must see the same non-git $WORKDIR they
# always have.
rm -rf "$WORKDIR/.git"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Shared setup for Groups 31-32: stage the orchestrate-build-dispatch.sh and update-task-status.sh
# stubs once, reused by both groups below. (The per-dispatch working-tree isolation layer these
# groups used to also exercise here -- its selection predicate, the dispatch[] row isolation/
# worktree_path fields, and its own worktree-provisioning-script stub -- has been removed; see the
# isolation-removal decision record under specs/decisions/. These two stubs are the only ones
# Groups 31/32 still depend on.)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
SHARED_BUILD_ARGV_LOG="$WORKDIR/shared-build-dispatch-argv.log"
: > "$SHARED_BUILD_ARGV_LOG"
# Real Identity-bearing file (see Group 4/5's stub comment for why).
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$SHARED_BUILD_ARGV_LOG"
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"

cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 31: contended-path manifest producer -- build_contended_manifest. Reuses the shared
# orchestrate-build-dispatch.sh/update-task-status.sh stubs staged immediately above.
#
# IMPORTANT DISCOVERY, recorded here so a future maintainer does not "fix" these fixtures back to
# the plan's literal wording: orchestrate-batch-admit.sh's PRE-EXISTING in_batch file_scope
# collision check (lib/file-scope-overlap.sh's scopes_overlap_first -- exact-string match OR
# either side a literal directory-prefix of the other) ALREADY, unconditionally, defers one of any
# two same-cycle candidates whose declared file_scope entries are identical or in a true
# directory/ancestor relationship -- confirmed empirically (an earlier draft of this group used
# exactly those two fixture shapes and both were silently reduced to a 1-task cycle by admission
# before ever reaching build_contended_manifest). That check has NO override for in_batch pairs
# (--allow-scope-collision only lifts a cross_batch collision -- see this script's own admission
# call site). So "two tasks sharing an identical path" and "a true directory entry covering a
# sibling's file" are BOTH already unreachable live scenarios for THIS manifest, by construction --
# a second, independent layer would-be redundant there. What is NOT caught by that check, by its
# own documented design (`is_glob_entry`'s comment: "invisible to the symmetric Overlap predicate
# ... by design"), is a GLOB entry on one side: scopes_overlap_first compares declared strings
# opaquely and never expands a glob, so a glob-vs-concrete-path pair sails through admission
# un-deferred even when the glob would, in practice, match the sibling's file. THIS is the live,
# reachable gap build_contended_manifest exists to close (Option 3(ii) is explicitly "cheaper than
# worktree isolation" precisely because most of the collision surface is already handled upstream;
# only the glob blind spot needs a second layer). Cases A/B below exercise that reachable gap
# end-to-end; a standalone Case G unit-tests the directory-containment branch of `_paths_contend`
# directly (Group 27's extraction precedent: `sed`-lift the function from $SUT_SRC and invoke it
# in a bare `bash -c`), proving that branch is correct even though live traffic never reaches it
# through this integration path.
# =====================================================================================================
common_test_info "Group 31: contended-path manifest producer (build_contended_manifest)"

MANIFEST_DIR="$WORKDIR/specs/.contention-manifest"

# Case A: a glob entry on one task and a concrete path on another -- DIFFERENT literal strings,
# so admission's Overlap predicate cannot see it (glob-blind by design), but the glob matches the
# sibling's concrete file, so it genuinely contends. Live-reachable: both tasks admit together.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3101, "project_name": "g31_glob_a", "task_type": "general", "status": "implementing", "description": "declares a glob", "dependencies": [], "file_scope": ["docs/glob/*.md"]},
    {"project_number": 3102, "project_name": "g31_glob_b", "task_type": "general", "status": "implementing", "description": "declares a concrete file the glob matches", "dependencies": [], "file_scope": ["docs/glob/target.md"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g31a -- 3101 3102
g31a_dispatched=$(jqf '.dispatch | length')
if [ "$g31a_dispatched" = "2" ]; then
  common_test_pass "Case A: both candidates admit together (glob-vs-concrete is invisible to admission's Overlap predicate)"
else
  common_test_fail "Case A: expected both candidates admitted (glob blind spot), got $g31a_dispatched dispatched (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi
g31a_manifest="$MANIFEST_DIR/g31a.json"
if [ -f "$g31a_manifest" ]; then
  common_test_pass "Case A: manifest file written for the glob-vs-concrete cycle"
else
  common_test_fail "Case A: expected manifest file at $g31a_manifest (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi
# Row order is not asserted (bash associative-array key iteration order is unspecified) --
# each row is looked up by its own .path instead of comparing the whole array positionally.
a_glob_row=$(jq -c '.contended[] | select(.path == "docs/glob/*.md")' "$g31a_manifest" 2>/dev/null)
a_file_row=$(jq -c '.contended[] | select(.path == "docs/glob/target.md")' "$g31a_manifest" 2>/dev/null)
if [ "$a_glob_row" = '{"path":"docs/glob/*.md","tasks":[3101,3102],"granularity":"glob"}' ]; then
  common_test_pass "Case A: the glob entry (docs/glob/*.md) lists both tasks, granularity=glob"
else
  common_test_fail "Case A: unexpected glob row: $a_glob_row"
fi
if [ "$a_file_row" = '{"path":"docs/glob/target.md","tasks":[3101,3102],"granularity":"file"}' ]; then
  common_test_pass "Case A: the concrete file it matches also lists both tasks, granularity=file"
else
  common_test_fail "Case A: unexpected file row: $a_file_row"
fi
a_contended_count=$(jq '.contended | length' "$g31a_manifest" 2>/dev/null)
if [ "$a_contended_count" = "2" ]; then
  common_test_pass "Case A: exactly two contended rows (the glob entry and the file entry), each exactly once"
else
  common_test_fail "Case A: expected exactly 2 contended rows, got $a_contended_count"
fi

# Case B: same glob-blind-spot shape, this time framed as a "family of files" glob standing in for
# a coarse/directory-style declaration (the plan's own vocabulary: "a directory/glob entry
# contends with any path beneath it") -- a distinct pair of tasks and paths from Case A, still
# live-reachable end to end.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3103, "project_name": "g31_family_glob", "task_type": "general", "status": "implementing", "description": "declares a family-of-files glob", "dependencies": [], "file_scope": ["lib/config/*"]},
    {"project_number": 3104, "project_name": "g31_family_file", "task_type": "general", "status": "implementing", "description": "declares one concrete file the glob covers", "dependencies": [], "file_scope": ["lib/config/settings.md"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g31b -- 3103 3104
g31b_dispatched=$(jqf '.dispatch | length')
if [ "$g31b_dispatched" = "2" ]; then
  common_test_pass "Case B: both candidates admit together (glob-as-coarse-scope is also invisible to admission)"
else
  common_test_fail "Case B: expected both candidates admitted, got $g31b_dispatched dispatched (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi
g31b_manifest="$MANIFEST_DIR/g31b.json"
b_glob_row=$(jq -c '.contended[] | select(.path == "lib/config/*")' "$g31b_manifest" 2>/dev/null)
b_file_row=$(jq -c '.contended[] | select(.path == "lib/config/settings.md")' "$g31b_manifest" 2>/dev/null)
if [ "$b_glob_row" = '{"path":"lib/config/*","tasks":[3103,3104],"granularity":"glob"}' ]; then
  common_test_pass "Case B: the glob entry (lib/config/*) lists both tasks, granularity=glob"
else
  common_test_fail "Case B: unexpected glob row: $b_glob_row"
fi
if [ "$b_file_row" = '{"path":"lib/config/settings.md","tasks":[3103,3104],"granularity":"file"}' ]; then
  common_test_pass "Case B: the concrete file it covers also lists both tasks, granularity=file"
else
  common_test_fail "Case B: unexpected file row: $b_file_row"
fi
b_contended_count=$(jq '.contended | length' "$g31b_manifest" 2>/dev/null)
if [ "$b_contended_count" = "2" ]; then
  common_test_pass "Case B: exactly two contended rows (the glob entry and the file entry), each exactly once"
else
  common_test_fail "Case B: expected exactly 2 contended rows, got $b_contended_count"
fi

# Case C: disjoint scopes -- no manifest entry (and no manifest file at all, since the empty
# result is actively removed rather than written as an empty array).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3105, "project_name": "g31_disjoint_a", "task_type": "general", "status": "implementing", "description": "foo only", "dependencies": [], "file_scope": ["foo/bar.md"]},
    {"project_number": 3106, "project_name": "g31_disjoint_b", "task_type": "general", "status": "implementing", "description": "baz only", "dependencies": [], "file_scope": ["baz/qux.md"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g31c -- 3105 3106
g31c_manifest="$MANIFEST_DIR/g31c.json"
if [ ! -f "$g31c_manifest" ]; then
  common_test_pass "Case C: disjoint file_scope entries produce no manifest file at all"
else
  common_test_fail "Case C: expected no manifest file for disjoint scopes, found: $(cat "$g31c_manifest" 2>/dev/null)"
fi

# Case D: single-task cycle -- no manifest, regardless of file_scope.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3107, "project_name": "g31_solo", "task_type": "general", "status": "implementing", "description": "alone this cycle", "dependencies": [], "file_scope": ["docs/shared.md"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g31d -- 3107
g31d_manifest="$MANIFEST_DIR/g31d.json"
if [ ! -f "$g31d_manifest" ]; then
  common_test_pass "Case D: a single-task cycle writes no manifest file"
else
  common_test_fail "Case D: expected no manifest file for a single-task cycle, found: $(cat "$g31d_manifest" 2>/dev/null)"
fi

# Case E: a former build-heavy (lean4) implement candidate's own declared file_scope now
# PARTICIPATES in contention accounting -- the worktree-isolation exclusion that used to skip such
# a candidate entirely (treating it as having "no shared working copy to contend over") is gone
# under the shared-tree posture, and this is the correctness fix build_contended_manifest's own
# header now documents. A concrete-vs-concrete overlap between the lean4 task and its sibling
# cannot be exercised directly (admission's own PRE-EXISTING in_batch collision check -- see the
# IMPORTANT DISCOVERY note above -- already defers one of any two same-cycle candidates whose
# scopes are identical or in a directory relationship, before build_contended_manifest ever runs),
# so this case keeps the admission-invisible glob pairing Case A already established (the only
# live-reachable way to get two overlapping-scope candidates into the SAME cycle) but puts the
# CONCRETE (non-glob) file on the lean4 side and the glob on its sibling -- the reverse of the
# since-removed isolation case's arrangement. The assertion that matters is the concrete file row:
# it must now list BOTH tasks, proving the lean4 candidate's own file_scope entry is no longer
# skipped.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3108, "project_name": "g31_lean_concrete", "task_type": "lean4", "status": "implementing", "description": "former build-heavy implement candidate, concrete file", "dependencies": [], "file_scope": ["docs/shared2/file.md"]},
    {"project_number": 3109, "project_name": "g31_general_glob", "task_type": "general", "status": "implementing", "description": "sibling declares the glob the lean4 task's file matches", "dependencies": [], "file_scope": ["docs/shared2/*.md"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g31e -- 3108 3109
g31e_manifest="$MANIFEST_DIR/g31e.json"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case E: SUT exits 0 with the former build-heavy candidate and its sibling in the same cycle"
else
  common_test_fail "Case E: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
g31e_dispatched=$(jqf '.dispatch | length')
if [ "$g31e_dispatched" = "2" ]; then
  common_test_pass "Case E: both candidates admit together (glob blind spot, same mechanism as Case A)"
else
  common_test_fail "Case E: expected both candidates admitted, got $g31e_dispatched dispatched (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi
e_concrete_row=$(jq -c '.contended[] | select(.path == "docs/shared2/file.md")' "$g31e_manifest" 2>/dev/null)
if [ "$e_concrete_row" = '{"path":"docs/shared2/file.md","tasks":[3108,3109],"granularity":"file"}' ]; then
  common_test_pass "Case E: the lean4 candidate's own concrete file_scope entry names BOTH tasks -- no longer excluded"
else
  common_test_fail "Case E: expected the lean4 task's concrete entry to name both tasks; got: $e_concrete_row (manifest: $(cat "$g31e_manifest" 2>/dev/null))"
fi
e_glob_row=$(jq -c '.contended[] | select(.path == "docs/shared2/*.md")' "$g31e_manifest" 2>/dev/null)
if [ "$e_glob_row" = '{"path":"docs/shared2/*.md","tasks":[3108,3109],"granularity":"glob"}' ]; then
  common_test_pass "Case E: the sibling's glob entry also names both tasks"
else
  common_test_fail "Case E: unexpected glob row: $e_glob_row"
fi

# Case F: --dry-run writes nothing, even for a 2-task cycle with a glob-vs-concrete pair that
# WOULD be contended live (the manifest producer is only ever called from the live-only half).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3110, "project_name": "g31_dryrun_a", "task_type": "general", "status": "implementing", "description": "would contend live", "dependencies": [], "file_scope": ["docs/dryrun/*.md"]},
    {"project_number": 3111, "project_name": "g31_dryrun_b", "task_type": "general", "status": "implementing", "description": "would contend live", "dependencies": [], "file_scope": ["docs/dryrun/shared.md"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g31f --dry-run -- 3110 3111
g31f_manifest="$MANIFEST_DIR/g31f.json"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case F: --dry-run exits 0 for the would-contend fixture"
else
  common_test_fail "Case F: --dry-run exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ ! -f "$g31f_manifest" ]; then
  common_test_pass "Case F: --dry-run writes no manifest file even though the same fixture would contend live"
else
  common_test_fail "Case F: --dry-run unexpectedly wrote a manifest file: $(cat "$g31f_manifest" 2>/dev/null)"
fi

# Case G (unit-level, Group 27's extraction precedent): the directory-containment branch of
# `_paths_contend` is correct on its own terms, even though admission's pre-existing in_batch
# check means live traffic never reaches it through the integration path above (see this group's
# header comment). Byte-extracts the real function from its own source -- scripts/lib/
# territory-contention-lib.sh, not orchestrate-cycle-plan.sh itself -- since the territory/
# contention helpers were extracted there (see that file's own header for why).
g31g_src="$CORE_DIR/lib/territory-contention-lib.sh"
g31g_fn=$(sed -n '/^_paths_contend() {/,/^}/p' "$g31g_src")
if [ -n "$g31g_fn" ]; then
  common_test_pass "Case G: _paths_contend() found in territory-contention-lib.sh"
else
  common_test_fail "Case G: could not extract _paths_contend() from $g31g_src"
fi
g31g_rc=0
bash -c "$g31g_fn"$'\n''_paths_contend "docs/notes/" "directory" "docs/notes/file.md" "file"' _ || g31g_rc=$?
if [ "$g31g_rc" -eq 0 ]; then
  common_test_pass "Case G: a directory entry contends with a file beneath it (rc=0)"
else
  common_test_fail "Case G: expected rc=0 for a directory containing a file, got rc=$g31g_rc"
fi
g31g_rc2=0
bash -c "$g31g_fn"$'\n''_paths_contend "foo/" "directory" "bar/baz.md" "file"' _ || g31g_rc2=$?
if [ "$g31g_rc2" -eq 1 ]; then
  common_test_pass "Case G: an unrelated directory does not contend with a disjoint file (rc=1)"
else
  common_test_fail "Case G: expected rc=1 for disjoint paths, got rc=$g31g_rc2"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 32: Mode 2 build-heavy co-scheduling admission -- never dispatch two build-heavy implement
# tasks in the same cycle (the isolation-removal decision record under specs/decisions/, "Mode 2
# Ruling"). Reuses the shared orchestrate-build-dispatch.sh/update-task-status.sh stubs staged
# above Group 31, still live in $WORKDIR/.claude/scripts/. Every fixture below declares a DISTINCT,
# disjoint "file_scope" (never an empty array) so NEITHER the pre-existing in-batch
# file_scope_collision check NOR the absent_file_scope in-batch defer (orchestrate-batch-admit.sh's
# v6 admission posture -- an empty/absent file_scope shared by 2+ non-exempt co-dispatched
# candidates now defers on its own) can be what fires here -- this group's own build-heavy rule is,
# by construction, the only thing that can produce these deferred rows.
# =====================================================================================================
common_test_info "Group 32: Mode 2 build-heavy co-scheduling admission (never two build-heavy implement tasks per cycle)"

# write_g32_metrics <project_number> <project_name> -- writes stdin as a synthetic
# specs/{NNN}_{project_name}/metrics.jsonl fixture, matching task_lookup_dir()'s own
# zero-padding and the real dispatch-metrics.sh schema's field names (phase, wall_clock_seconds).
# Used by cases (v)-(xii) below to exercise the measured co-scheduling signal
# (task-classification-lib.sh's build_heavy_measure_signal()), introduced after the original
# cases (i)-(iv) above, which deliberately create NO task directory (exercising the conservative
# no-history fallback instead).
write_g32_metrics() {
  local project_number="$1" project_name="$2" padded dir
  padded=$(printf "%03d" "$project_number")
  dir="$WORKDIR/specs/${padded}_${project_name}"
  mkdir -p "$dir"
  cat > "$dir/metrics.jsonl"
}

# Case (i): two build-heavy implement candidates (lean4 + cslib) in one cycle, both file_scope: [].
# Exactly one dispatches, the other defers with the new rule's own named reason -- never the
# file_scope_collision string, since no file_scope overlap exists.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3201, "project_name": "g32_lean_implement", "task_type": "lean4", "status": "implementing", "description": "build-heavy candidate A", "dependencies": [], "file_scope": ["specs/g32-scope/3201"]},
    {"project_number": 3202, "project_name": "g32_cslib_implement", "task_type": "cslib", "status": "implementing", "description": "build-heavy candidate B", "dependencies": [], "file_scope": ["specs/g32-scope/3202"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g32a --dry-run -- 3201 3202
g32a_dispatched=$(jqf '.dispatch | length')
g32a_deferred=$(jqf '.deferred | length')
if [ "$g32a_dispatched" = "1" ] && [ "$g32a_deferred" = "1" ]; then
  common_test_pass "Case (i): two build-heavy implement candidates in one cycle -> 1 dispatch + 1 deferred"
else
  common_test_fail "Case (i): expected 1 dispatch/1 deferred, got dispatch=$g32a_dispatched deferred=$g32a_deferred (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi
g32a_reason=$(jqf '.deferred[0].reason')
if echo "$g32a_reason" | grep -q "build-heavy implement co-scheduling"; then
  common_test_pass "Case (i): deferred row carries the new rule's own named reason"
else
  common_test_fail "Case (i): deferred reason does not mention the new rule (reason: '$g32a_reason')"
fi
if ! echo "$g32a_reason" | grep -qi "file_scope"; then
  common_test_pass "Case (i): deferred reason is NOT the file_scope_collision string (confirms the new rule fired, not the pre-existing check)"
else
  common_test_fail "Case (i): deferred reason unexpectedly mentions file_scope (reason: '$g32a_reason')"
fi

# Case (ii): one build-heavy (lean4) + one ordinary implement candidate -- both dispatch, unchanged.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3203, "project_name": "g32_lean_implement_2", "task_type": "lean4", "status": "implementing", "description": "build-heavy candidate", "dependencies": [], "file_scope": ["specs/g32-scope/3203"]},
    {"project_number": 3204, "project_name": "g32_general_implement", "task_type": "general", "status": "implementing", "description": "ordinary implement candidate", "dependencies": [], "file_scope": ["specs/g32-scope/3204"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g32b --dry-run -- 3203 3204
g32b_dispatched=$(jqf '.dispatch | length')
g32b_deferred=$(jqf '.deferred | length')
if [ "$g32b_dispatched" = "2" ] && [ "$g32b_deferred" = "0" ]; then
  common_test_pass "Case (ii): one build-heavy + one ordinary implement candidate -> both dispatch, unchanged"
else
  common_test_fail "Case (ii): expected 2 dispatch/0 deferred, got dispatch=$g32b_dispatched deferred=$g32b_deferred (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi

# Case (iii): two build-heavy candidates in DIFFERENT phases (one implementing, one researched/plan)
# -- both dispatch, confirming the rule is implement-phase-scoped (a plan dispatch does not build).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3205, "project_name": "g32_lean_implement_3", "task_type": "lean4", "status": "implementing", "description": "build-heavy implement-phase candidate", "dependencies": [], "file_scope": ["specs/g32-scope/3205"]},
    {"project_number": 3206, "project_name": "g32_cslib_plan", "task_type": "cslib", "status": "researched", "description": "build-heavy plan-phase candidate", "dependencies": [], "file_scope": ["specs/g32-scope/3206"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g32c --dry-run -- 3205 3206
g32c_dispatched=$(jqf '.dispatch | length')
g32c_deferred=$(jqf '.deferred | length')
if [ "$g32c_dispatched" = "2" ] && [ "$g32c_deferred" = "0" ]; then
  common_test_pass "Case (iii): two build-heavy candidates in different phases -> both dispatch (implement-phase scoping)"
else
  common_test_fail "Case (iii): expected 2 dispatch/0 deferred, got dispatch=$g32c_dispatched deferred=$g32c_deferred (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi

# Case (iv): Case (i)'s own fixture, run once under --dry-run and once live -- the deferred
# reason strings must be byte-for-byte identical, and both runs dispatch exactly 1 candidate. The
# shared bucketing loop produces this decision identically in both modes by construction (no
# second row builder exists for it), so this case is the behavioral proof of that claim.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3207, "project_name": "g32_lean_parity", "task_type": "lean4", "status": "implementing", "description": "parity candidate A", "dependencies": [], "file_scope": ["specs/g32-scope/3207"]},
    {"project_number": 3208, "project_name": "g32_cslib_parity", "task_type": "cslib", "status": "implementing", "description": "parity candidate B", "dependencies": [], "file_scope": ["specs/g32-scope/3208"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g32d_dry --dry-run -- 3207 3208
g32d_dry_dispatched=$(jqf '.dispatch | length')
g32d_dry_reason=$(jqf '.deferred[0].reason')

reset_lock_dirs
run_sut --session g32d_live -- 3207 3208
g32d_live_dispatched=$(jqf '.dispatch | length')
g32d_live_reason=$(jqf '.deferred[0].reason')

if [ "$g32d_dry_dispatched" = "1" ] && [ "$g32d_live_dispatched" = "1" ]; then
  common_test_pass "Case (iv): both --dry-run and live dispatch exactly 1 of the 2 build-heavy candidates"
else
  common_test_fail "Case (iv): expected 1/1, got dry-run=$g32d_dry_dispatched live=$g32d_live_dispatched"
fi
if [ -n "$g32d_dry_reason" ] && [ "$g32d_dry_reason" = "$g32d_live_reason" ]; then
  common_test_pass "Case (iv): --dry-run and live report byte-for-byte identical deferred reasons"
else
  common_test_fail "Case (iv): deferred reasons differ -- dry-run='$g32d_dry_reason' live='$g32d_live_reason'"
fi

# Case (v): THE HEADLINE FIX. Two lean4 implement candidates, each with 2 implement-phase
# wall_clock_seconds entries well under the 900s threshold -- the Mathlib-free-package-shaped
# case the old static family list categorically refused. Assert BOTH dispatch, 0 deferred.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3209, "project_name": "g32_lean_light_a", "task_type": "lean4", "status": "implementing", "description": "measured-light candidate A", "dependencies": [], "file_scope": ["specs/g32-scope/3209"]},
    {"project_number": 3210, "project_name": "g32_lean_light_b", "task_type": "lean4", "status": "implementing", "description": "measured-light candidate B", "dependencies": [], "file_scope": ["specs/g32-scope/3210"]}
  ]
}
EOF
write_g32_metrics 3209 g32_lean_light_a <<'EOF'
{"phase":"implement","wall_clock_seconds":10}
{"phase":"implement","wall_clock_seconds":17}
EOF
write_g32_metrics 3210 g32_lean_light_b <<'EOF'
{"phase":"implement","wall_clock_seconds":12}
{"phase":"implement","wall_clock_seconds":15}
EOF
reset_lock_dirs
run_sut --session g32e --dry-run -- 3209 3210
g32e_dispatched=$(jqf '.dispatch | length')
g32e_deferred=$(jqf '.deferred | length')
if [ "$g32e_dispatched" = "2" ] && [ "$g32e_deferred" = "0" ]; then
  common_test_pass "Case (v): two MEASURED-LIGHT lean4 implement candidates co-schedule freely (the static family list categorically refused this)"
else
  common_test_fail "Case (v): expected 2 dispatch/0 deferred, got dispatch=$g32e_dispatched deferred=$g32e_deferred (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi

# Case (vi): min-samples guard. One lean4 candidate with exactly 1 light measurement (below
# BUILD_HEAVY_MIN_SAMPLES=2) must still be treated as heavy -- paired with a second,
# no-history-fallback lean4 candidate (also heavy), exactly one of the two should dispatch.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3211, "project_name": "g32_lean_one_sample", "task_type": "lean4", "status": "implementing", "description": "exactly one light sample -- below the min-samples floor", "dependencies": [], "file_scope": ["specs/g32-scope/3211"]},
    {"project_number": 3212, "project_name": "g32_lean_no_history", "task_type": "lean4", "status": "implementing", "description": "no metrics history at all -- conservative fallback", "dependencies": [], "file_scope": ["specs/g32-scope/3212"]}
  ]
}
EOF
write_g32_metrics 3211 g32_lean_one_sample <<'EOF'
{"phase":"implement","wall_clock_seconds":10}
EOF
# 3212 deliberately gets NO task directory at all (no metrics.jsonl).
reset_lock_dirs
run_sut --session g32f --dry-run -- 3211 3212
g32f_dispatched=$(jqf '.dispatch | length')
g32f_deferred=$(jqf '.deferred | length')
if [ "$g32f_dispatched" = "1" ] && [ "$g32f_deferred" = "1" ]; then
  common_test_pass "Case (vi): a single light measurement (below the min-samples floor) is still treated as heavy"
else
  common_test_fail "Case (vi): expected 1 dispatch/1 deferred, got dispatch=$g32f_dispatched deferred=$g32f_deferred (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi

# Case (vii): max-not-mean proof. One lean4 candidate with 3 entries (10, 10, 1800) whose MEAN
# (606.67s) falls below the 900s threshold but whose MAX (1800s) does not -- paired with a
# no-history-fallback candidate. This case fails if the aggregator is ever changed to a mean.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3213, "project_name": "g32_lean_max_not_mean", "task_type": "lean4", "status": "implementing", "description": "mean below threshold, max above it", "dependencies": [], "file_scope": ["specs/g32-scope/3213"]},
    {"project_number": 3214, "project_name": "g32_lean_no_history_2", "task_type": "lean4", "status": "implementing", "description": "no metrics history -- conservative fallback", "dependencies": [], "file_scope": ["specs/g32-scope/3214"]}
  ]
}
EOF
write_g32_metrics 3213 g32_lean_max_not_mean <<'EOF'
{"phase":"implement","wall_clock_seconds":10}
{"phase":"implement","wall_clock_seconds":10}
{"phase":"implement","wall_clock_seconds":1800}
EOF
reset_lock_dirs
run_sut --session g32g --dry-run -- 3213 3214
g32g_dispatched=$(jqf '.dispatch | length')
g32g_deferred=$(jqf '.deferred | length')
if [ "$g32g_dispatched" = "1" ] && [ "$g32g_deferred" = "1" ]; then
  common_test_pass "Case (vii): max-not-mean -- a mean-below/max-above candidate is still treated as heavy"
else
  common_test_fail "Case (vii): expected 1 dispatch/1 deferred, got dispatch=$g32g_dispatched deferred=$g32g_deferred (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi

# Case (viii): omission-not-zeroing. metrics.jsonl present with implement entries that OMIT
# wall_clock_seconds entirely (never read as 0, which would otherwise read as maximally light) --
# paired with a no-history-fallback candidate.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3215, "project_name": "g32_lean_omitted_key", "task_type": "lean4", "status": "implementing", "description": "implement entries present but missing wall_clock_seconds", "dependencies": [], "file_scope": ["specs/g32-scope/3215"]},
    {"project_number": 3216, "project_name": "g32_lean_no_history_3", "task_type": "lean4", "status": "implementing", "description": "no metrics history -- conservative fallback", "dependencies": [], "file_scope": ["specs/g32-scope/3216"]}
  ]
}
EOF
write_g32_metrics 3215 g32_lean_omitted_key <<'EOF'
{"phase":"implement","outcome":"completed"}
{"phase":"implement","outcome":"completed"}
EOF
reset_lock_dirs
run_sut --session g32h --dry-run -- 3215 3216
g32h_dispatched=$(jqf '.dispatch | length')
g32h_deferred=$(jqf '.deferred | length')
if [ "$g32h_dispatched" = "1" ] && [ "$g32h_deferred" = "1" ]; then
  common_test_pass "Case (viii): omission-not-zeroing -- an entry missing wall_clock_seconds is never read as 0 (never maximally light)"
else
  common_test_fail "Case (viii): expected 1 dispatch/1 deferred, got dispatch=$g32h_dispatched deferred=$g32h_deferred (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi

# Case (ix): candidacy pre-filter proof. Two "general" implement candidates with a very large
# measured wall clock (5000s, far above threshold) -- the family pre-filter excludes "general"
# from the mutual-exclusion check entirely, so both co-schedule freely regardless of measured
# weight.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3217, "project_name": "g32_general_heavy_a", "task_type": "general", "status": "implementing", "description": "non-family task_type with a very large measured wall clock", "dependencies": [], "file_scope": ["specs/g32-scope/3217"]},
    {"project_number": 3218, "project_name": "g32_general_heavy_b", "task_type": "general", "status": "implementing", "description": "non-family task_type with a very large measured wall clock", "dependencies": [], "file_scope": ["specs/g32-scope/3218"]}
  ]
}
EOF
write_g32_metrics 3217 g32_general_heavy_a <<'EOF'
{"phase":"implement","wall_clock_seconds":5000}
{"phase":"implement","wall_clock_seconds":5000}
EOF
write_g32_metrics 3218 g32_general_heavy_b <<'EOF'
{"phase":"implement","wall_clock_seconds":5000}
{"phase":"implement","wall_clock_seconds":5000}
EOF
reset_lock_dirs
run_sut --session g32i --dry-run -- 3217 3218
g32i_dispatched=$(jqf '.dispatch | length')
g32i_deferred=$(jqf '.deferred | length')
if [ "$g32i_dispatched" = "2" ] && [ "$g32i_deferred" = "0" ]; then
  common_test_pass "Case (ix): candidacy pre-filter -- a non-family task_type is never build-heavy regardless of measured duration"
else
  common_test_fail "Case (ix): expected 2 dispatch/0 deferred, got dispatch=$g32i_dispatched deferred=$g32i_deferred (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi

# Case (x): malformed-line tolerance. metrics.jsonl contains a non-JSON line alongside valid
# implement entries -- the SUT must still exit 0 and render a verdict rather than aborting under
# `set -euo pipefail`.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3219, "project_name": "g32_lean_malformed_line", "task_type": "lean4", "status": "implementing", "description": "metrics.jsonl has one malformed line", "dependencies": [], "file_scope": ["specs/g32-scope/3219"]},
    {"project_number": 3220, "project_name": "g32_lean_no_history_4", "task_type": "lean4", "status": "implementing", "description": "no metrics history -- conservative fallback", "dependencies": [], "file_scope": ["specs/g32-scope/3220"]}
  ]
}
EOF
write_g32_metrics 3219 g32_lean_malformed_line <<'EOF'
not valid json at all {{{
{"phase":"implement","wall_clock_seconds":10}
{"phase":"implement","wall_clock_seconds":17}
EOF
reset_lock_dirs
run_sut --session g32j --dry-run -- 3219 3220
if [ "$LAST_EXIT" = "0" ]; then
  common_test_pass "Case (x): a malformed metrics.jsonl line does not abort the bucketing loop (SUT exits 0)"
else
  common_test_fail "Case (x): expected exit 0 despite a malformed metrics.jsonl line, got exit=$LAST_EXIT (stderr: $LAST_STDERR)"
fi
g32j_total=$(( $(jqf '.dispatch | length') + $(jqf '.deferred | length') ))
if [ "$g32j_total" = "2" ]; then
  common_test_pass "Case (x): both candidates still receive a verdict (dispatch+deferred totals 2) despite the malformed line"
else
  common_test_fail "Case (x): expected dispatch+deferred to total 2, got $g32j_total (stdout: $LAST_STDOUT)"
fi

# Case (xi): basis observability. A measured-heavy defer's reason string must carry the signal
# basis while still carrying the existing `build-heavy implement co-scheduling` prefix and still
# carrying no `file_scope` token.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3221, "project_name": "g32_lean_basis_a", "task_type": "lean4", "status": "implementing", "description": "measured-heavy candidate A", "dependencies": [], "file_scope": ["specs/g32-scope/3221"]},
    {"project_number": 3222, "project_name": "g32_lean_basis_b", "task_type": "lean4", "status": "implementing", "description": "measured-heavy candidate B", "dependencies": [], "file_scope": ["specs/g32-scope/3222"]}
  ]
}
EOF
write_g32_metrics 3221 g32_lean_basis_a <<'EOF'
{"phase":"implement","wall_clock_seconds":1820}
{"phase":"implement","wall_clock_seconds":30}
EOF
reset_lock_dirs
run_sut --session g32k --dry-run -- 3221 3222
g32k_reason=$(jqf '.deferred[0].reason')
if echo "$g32k_reason" | grep -q "build-heavy implement co-scheduling"; then
  common_test_pass "Case (xi): deferred reason still carries the existing rule prefix verbatim"
else
  common_test_fail "Case (xi): deferred reason lost the existing rule prefix (reason: '$g32k_reason')"
fi
if echo "$g32k_reason" | grep -q "measured max 1820"; then
  common_test_pass "Case (xi): deferred reason carries the measured signal basis"
else
  common_test_fail "Case (xi): deferred reason does not carry the expected signal basis (reason: '$g32k_reason')"
fi
if ! echo "$g32k_reason" | grep -qi "file_scope"; then
  common_test_pass "Case (xi): deferred reason still carries no file_scope token"
else
  common_test_fail "Case (xi): deferred reason unexpectedly mentions file_scope (reason: '$g32k_reason')"
fi

# Case (xii): regression safety. A fixture with NO task directory (hence no metrics.jsonl, hence
# the conservative no-history fallback) must produce today's exact verdict -- explicitly
# re-asserted here (distinct from cases (i)-(iv), which predate the measured signal and therefore
# could not name the fallback basis they were implicitly relying on).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3223, "project_name": "g32_lean_regression_a", "task_type": "lean4", "status": "implementing", "description": "no task directory at all", "dependencies": [], "file_scope": ["specs/g32-scope/3223"]},
    {"project_number": 3224, "project_name": "g32_cslib_regression_b", "task_type": "cslib", "status": "implementing", "description": "no task directory at all", "dependencies": [], "file_scope": ["specs/g32-scope/3224"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g32l --dry-run -- 3223 3224
g32l_dispatched=$(jqf '.dispatch | length')
g32l_deferred=$(jqf '.deferred | length')
g32l_reason=$(jqf '.deferred[0].reason')
if [ "$g32l_dispatched" = "1" ] && [ "$g32l_deferred" = "1" ] && echo "$g32l_reason" | grep -q "conservative default-to-heavy"; then
  common_test_pass "Case (xii): regression safety -- no task directory reproduces today's exact verdict via the named conservative fallback"
else
  common_test_fail "Case (xii): expected 1 dispatch/1 deferred naming the conservative fallback, got dispatch=$g32l_dispatched deferred=$g32l_deferred reason='$g32l_reason'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 33: held tasks are excluded from dispatch via a dedicated blocked[] row, never silently
# dropped. This is also the behavioral proof that is_terminal_status() does NOT treat "hold" as
# terminal: if it did, candidate #3301 would be excluded by the (b)/(c) eligibility checks before
# ever reaching the bucketing switch, producing NO blocked[] row at all (a silent skip) rather
# than the named, reasoned row asserted below.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 33: held tasks -> blocked[] row naming the hold, never dispatched"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3301, "project_name": "g33_held", "task_type": "general", "status": "hold", "hold_reason": "Awaiting upstream API decision", "held_at": "2026-01-01", "prior_status": "planned", "description": "a held candidate", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
run_sut --session g33_sess --dry-run -- 3301
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.blocked | map(select(.task == 3301)) | length')" = "1" ]; then
  common_test_pass "Group 33: held candidate #3301 is excluded from dispatch and lands in blocked[]"
else
  common_test_fail "Group 33: expected 0 dispatch / 1 blocked[] row for candidate #3301, got: $LAST_STDOUT"
fi
g33_reason=$(jqf '.blocked | map(select(.task == 3301)) | .[0].reason // ""')
if echo "$g33_reason" | grep -q "Awaiting upstream API decision"; then
  common_test_pass "Group 33: the blocked[] reason names the hold's own hold_reason text"
else
  common_test_fail "Group 33: blocked[] reason missing the expected hold_reason text (got: '$g33_reason')"
fi

# Group 33b: an explicit forced phase overrides a hold for exactly one dispatch (via the
# pre-existing task_has_forced_phase/effective_group machinery, unchanged by this feature) --
# the task dispatches despite status=="hold". A forced "implement" requires an on-disk plan
# artifact (Phase 5's artifact-based admission check), so seed one.
mkdir -p "$WORKDIR/specs/3301_g33_held/plans"
echo "# plan" > "$WORKDIR/specs/3301_g33_held/plans/01_plan.md"
reset_lock_dirs
run_sut --session g33b_sess --dry-run --force-phases implement -- 3301
if [ "$(jqf '.dispatch | map(select(.task == 3301)) | length')" = "1" ] && \
   [ "$(jqf '.dispatch | map(select(.task == 3301)) | .[0].phase')" = "implement" ]; then
  common_test_pass "Group 33b: --force-phases implement admits held candidate #3301 for exactly this dispatch"
else
  common_test_fail "Group 33b: expected candidate #3301 to dispatch to implement under --force-phases, got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 34: unrecognized defer_reason -- the loud default-arm closing the pre-existing silent-
# exclusion gap in the `case "$dr" in ... esac` block (no default arm at all, even before
# absent_file_scope existed). orchestrate-batch-admit.sh is stubbed to emit a deliberately
# fabricated, never-real defer_reason so this test does not depend on any live admission
# predicate ever actually producing an unrecognized value.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 34: unrecognized defer_reason triggers the loud default arm, never silent exclusion"

cat > "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh" <<'EOF'
#!/usr/bin/env bash
echo "[admit] simulated admission diagnostic (fixture)" >&2
for a in "$@"; do
  case "$a" in
    --*) prev="$a"; continue ;;
    *) if [ "${prev:-}" = "--invocation-count" ] || [ "${prev:-}" = "--session-id" ] || [ "${prev:-}" = "--phase-map" ]; then prev=""; continue; fi
       jq -n -c --argjson t "$a" '{task_number: $t, decision: "defer", self_modifying: false, defer_reason: "a_future_reason_this_script_has_never_seen", reason: "fixture: deliberately unrecognized defer_reason"}' ;;
  esac
done
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3401, "project_name": "g34_unrecognized", "task_type": "general", "status": "implementing", "description": "unrecognized defer_reason fixture", "dependencies": [], "file_scope": ["specs/g34-scope/3401"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g34_sess --dry-run -- 3401

if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.deferred | map(select(.task == 3401)) | length')" = "1" ]; then
  common_test_pass "Group 34: candidate #3401 is excluded from dispatch this cycle (deferred, not dispatched)"
else
  common_test_fail "Group 34: expected candidate #3401 excluded via deferred[], got: $LAST_STDOUT"
fi
if [[ "$LAST_STDERR" == *"UNRECOGNIZED defer_reason"* ]]; then
  common_test_pass "Group 34: the loud default-arm warning fires on stderr"
else
  common_test_fail "Group 34: expected the loud UNRECOGNIZED defer_reason warning on stderr, got: $LAST_STDERR"
fi

mt_g34="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g34_sess.json"
if [ -f "$mt_g34" ]; then
  g34_ledger_count=$(jq '[.unrecognized_defer_reason_ledger[]? | select(.task == 3401)] | length' "$mt_g34" 2>/dev/null)
  if [ "$g34_ledger_count" = "1" ]; then
    common_test_pass "Group 34: an unrecognized_defer_reason_ledger entry is recorded for candidate #3401 -- never silent"
  else
    common_test_fail "Group 34: expected exactly one unrecognized_defer_reason_ledger entry for #3401, got $g34_ledger_count"
  fi
else
  # --dry-run never persists mt_state_file (same no-mutation contract Group 6 already
  # establishes) -- the stderr warning and the deferred[] exclusion above are this mode's own
  # loud signal, and the ledger write is asserted on the live path instead.
  common_test_info "Group 34: mt_state_file not persisted under --dry-run (expected no-mutation contract); re-asserting live"
  run_sut --session g34_live_sess -- 3401
  mt_g34_live="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g34_live_sess.json"
  g34_live_ledger_count=$(jq '[.unrecognized_defer_reason_ledger[]? | select(.task == 3401)] | length' "$mt_g34_live" 2>/dev/null)
  if [ "$g34_live_ledger_count" = "1" ]; then
    common_test_pass "Group 34 (live): an unrecognized_defer_reason_ledger entry is recorded for candidate #3401 -- never silent"
  else
    common_test_fail "Group 34 (live): expected exactly one unrecognized_defer_reason_ledger entry for #3401, got $g34_live_ledger_count"
  fi
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 34b: whole_tree_claim defer_reason (Part A, NEW v7) -- a dedicated `case` arm now exists
# for it (mirroring file_scope_collision's shape, since collision_scope is present on this
# defer_reason too), so a whole_tree_claim defer must land in defer_ledger with its
# collision_scope intact, NEVER in unrecognized_defer_reason_ledger and never with the loud
# UNRECOGNIZED warning Group 34 above pins for a genuinely unknown value. Stubbed
# orchestrate-batch-admit.sh so this test does not depend on co-dispatching a real
# sentinel-carrying peer.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 34b: whole_tree_claim defer_reason records a defer_ledger entry, not unrecognized"

cat > "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh" <<'EOF'
#!/usr/bin/env bash
for a in "$@"; do
  case "$a" in
    --*) prev="$a"; continue ;;
    *) if [ "${prev:-}" = "--invocation-count" ] || [ "${prev:-}" = "--session-id" ] || [ "${prev:-}" = "--phase-map" ]; then prev=""; continue; fi
       jq -n -c --argjson t "$a" '{task_number: $t, decision: "defer", self_modifying: false, defer_reason: "whole_tree_claim", colliding_task_number: 3500, colliding_task_status: "not_started", collision_scope: "in_batch", claim_sentinel: "__WHOLE_TREE__", whole_tree_claim: true, reason: "fixture: whole_tree_claim defer"}' ;;
  esac
done
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3501, "project_name": "g34b_whole_tree_claim", "task_type": "general", "status": "implementing", "description": "whole_tree_claim defer_reason fixture", "dependencies": [], "file_scope": ["specs/g34b-scope/3501", "__WHOLE_TREE__"]}
  ]
}
EOF
reset_lock_dirs
run_sut --session g34b_sess -- 3501

if [[ "$LAST_STDERR" != *"UNRECOGNIZED defer_reason"* ]]; then
  common_test_pass "Group 34b: whole_tree_claim does NOT trigger the loud UNRECOGNIZED default-arm warning"
else
  common_test_fail "Group 34b: whole_tree_claim unexpectedly triggered the UNRECOGNIZED warning: $LAST_STDERR"
fi

mt_g34b="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g34b_sess.json"
g34b_ledger_count=$(jq '[.defer_ledger[]? | select(.task == 3501 and .defer_reason == "whole_tree_claim")] | length' "$mt_g34b" 2>/dev/null)
if [ "$g34b_ledger_count" = "1" ]; then
  common_test_pass "Group 34b: a defer_ledger entry (not unrecognized_defer_reason_ledger) is recorded for candidate #3501"
else
  common_test_fail "Group 34b: expected exactly one defer_ledger entry with defer_reason whole_tree_claim for #3501, got $g34b_ledger_count (mt_state: $(cat "$mt_g34b" 2>/dev/null))"
fi
g34b_collision_scope=$(jq -r '[.defer_ledger[]? | select(.task == 3501)] | .[-1].collision_scope // "MISSING"' "$mt_g34b" 2>/dev/null)
if [ "$g34b_collision_scope" = "in_batch" ]; then
  common_test_pass "Group 34b: the defer_ledger entry preserves collision_scope (in_batch)"
else
  common_test_fail "Group 34b: expected collision_scope \"in_batch\" in the defer_ledger entry, got \"$g34b_collision_scope\""
fi
g34b_unrecognized_count=$(jq '[.unrecognized_defer_reason_ledger[]? | select(.task == 3501)] | length' "$mt_g34b" 2>/dev/null)
if [ "$g34b_unrecognized_count" = "0" ]; then
  common_test_pass "Group 34b: no unrecognized_defer_reason_ledger entry is recorded for candidate #3501"
else
  common_test_fail "Group 34b: expected zero unrecognized_defer_reason_ledger entries for #3501, got $g34b_unrecognized_count"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 35: --gate forwarding -- modelled on Group 12's --compare group. An implement-phase
# candidate's build-dispatch argv gains --gate; a plan-phase candidate's and a research-phase
# candidate's do not. The scoping is done by THIS script's forwarding guard (`$g = the
# candidate's dispatched phase`), not by orchestrate-build-dispatch.sh, which is deliberately
# phase-agnostic and exercised in its own suite. Also asserts --gate --compare --hard
# composition.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 35: --gate forwarding (implement-phase only, never research/plan)"

G35_ARGV_LOG="$WORKDIR/g35-build-dispatch-argv.log"
: > "$G35_ARGV_LOG"
# Real Identity-bearing file (see Group 4/5's stub comment for why).
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$G35_ARGV_LOG"
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"

cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

# Upstream groups (13, 15/16, 34) overwrite orchestrate-triage-classify.sh and
# orchestrate-batch-admit.sh with degraded / always-"plan" / unrecognized-defer_reason stubs and
# do not restore them, so this group installs its own deterministic pair: a classifier that maps
# each fixture task number to the phase this group needs dispatched, and an always-admit
# admission stub. Without this, every candidate is deferred and the forwarding assertions below
# would pass VACUOUSLY on an empty argv log.
cat > "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh" <<'EOF'
#!/usr/bin/env bash
for a in "$@"; do
  case "$a" in
    mt) continue ;;
    3501) jq -n -c '{task_number: 3501, group: "plan", reason: "fixture"}' ;;
    3502) jq -n -c '{task_number: 3502, group: "implement", reason: "fixture"}' ;;
    3503) jq -n -c '{task_number: 3503, group: "research", reason: "fixture"}' ;;
    3504) jq -n -c '{task_number: 3504, group: "implement", reason: "fixture"}' ;;
    *) ;;
  esac
done
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"

cat > "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh" <<'EOF'
#!/usr/bin/env bash
for a in "$@"; do
  case "$a" in
    --*) prev="$a"; continue ;;
    *) if [ "${prev:-}" = "--invocation-count" ] || [ "${prev:-}" = "--session-id" ] || [ "${prev:-}" = "--phase-map" ]; then prev=""; continue; fi
       jq -n -c --argjson t "$a" '{task_number: $t, decision: "admit", reason: "fixture"}' ;;
  esac
done
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3501, "project_name": "g35_plan_candidate", "task_type": "general", "status": "researched", "description": "plan-phase candidate -- the advisory gate flag must never reach this dispatch", "dependencies": [], "file_scope": ["specs/g35-scope/3501"]},
    {"project_number": 3502, "project_name": "g35_implement_candidate", "task_type": "general", "status": "implementing", "description": "implement-phase candidate -- the advisory gate flag must reach this dispatch", "dependencies": [], "file_scope": ["specs/g35-scope/3502"]},
    {"project_number": 3503, "project_name": "g35_research_candidate", "task_type": "general", "status": "not started", "description": "research-phase candidate -- the advisory gate flag must never reach this dispatch", "dependencies": [], "file_scope": ["specs/g35-scope/3503"]}
  ]
}
EOF
reset_lock_dirs

run_sut --session g35_sess --gate -- 3501 3502 3503

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 35: SUT exits 0"
else
  common_test_fail "Group 35: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

g35_plan_argv=$(grep '^3501 plan' "$G35_ARGV_LOG" || true)
g35_implement_argv=$(grep '^3502 implement' "$G35_ARGV_LOG" || true)
g35_research_argv=$(grep '^3503 research' "$G35_ARGV_LOG" || true)

if echo "$g35_implement_argv" | grep -q -- "--gate"; then
  common_test_pass "Group 35: --gate forwarded into build_args for the implement-phase candidate"
else
  common_test_fail "Group 35: --gate missing from implement-phase build_args (argv: '$g35_implement_argv')"
fi

# Non-vacuity guard: an EMPTY argv would make the two non-forwarding assertions below pass for
# the wrong reason (no dispatch built at all), which is exactly how a deferred candidate would
# forge a green result here. Require the dispatch to have actually happened first.
if [ -n "$g35_plan_argv" ]; then
  if echo "$g35_plan_argv" | grep -q -- "--gate"; then
    common_test_fail "Group 35: --gate unexpectedly forwarded into build_args for the plan-phase candidate (argv: '$g35_plan_argv')"
  else
    common_test_pass "Group 35: --gate NOT forwarded into build_args for the plan-phase candidate"
  fi
else
  common_test_fail "Group 35: no plan-phase dispatch was built, so the non-forwarding assertion would be vacuous (argv log: $(tr '\n' '|' < "$G35_ARGV_LOG"))"
fi

if [ -n "$g35_research_argv" ]; then
  if echo "$g35_research_argv" | grep -q -- "--gate"; then
    common_test_fail "Group 35: --gate unexpectedly forwarded into build_args for the research-phase candidate (argv: '$g35_research_argv')"
  else
    common_test_pass "Group 35: --gate NOT forwarded into build_args for the research-phase candidate"
  fi
else
  common_test_fail "Group 35: no research-phase dispatch was built, so the non-forwarding assertion would be vacuous (argv log: $(tr '\n' '|' < "$G35_ARGV_LOG"))"
fi

# ── --gate --compare --hard together: all three flags reach the implement dispatch
# (composition, never competition) ────────────────────────────────────────────────────────────
: > "$G35_ARGV_LOG"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3504, "project_name": "g35_compose_candidate", "task_type": "general", "status": "implementing", "description": "implement-phase candidate exercising three-flag composition", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs

run_sut --session g35b_sess --gate --compare --hard -- 3504

g35_compose_argv=$(grep '^3504 implement' "$G35_ARGV_LOG" || true)
if echo "$g35_compose_argv" | grep -q -- "--gate" \
  && echo "$g35_compose_argv" | grep -q -- "--compare" \
  && echo "$g35_compose_argv" | grep -q -- "--hard"; then
  common_test_pass "Group 35: --gate --compare --hard together all reach the implement dispatch (composition, not competition)"
else
  common_test_fail "Group 35: expected --gate, --compare and --hard in implement build_args, got: '$g35_compose_argv'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 36: plan-size vs. remaining-cycle-budget ADVISORY (admission-layer, non-blocking)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 36: plan-size vs. remaining-cycle-budget advisory"

# Group 35 overwrote orchestrate-triage-classify.sh and orchestrate-batch-admit.sh with fixed,
# hardcoded-project-number stubs; this group needs the REAL classification/admission engines
# (same restoration idiom used by earlier groups after a stub-installing predecessor).
cp "$CORE_DIR/orchestrate-triage-classify.sh" "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"
cp "$CORE_DIR/orchestrate-batch-admit.sh" "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"

# ── Case 1 (Fires -- originating shape): an 11-phase plan at phase 0, base mode, fresh 5-cycle
# budget. --dry-run always starts cycle_counts fresh at 0 (Group 17's own documented behavior),
# so this single-task batch's remaining_cycles is the full per_task_max_cycles=5 budget;
# threshold = remaining_cycles * K(=2 base) = 10, and 11 > 10 fires. ──────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3601, "project_name": "g36_fires_origin", "task_type": "general", "status": "implementing", "description": "11-phase plan at phase 0 against a fresh 5-cycle base budget", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/3601_g36_fires_origin/plans"
cat > "$WORKDIR/specs/3601_g36_fires_origin/plans/01_plan.md" <<'EOF'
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
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36a_sess.json"
run_sut --session g36a_sess --dry-run -- 3601
if [ "$(jqf '.dispatch[] | select(.task == 3601) | .cycle_budget_advisory | length')" != "0" ] && \
   [ "$(jqf '.dispatch[] | select(.task == 3601) | .cycle_budget_advisory')" != "null" ]; then
  common_test_pass "Group 36: an 11-phase plan at phase 0 against a fresh 5-cycle base budget fires the advisory (originating shape)"
else
  common_test_fail "Group 36: the originating-shape advisory did not fire (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch[] | select(.task == 3601) | .cycle_budget_advisory | .phases_total')" = "11" ] && \
   [ "$(jqf '.dispatch[] | select(.task == 3601) | .cycle_budget_advisory | .phases_remaining')" = "11" ] && \
   [ "$(jqf '.dispatch[] | select(.task == 3601) | .cycle_budget_advisory | .remaining_cycles')" = "5" ] && \
   [ "$(jqf '.dispatch[] | select(.task == 3601) | .cycle_budget_advisory | .mode')" = "base" ]; then
  common_test_pass "Group 36: the fired advisory carries the correct component fields (11/11/5/base)"
else
  common_test_fail "Group 36: the fired advisory's component fields are wrong (stdout: $LAST_STDOUT)"
fi

# ── Case 2 (does not fire -- comfortably within budget): a 2-phase plan, base mode, fresh
# budget. remaining(2) > remaining_cycles(5) * K(2)=10 is false. ───────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3602, "project_name": "g36_within_budget", "task_type": "general", "status": "implementing", "description": "2-phase plan comfortably within a fresh 5-cycle base budget", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/3602_g36_within_budget/plans"
cat > "$WORKDIR/specs/3602_g36_within_budget/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
### Phase 2: Two [NOT STARTED]
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36b_sess.json"
run_sut --session g36b_sess --dry-run -- 3602
if [ "$(jqf '.dispatch[] | select(.task == 3602) | has("cycle_budget_advisory")')" = "false" ]; then
  common_test_pass "Group 36: a 2-phase plan comfortably within budget does not fire the advisory"
else
  common_test_fail "Group 36: a 2-phase plan unexpectedly carried an advisory (stdout: $LAST_STDOUT)"
fi

# ── Case 3 (does not fire -- no plan at all): an implement candidate whose task directory has
# no plans/ entry. Absence of the advisory, AND the candidate still appears in .dispatch exactly
# as it would without this feature (base mode never required a plan for an ordinary dispatch). ──
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3603, "project_name": "g36_no_plan", "task_type": "general", "status": "implementing", "description": "implement candidate with no plan file at all", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/3603_g36_no_plan"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36c_sess.json"
run_sut --session g36c_sess --dry-run -- 3603
if [ "$(jqf '.dispatch[] | select(.task == 3603) | has("cycle_budget_advisory")')" = "false" ]; then
  common_test_pass "Group 36: a candidate with no plan file at all does not fire the advisory"
else
  common_test_fail "Group 36: a no-plan candidate unexpectedly carried an advisory (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 3603)) | length')" = "1" ]; then
  common_test_pass "Group 36: a candidate with no plan file at all still dispatches exactly as it would without this feature"
else
  common_test_fail "Group 36: a no-plan candidate failed to dispatch (stdout: $LAST_STDOUT)"
fi

# ── Case 4a (does not fire -- zero conforming phase headings): a plan file with no
# `### Phase N:` heading at all. ────────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3604, "project_name": "g36_zero_headings", "task_type": "general", "status": "implementing", "description": "plan file with no conforming phase heading", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/3604_g36_zero_headings/plans"
cat > "$WORKDIR/specs/3604_g36_zero_headings/plans/01_plan.md" <<'EOF'
# Plan

Just prose, no phase headings at all.
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36d_sess.json"
run_sut --session g36d_sess --dry-run -- 3604
if [ "$(jqf '.dispatch[] | select(.task == 3604) | has("cycle_budget_advisory")')" = "false" ]; then
  common_test_pass "Group 36: a plan file with zero conforming phase headings does not fire the advisory"
else
  common_test_fail "Group 36: a zero-heading plan unexpectedly carried an advisory (stdout: $LAST_STDOUT)"
fi

# ── Case 4b (does not fire -- inconclusive heading scan): a plan file with a non-conforming
# heading (the same '3a'-style example H1's own Group 9 Case A uses). Absence of the advisory,
# plus no blocked row attributable to it -- in base mode this candidate is never H1-gated at
# all, so it must still dispatch normally. ──────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3605, "project_name": "g36_nonconforming", "task_type": "general", "status": "implementing", "description": "plan file with a non-conforming phase heading", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/3605_g36_nonconforming/plans"
cat > "$WORKDIR/specs/3605_g36_nonconforming/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
### Phase 3a: Bad heading [NOT STARTED]
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36e_sess.json"
run_sut --session g36e_sess --dry-run -- 3605
if [ "$(jqf '.dispatch[] | select(.task == 3605) | has("cycle_budget_advisory")')" = "false" ]; then
  common_test_pass "Group 36: an inconclusive (non-conforming) heading scan does not fire the advisory"
else
  common_test_fail "Group 36: a non-conforming-heading plan unexpectedly carried an advisory (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 3605)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 3605)) | length')" = "0" ]; then
  common_test_pass "Group 36: the non-conforming-heading candidate still dispatches, with no blocked row attributable to the advisory (base mode, never H1-gated)"
else
  common_test_fail "Group 36: the non-conforming-heading candidate was unexpectedly blocked or not dispatched (stdout: $LAST_STDOUT)"
fi

# ── Case 5 (mode-aware -- different budgets disagree): the SAME 11-phase plan, run once base
# and once --hard. Base: remaining_cycles=5, K=2, threshold=10, 11>10 fires. Hard:
# remaining_cycles=13, K=1, threshold=13, 11>13 does not fire. The two runs must disagree. ──────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3606, "project_name": "g36_mode_aware", "task_type": "general", "status": "implementing", "description": "same 11-phase plan, base vs. hard mode disagree on firing", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/3606_g36_mode_aware/plans"
cat > "$WORKDIR/specs/3606_g36_mode_aware/plans/01_plan.md" <<'EOF'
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
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36f_base_sess.json"
run_sut --session g36f_base_sess --dry-run -- 3606
g36_base_fired=$(jqf '.dispatch[] | select(.task == 3606) | has("cycle_budget_advisory")')
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36f_hard_sess.json"
run_sut --session g36f_hard_sess --hard --dry-run -- 3606
g36_hard_fired=$(jqf '.dispatch[] | select(.task == 3606) | has("cycle_budget_advisory")')
if [ "$g36_base_fired" = "true" ] && [ "$g36_hard_fired" = "false" ]; then
  common_test_pass "Group 36: mode-aware -- base mode fires (K=2, budget=5) and hard mode does not (K=1, budget=13) for the SAME plan"
else
  common_test_fail "Group 36: mode-aware disagreement did not hold (base_fired=$g36_base_fired, hard_fired=$g36_hard_fired)"
fi

# ── Case 6 (counter-fixture from real history -- does not fire): a plan at phase 10 of 11 (ten
# headings [COMPLETED], one open) with budget remaining. remaining(1) > remaining_cycles(5) *
# K(2)=10 is false. Proves the heuristic is not merely flagging large TOTAL plans unconditionally
# -- it is the REMAINING count that matters. ────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3607, "project_name": "g36_phase_10_of_11", "task_type": "general", "status": "implementing", "description": "11-phase plan at phase 10 of 11, budget remaining", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/3607_g36_phase_10_of_11/plans"
cat > "$WORKDIR/specs/3607_g36_phase_10_of_11/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
### Phase 2: Two [COMPLETED]
### Phase 3: Three [COMPLETED]
### Phase 4: Four [COMPLETED]
### Phase 5: Five [COMPLETED]
### Phase 6: Six [COMPLETED]
### Phase 7: Seven [COMPLETED]
### Phase 8: Eight [COMPLETED]
### Phase 9: Nine [COMPLETED]
### Phase 10: Ten [COMPLETED]
### Phase 11: Eleven [NOT STARTED]
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36g_sess.json"
run_sut --session g36g_sess --dry-run -- 3607
if [ "$(jqf '.dispatch[] | select(.task == 3607) | has("cycle_budget_advisory")')" = "false" ]; then
  common_test_pass "Group 36: a plan at phase 10 of 11 with budget remaining does not fire -- the heuristic tracks REMAINING phases, not total plan size"
else
  common_test_fail "Group 36: the phase-10-of-11 real-history counter-case unexpectedly fired (stdout: $LAST_STDOUT)"
fi

# ── Case 7 (non-blocking / byte-identical dispatch -- the property most likely to regress): the
# SAME 10-phase-remaining plan, SAME task number, SAME base mode, run twice LIVE (never
# --dry-run: Group 17/18's own documented behavior is that --dry-run always starts cycle_counts
# fresh at 0, so it cannot read a pre-seeded pool-usage value at all -- the single variable this
# case needs to vary). Suppressed run: fresh cycle_counts (pool_used=0, remaining_cycles=5,
# threshold=10, 10>10 is false). Firing run: cycle_counts pre-seeded to 1 already spent
# (remaining_cycles=4, threshold=8, 10>8 fires). The task directory (and its durable
# .orchestrator-loop-guard dispatch_seq_counter) is fully reset between the two runs so every
# OTHER field -- dispatch_file, model, force, focus -- mints identically across both. ───────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 3608, "project_name": "g36_byte_identical", "task_type": "general", "status": "implementing", "description": "non-interference: advisory presence must be the ONLY difference in the emitted dispatch row", "dependencies": [], "file_scope": []}
  ]
}
EOF
g36_plan_10() {
  cat > "$WORKDIR/specs/3608_g36_byte_identical/plans/01_plan.md" <<'EOF'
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
}

reset_lock_dirs
rm -rf "$WORKDIR/specs/3608_g36_byte_identical"
mkdir -p "$WORKDIR/specs/3608_g36_byte_identical/plans"
g36_plan_10
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36_suppressed_sess.json"
run_sut --session g36_suppressed_sess -- 3608
g36_suppressed_full="$LAST_STDOUT"
g36_suppressed_fired=$(jqf '.dispatch[] | select(.task == 3608) | has("cycle_budget_advisory")')

reset_lock_dirs
rm -rf "$WORKDIR/specs/3608_g36_byte_identical"
mkdir -p "$WORKDIR/specs/3608_g36_byte_identical/plans"
g36_plan_10
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36_firing_sess.json"
jq -n --arg t "3608" '{cycle_counts: {($t): 1}}' > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g36_firing_sess.json"
run_sut --session g36_firing_sess -- 3608
g36_firing_full="$LAST_STDOUT"
g36_firing_fired=$(echo "$g36_firing_full" | jq -r '.dispatch[] | select(.task == 3608) | has("cycle_budget_advisory")' 2>/dev/null)

if [ "$g36_suppressed_fired" = "false" ] && [ "$g36_firing_fired" = "true" ]; then
  common_test_pass "Group 36: non-interference setup is non-vacuous -- the two runs genuinely disagree on whether the advisory fires"
else
  common_test_fail "Group 36: non-interference setup did not produce a genuine fire/no-fire pair (suppressed_fired=$g36_suppressed_fired, firing_fired=$g36_firing_fired)"
fi

g36_suppressed_stripped=$(echo "$g36_suppressed_full" | jq -S -c '.dispatch |= map(del(.cycle_budget_advisory))' 2>/dev/null)
g36_firing_stripped=$(echo "$g36_firing_full" | jq -S -c '.dispatch |= map(del(.cycle_budget_advisory))' 2>/dev/null)
if [ -n "$g36_suppressed_stripped" ] && [ "$g36_suppressed_stripped" = "$g36_firing_stripped" ]; then
  common_test_pass "Group 36: with cycle_budget_advisory stripped, the firing and suppressed runs emit byte-identical plan JSON (including .stop and .blocked)"
else
  common_test_fail "Group 36: the dispatch is NOT provably unchanged by the advisory (suppressed=$g36_suppressed_stripped firing=$g36_firing_stripped)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 37: phase-progress signal and streak freeze -- pins the non-halt case (a cycle that
# closed a real plan phase between two hash-identical compositions is not halted), its
# still-halts companion (a cycle that closed nothing genuinely halts, unmodified), the
# unavailable-signal degradation (D5: a non-conforming heading never reads as an advance), and
# the seed-not-freeze case (D4: a first-ever measurement seeds the persisted count and takes no
# freeze). Maps onto this guard's own description's VERIFY arms, in order (Arm A/B/C/D).
#
# Fixture numbering note: every project_number below is synthetic fixture data for this suite
# only (see this file's own numbering convention note above Group 11) -- messages accordingly
# say "candidate #N", never "task N". A handful of assertions below match the SUT's own REAL
# stderr wording verbatim, which legitimately contains "task #N" as literal runtime output;
# those lines carry an inline task-ref-ok marker.
#
# Additive only: every assertion below is new. No existing Group 1-36 case is modified.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 37: phase-progress signal and streak freeze (non-halt, still-halts, unavailable-signal, seed-not-freeze)"

# g37_write_two_phase_plan <task_dir> <phase2_status> -- Phase 1 [COMPLETED], Phase 2 at the
# given status (default [NOT STARTED]).
g37_write_two_phase_plan() {
  local task_dir="$1" phase2_status="${2:-NOT STARTED}"
  mkdir -p "$task_dir/plans"
  cat > "$task_dir/plans/01_fixture-plan.md" <<EOF
# Fixture plan

### Phase 1: First phase [COMPLETED]
### Phase 2: Second phase [${phase2_status}]
EOF
}

# ── Arm A (the required non-halt pin): a two-phase plan; cycle 1 dispatches and seeds the hash
# plus the persisted phase-progress count; Phase 2 is then flipped to [COMPLETED] IN PLACE
# (simulating a real phase closing between cycles); cycle 2 -- despite hashing identically to
# cycle 1, since the composed body carries no phase-progress content for an ordinary multi-phase
# implement dispatch -- is NOT halted: the strictly-increased plan-file count freezes the streak
# instead of charging it as churn. ──────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9301, "project_name": "g37_arm_a", "task_type": "general", "status": "implementing", "description": "phase-progress freeze: non-halt pin", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/9301_g37_arm_a"
g37_write_two_phase_plan "$WORKDIR/specs/9301_g37_arm_a" "NOT STARTED"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g37a.json"

run_sut --session g37a --no-plan-cache -- 9301
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch | map(select(.task == 9301)) | length')" = "1" ]; then
  common_test_pass "Arm A: cycle 1 dispatches candidate #9301 normally"
else
  common_test_fail "Arm A: cycle 1 did not dispatch candidate #9301 (exit=$LAST_EXIT stdout: $LAST_STDOUT)"
fi
g37a_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g37a.json"
g37a_streak_after_1=$(jq -r '.identical_dispatch_streak["9301"] // 0' "$g37a_mt")
g37a_progress_after_1=$(jq -r '.last_dispatch_phases_completed["9301"] // "absent"' "$g37a_mt")
if [ "$g37a_progress_after_1" = "1" ]; then
  common_test_pass "Arm A: the persisted phase-progress count is seeded to 1 after cycle 1"
else
  common_test_fail "Arm A: expected last_dispatch_phases_completed[9301]=1 after cycle 1, got '$g37a_progress_after_1'"
fi

# Phase 2 closes between cycles -- a real plan phase landing, not a dispatch-body change.
sed -i -E 's/^### Phase 2: Second phase \[NOT STARTED\]$/### Phase 2: Second phase [COMPLETED]/' \
  "$WORKDIR/specs/9301_g37_arm_a/plans/01_fixture-plan.md"

run_sut --session g37a --no-plan-cache -- 9301
if [ "$(jqf '.blocked | map(select(.task == 9301)) | length')" = "0" ]; then
  common_test_pass "Arm A: cycle 2 is NOT halted despite the hash matching cycle 1's dispatch"
else
  common_test_fail "Arm A: candidate #9301 was unexpectedly blocked/halted on cycle 2 (stdout: $LAST_STDOUT)"
fi
if [[ "$LAST_STDERR" != *"IDENTICAL DISPATCH HALT"* ]]; then
  common_test_pass "Arm A: no IDENTICAL DISPATCH HALT notice fires on cycle 2"
else
  common_test_fail "Arm A: unexpected IDENTICAL DISPATCH HALT notice on cycle 2: $LAST_STDERR"
fi
if [[ "$LAST_STDERR" == *"completed-phase count advanced 1 -> 2 -- streak frozen at"* ]]; then  # task-ref-ok test fixture asserting exact literal orchestrator stderr wording
  common_test_pass "Arm A: the frozen-streak stderr notice fires, naming the before/after counts"
else
  common_test_fail "Arm A: expected the frozen-streak notice, got: $LAST_STDERR"
fi
g37a_streak_after_2=$(jq -r '.identical_dispatch_streak["9301"] // 0' "$g37a_mt")
if [ "$g37a_streak_after_2" = "$g37a_streak_after_1" ]; then
  common_test_pass "Arm A: the persisted identical_dispatch_streak is held, not incremented, by the freeze (still $g37a_streak_after_1)"
else
  common_test_fail "Arm A: expected identical_dispatch_streak to stay at $g37a_streak_after_1, got $g37a_streak_after_2"
fi
g37a_progress_after_2=$(jq -r '.last_dispatch_phases_completed["9301"] // "absent"' "$g37a_mt")
if [ "$g37a_progress_after_2" = "2" ]; then
  common_test_pass "Arm A: the persisted phase-progress count re-arms to 2 after cycle 2"
else
  common_test_fail "Arm A: expected last_dispatch_phases_completed[9301]=2 after cycle 2, got '$g37a_progress_after_2'"
fi

# ── Arm B (the required still-halts companion): the SAME fixture shape, mutation step omitted --
# a genuine non-convergence (nothing landed between cycles) still halts exactly as today, with
# every back-out assertion intact (mirrors Group 28's own assertions: pre-dispatch status
# restored, dispatch_seq_counter unchanged, cycle_counts unchanged, lock released). ─────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9302, "project_name": "g37_arm_b", "task_type": "general", "status": "implementing", "description": "phase-progress freeze: still-halts companion", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/9302_g37_arm_b"
g37_write_two_phase_plan "$WORKDIR/specs/9302_g37_arm_b" "NOT STARTED"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g37b.json"

run_sut --session g37b --no-plan-cache -- 9302
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch | map(select(.task == 9302)) | length')" = "1" ]; then
  common_test_pass "Arm B: cycle 1 dispatches candidate #9302 normally"
else
  common_test_fail "Arm B: cycle 1 did not dispatch candidate #9302 (exit=$LAST_EXIT stdout: $LAST_STDOUT)"
fi
g37b_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g37b.json"
g37b_dispatch_seq_before=$(jq -r '.dispatch_seq_counter // 0' "$WORKDIR/specs/9302_g37_arm_b/.orchestrator-loop-guard")
g37b_cycle_counts_before=$(jq -c '.cycle_counts["9302"] // 0' "$g37b_mt")
g37b_status_before=$(jq -r '.active_projects[] | select(.project_number == 9302) | .status' "$STATE_FILE")

run_sut --session g37b --no-plan-cache -- 9302
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.blocked | map(select(.task == 9302)) | length')" = "1" ]; then
  common_test_pass "Arm B: cycle 2 (identical content, no progress advance) IS halted -- genuine non-convergence unmodified"
else
  common_test_fail "Arm B: expected cycle 2 to halt candidate #9302, got: $LAST_STDOUT"
fi
if [[ "$LAST_STDERR" == *"IDENTICAL DISPATCH HALT: task #9302"* ]]; then  # task-ref-ok test fixture asserting exact literal orchestrator stderr wording
  common_test_pass "Arm B: the IDENTICAL DISPATCH HALT notice fires on stderr"
else
  common_test_fail "Arm B: expected the IDENTICAL DISPATCH HALT notice for candidate #9302, got: $LAST_STDERR"
fi
if [[ "$LAST_STDERR" != *"streak frozen"* ]]; then
  common_test_pass "Arm B: no frozen-streak notice fires (no progress advanced)"
else
  common_test_fail "Arm B: unexpected frozen-streak notice on a genuine non-convergence: $LAST_STDERR"
fi
g37b_status_after=$(jq -r '.active_projects[] | select(.project_number == 9302) | .status' "$STATE_FILE")
if [ "$g37b_status_after" = "$g37b_status_before" ]; then
  common_test_pass "Arm B: the pre-dispatch status is restored on halt (state.json unchanged)"
else
  common_test_fail "Arm B: expected status restored to '$g37b_status_before', got '$g37b_status_after'"
fi
g37b_dispatch_seq_after=$(jq -r '.dispatch_seq_counter // 0' "$WORKDIR/specs/9302_g37_arm_b/.orchestrator-loop-guard")
if [ "$g37b_dispatch_seq_after" = "$g37b_dispatch_seq_before" ]; then
  common_test_pass "Arm B: the durable per-task dispatch_seq_counter did not advance past the halted cycle (no --flush-seq)"
else
  common_test_fail "Arm B: expected the durable dispatch_seq_counter to stay at $g37b_dispatch_seq_before, got $g37b_dispatch_seq_after"
fi
g37b_cycle_counts_after=$(jq -c '.cycle_counts["9302"] // 0' "$g37b_mt")
if [ "$g37b_cycle_counts_after" = "$g37b_cycle_counts_before" ]; then
  common_test_pass "Arm B: cycle_counts is unchanged by the halt (no budget charge)"
else
  common_test_fail "Arm B: expected cycle_counts unchanged at $g37b_cycle_counts_before, got $g37b_cycle_counts_after"
fi
if [ ! -d "$WORKDIR/specs/9302_g37_arm_b/.lock" ] || [ -z "$(ls -A "$WORKDIR/specs/9302_g37_arm_b/.lock" 2>/dev/null)" ]; then
  common_test_pass "Arm B: the task lock is released on halt"
else
  common_test_fail "Arm B: expected the task lock to be released on halt"
fi

# ── Arm C (D5's unavailable-signal degradation): the same two-cycle shape, but the plan file
# carries a non-conforming phase heading throughout -- the signal must read as UNAVAILABLE, never
# as zero or as an advance, so cycle 2 still halts exactly like Arm B. ───────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9303, "project_name": "g37_arm_c", "task_type": "general", "status": "implementing", "description": "phase-progress freeze: unavailable-signal degradation", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/9303_g37_arm_c"
mkdir -p "$WORKDIR/specs/9303_g37_arm_c/plans"
cat > "$WORKDIR/specs/9303_g37_arm_c/plans/01_fixture-plan.md" <<'EOF'
# Fixture plan

### Phase 1: First phase [COMPLETED]
### Phase 3a: Bad heading [NOT STARTED]
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g37c.json"

run_sut --session g37c --no-plan-cache -- 9303
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch | map(select(.task == 9303)) | length')" = "1" ]; then
  common_test_pass "Arm C: cycle 1 dispatches candidate #9303 normally (base mode is never H1-gated by the non-conforming heading)"
else
  common_test_fail "Arm C: cycle 1 did not dispatch candidate #9303 (exit=$LAST_EXIT stdout: $LAST_STDOUT)"
fi
if [[ "$LAST_STDERR" == *"NON-CONFORMING PHASE HEADING [orchestrate-cycle-plan-identical-dispatch-progress-signal]"* ]]; then
  common_test_pass "Arm C: the non-conforming heading is warned on cycle 1 via the progress-signal's own label"
else
  common_test_fail "Arm C: expected the progress-signal's warn_nonconforming label on cycle 1, got: $LAST_STDERR"
fi

run_sut --session g37c --no-plan-cache -- 9303
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.blocked | map(select(.task == 9303)) | length')" = "1" ]; then
  common_test_pass "Arm C: cycle 2 still halts -- an unavailable signal is never read as an advance"
else
  common_test_fail "Arm C: expected cycle 2 to halt candidate #9303 despite the unresolvable signal, got: $LAST_STDOUT"
fi
if [[ "$LAST_STDERR" != *"streak frozen"* ]]; then
  common_test_pass "Arm C: no frozen-streak notice fires when the signal is unavailable"
else
  common_test_fail "Arm C: unexpected frozen-streak notice with an unavailable signal: $LAST_STDERR"
fi

# ── Arm D (D4's seed-not-freeze): a task's first-ever measurement seeds the persisted count and
# takes no freeze -- there is no prior value to compare against, so nothing can be frozen yet. ───
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9304, "project_name": "g37_arm_d", "task_type": "general", "status": "implementing", "description": "phase-progress freeze: seed-not-freeze", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/9304_g37_arm_d"
mkdir -p "$WORKDIR/specs/9304_g37_arm_d/plans"
cat > "$WORKDIR/specs/9304_g37_arm_d/plans/01_fixture-plan.md" <<'EOF'
# Fixture plan

### Phase 1: First phase [COMPLETED]
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g37d.json"

run_sut --session g37d --no-plan-cache -- 9304
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch | map(select(.task == 9304)) | length')" = "1" ]; then
  common_test_pass "Arm D: the first-ever cycle dispatches candidate #9304 normally"
else
  common_test_fail "Arm D: the first-ever cycle did not dispatch candidate #9304 (exit=$LAST_EXIT stdout: $LAST_STDOUT)"
fi
if [[ "$LAST_STDERR" != *"streak frozen"* ]]; then
  common_test_pass "Arm D: no frozen-streak notice fires on a task's first-ever measurement"
else
  common_test_fail "Arm D: unexpected frozen-streak notice on a first-ever measurement: $LAST_STDERR"
fi
g37d_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g37d.json"
g37d_progress_after_1=$(jq -r '.last_dispatch_phases_completed["9304"] // "absent"' "$g37d_mt")
if [ "$g37d_progress_after_1" = "1" ]; then
  common_test_pass "Arm D: the persisted phase-progress count is seeded to 1 on the first-ever cycle"
else
  common_test_fail "Arm D: expected last_dispatch_phases_completed[9304]=1 after the first-ever cycle, got '$g37d_progress_after_1'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 38: post-triage override -- withhold implement readmission while a blocker-research
# obligation is outstanding. Built on today's exact discharge-eligible shape (status `blocked`,
# `previous_status` `implementing`, every dependencies[] entry `completed`, no handoff blockers),
# which the live classifier routes to `implement` via its own blocked-discharge arm. A seeded
# aux_pending[t].kind == "blocker-research" must override that verdict to `needs_human`; the same
# fixture with no aux_pending entry must still discharge to `implement` unchanged (negative
# control, pins that the override is narrow). LIVE fixtures throughout (never --dry-run): per
# Group 10's own documented design, --dry-run never reads aux_pending back from a pre-seeded
# mt_state_file (the --dry-run decision pass only ever consults on-disk task-directory files), so
# a --dry-run invocation here would never see the seeded obligation at all.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 38: post-triage override withholds implement while a blocker-research obligation is outstanding"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9400, "project_name": "g38_dep", "task_type": "general", "status": "completed", "description": "completed dependency for the discharge fixture", "dependencies": [], "file_scope": []},
    {"project_number": 9401, "project_name": "g38_override", "task_type": "general", "status": "blocked", "previous_status": "implementing", "description": "discharge-eligible blocked candidate with an outstanding blocker-research obligation", "dependencies": [9400], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/9401_g38_override"
mkdir -p "$WORKDIR/specs/9401_g38_override"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g38a.json"
jq -n --arg t "9401" '{aux_pending: {($t): {kind: "blocker-research", blocker_desc: "widget X is missing"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g38a.json"
run_sut --session g38a -- 9401
if [ "$(jqf '.blocked | map(select(.task == 9401)) | length')" = "1" ] && \
   [ "$(jqf '.dispatch | map(select(.task == 9401)) | length')" = "0" ]; then
  common_test_pass "Group 38: a discharge-eligible blocked candidate with an outstanding blocker-research obligation routes to needs_human, not implement"
else
  common_test_fail "Group 38: discharge-eligible candidate #9401 was not withheld from implement (stdout: $LAST_STDOUT)"
fi
g38_reason=$(jqf '.blocked | map(select(.task == 9401)) | .[0].reason // ""')
if [[ "$g38_reason" == *"blocker-research"* ]]; then
  common_test_pass "Group 38: the blocked[] reason names the outstanding blocker-research obligation"
else
  common_test_fail "Group 38: the blocked[] reason does not name the outstanding obligation (got: '$g38_reason')"
fi

# Negative control: the identical fixture shape, but with NO aux_pending entry -- still discharges
# to implement, both before and after the override lands. Pins that the override is narrow.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9400, "project_name": "g38_dep", "task_type": "general", "status": "completed", "description": "completed dependency for the discharge fixture", "dependencies": [], "file_scope": []},
    {"project_number": 9402, "project_name": "g38_negative", "task_type": "general", "status": "blocked", "previous_status": "implementing", "description": "discharge-eligible blocked candidate with NO outstanding obligation", "dependencies": [9400], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/9402_g38_negative"
mkdir -p "$WORKDIR/specs/9402_g38_negative"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g38b.json"
run_sut --session g38b -- 9402
if [ "$(jqf '.dispatch | map(select(.task == 9402)) | length')" = "1" ] && \
   [ "$(jqf '.dispatch | map(select(.task == 9402)) | .[0].phase')" = "implement" ]; then
  common_test_pass "Group 38 (negative control): the same discharge-eligible shape with NO aux_pending entry still discharges to implement"
else
  common_test_fail "Group 38 (negative control): candidate #9402 did not discharge to implement with no aux_pending entry (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.blocked | map(select(.task == 9402)) | length')" = "0" ]; then
  common_test_pass "Group 38 (negative control): candidate #9402 is absent from blocked[] with no aux_pending entry"
else
  common_test_fail "Group 38 (negative control): candidate #9402 unexpectedly landed in blocked[] with no aux_pending entry (stdout: $LAST_STDOUT)"
fi

# Group 38 (forcing-flag override): an explicit --force-phases implement still admits exactly one
# dispatch against the SAME discharge-eligible-plus-obligation shape as the override case above,
# because the forced branch never consults triage_group[$t] at all -- and that admission is
# logged as an override (naming the bypassed obligation) rather than granted silently.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9400, "project_name": "g38_dep", "task_type": "general", "status": "completed", "description": "completed dependency for the discharge fixture", "dependencies": [], "file_scope": []},
    {"project_number": 9403, "project_name": "g38_forced", "task_type": "general", "status": "blocked", "previous_status": "implementing", "description": "discharge-eligible blocked candidate with an outstanding obligation, forced to implement", "dependencies": [9400], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/9403_g38_forced"
mkdir -p "$WORKDIR/specs/9403_g38_forced/plans"
cat > "$WORKDIR/specs/9403_g38_forced/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g38c.json"
jq -n --arg t "9403" '{aux_pending: {($t): {kind: "blocker-research", blocker_desc: "widget X is missing"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g38c.json"
run_sut --session g38c --force-phases implement -- 9403
if [ "$(jqf '.dispatch | map(select(.task == 9403 and .phase == "implement")) | length')" = "1" ]; then
  common_test_pass "Group 38 (forcing-flag override): --force-phases implement still admits exactly one dispatch against an outstanding obligation"
else
  common_test_fail "Group 38 (forcing-flag override): the forced implement dispatch did not fire (stdout: $LAST_STDOUT)"
fi
if [[ "$LAST_STDERR" == *"WARNING"* ]] && [[ "$LAST_STDERR" == *"blocker-research"* ]] && [[ "$LAST_STDERR" == *"force"* ]]; then
  common_test_pass "Group 38 (forcing-flag override): a stderr warning names the bypassed blocker-research obligation"
else
  common_test_fail "Group 38 (forcing-flag override): no stderr warning named the bypassed obligation (stderr: $LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 39: admission -- integration branch, primary-tree dirt, isolation mode. Drives the REAL
# script (never the library directly; tests/test-batch-admission-lib.sh owns the predicate's own
# fixture matrix) to pin the contract skill-orchestrate consumes: a refusal is a non-null `stop`
# carrying `reason` and `message`, with zero dispatch rows, no plan cache and no batch record;
# an admit writes exactly one batch record per session.
#
# $WORKDIR is made a REAL git repository SCOPED TO THIS GROUP ONLY (git init here, `rm -rf
# "$WORKDIR/.git"` at the group's end), following Group 29 Arm F's own precedent. Only three
# explicit paths are ever tracked, so "tracked dirt outside the state territory" can only mean
# src/g39.txt. No fixture step uses a command that discards working-tree changes: the one file
# that is dirtied is restored with `git show HEAD:path > path`.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 39: admission (integration branch, primary-tree dirt, isolation mode)"

G39_BRANCH="g39-trunk"
G39_WORK="batch_worktree_creation_when_isolation_on"
G39_DECL="$WORKDIR/.claude-extensions.json"
G39_DECL_BACKUP=""
if [ -f "$G39_DECL" ]; then
  G39_DECL_BACKUP="$(mktemp)"
  cp "$G39_DECL" "$G39_DECL_BACKUP"
fi
g39_batch_dir="$WORKDIR/specs/.orchestration/batch"
rm -rf "$g39_batch_dir" "$WORKDIR/.git"

g39_write_state() {
  write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9501, "project_name": "g39_admission", "task_type": "general", "status": "not_started", "description": "admission fixture candidate", "dependencies": [], "file_scope": []}
  ]
}
EOF
  reset_lock_dirs
  rm -rf "$WORKDIR/specs/9501_g39_admission"
  mkdir -p "$WORKDIR/specs/9501_g39_admission"
}
g39_declare() { printf '%s\n' "$1" > "$G39_DECL"; }
g39_mt() { echo "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-$1.json"; }
g39_record() { echo "$g39_batch_dir/$1.json"; }
g39_record_count() { find "$g39_batch_dir" -type f 2>/dev/null | wc -l | tr -d ' '; }
# g39_expect_refusal <label> <session> <reason> -- the whole refusal contract in one place.
g39_expect_refusal() {
  local label="$1" session="$2" reason="$3"
  if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.stop.reason')" = "$reason" ] && [ -n "$(jqf '.stop.message // ""')" ]; then
    common_test_pass "Group 39 ($label): stop.reason is '$reason' with a non-empty message"
  else
    common_test_fail "Group 39 ($label): expected stop.reason '$reason' (exit $LAST_EXIT, stdout: $LAST_STDOUT, stderr: $LAST_STDERR)"
  fi
  if [ "$(jqf '(.dispatch | length) + (.aux_dispatch | length)')" = "0" ]; then
    common_test_pass "Group 39 ($label): a refusal builds zero dispatch rows"
  else
    common_test_fail "Group 39 ($label): a refusal built dispatch rows (stdout: $LAST_STDOUT)"
  fi
  if [ ! -e "$(g39_record "$session")" ]; then
    common_test_pass "Group 39 ($label): a refusal writes no batch record"
  else
    common_test_fail "Group 39 ($label): a refusal wrote $(g39_record "$session")"
  fi
  if [ ! -f "$(g39_mt "$session")" ] || [ "$(jq -r '.plan_cache == null' "$(g39_mt "$session")" 2>/dev/null)" = "true" ]; then
    common_test_pass "Group 39 ($label): a refusal writes no plan cache"
  else
    common_test_fail "Group 39 ($label): a refusal left a plan cache in $(g39_mt "$session")"
  fi
}

g39_write_state
g39_declare "{\"extensions\":{},\"version\":1,\"integration_branch\":\"$G39_BRANCH\"}"
mkdir -p "$WORKDIR/src"
echo "tracked content" > "$WORKDIR/src/g39.txt"
( cd "$WORKDIR" && git init -q -b "$G39_BRANCH" && git config user.email "test@example.com" \
    && git config user.name "Test" \
    && git add -- src/g39.txt .claude-extensions.json specs/state.json >/dev/null 2>&1 \
    && git commit -q -m "g39 fixture" >/dev/null 2>&1 )

if [ "$(cd "$WORKDIR" && git symbolic-ref -q --short HEAD 2>/dev/null)" != "$G39_BRANCH" ]; then
  common_test_fail "Group 39: fixture repository could not be built on branch $G39_BRANCH"
else

# (a) Declared, on the branch, clean outside the state territory: admitted, one record.
run_sut --session g39_a --no-plan-cache -- 9501
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.stop')" = "null" ] && [ "$(jqf '.dispatch | length')" = "1" ]; then
  common_test_pass "Group 39 (admit): a clean declared tree is admitted and dispatches"
else
  common_test_fail "Group 39 (admit): expected an admitted dispatch (exit $LAST_EXIT, stdout: $LAST_STDOUT, stderr: $LAST_STDERR)"
fi
g39_tip="$(cd "$WORKDIR" && git rev-parse HEAD)"
if [ "$(g39_record_count)" = "1" ] && jq -e --arg b "$G39_BRANCH" --arg tip "$g39_tip" '
    .schema == 1 and .session_id == "g39_a" and .task_numbers == [9501]
    and .integration_branch == $b and .integration_branch_declared == true
    and .integration_tip_at_cut == $tip and .worktree_isolation == "off"
    and .landing_proofs == [] and (has("isolation") | not)' "$(g39_record g39_a)" >/dev/null 2>&1; then
  common_test_pass "Group 39 (admit): exactly one batch record, carrying the session, tasks, branch and tip"
else
  common_test_fail "Group 39 (admit): batch record missing or malformed ($(cat "$(g39_record g39_a)" 2>/dev/null || echo '<none>'))"
fi
if [[ "$LAST_STDERR" != *"ADVISORY: integration_branch"* ]]; then
  common_test_pass "Group 39 (admit): a declared repository gets no undeclared-key advisory"
else
  common_test_fail "Group 39 (admit): unexpected advisory on a declared repository"
fi

# (a2) A clean tree's plan_json carries dirty_tree_warning: null, and the dispatch argv built
# for this cycle never gains a --dirty-warning flag -- byte-identical to a build before this
# feature existed.
if [ "$(jqf '.dirty_tree_warning')" = "null" ]; then
  common_test_pass "Group 39 (admit): a clean tree's plan_json carries dirty_tree_warning: null"
else
  common_test_fail "Group 39 (admit): a clean tree's plan_json carries dirty_tree_warning: null" "  $(jqf '.dirty_tree_warning')"
fi
: > "$G35_ARGV_LOG"
run_sut --session g39_a2 --no-plan-cache -- 9501
if ! grep -q -- '--dirty-warning' "$G35_ARGV_LOG"; then
  common_test_pass "Group 39 (admit): a clean tree's dispatch argv never gains --dirty-warning (byte-identical to pre-feature)"
else
  common_test_fail "Group 39 (admit): a clean tree's dispatch argv never gains --dirty-warning" "  $(cat "$G35_ARGV_LOG")"
fi

# (a3) State-territory-only dirt (specs/state.json, rewritten by g39_write_state) produces no
# warning at all, exactly as it produces no refusal.
g39_write_state
: > "$G35_ARGV_LOG"
run_sut --session g39_a3 --no-plan-cache -- 9501
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.stop')" = "null" ] && [ "$(jqf '.dirty_tree_warning')" = "null" ]; then
  common_test_pass "Group 39 (state-territory dirt): admits with no warning at all"
else
  common_test_fail "Group 39 (state-territory dirt): expected an admit with no warning (stdout: $LAST_STDOUT)"
fi
if ! grep -q -- '--dirty-warning' "$G35_ARGV_LOG"; then
  common_test_pass "Group 39 (state-territory dirt): dispatch argv never gains --dirty-warning"
else
  common_test_fail "Group 39 (state-territory dirt): dispatch argv unexpectedly gained --dirty-warning" "  $(cat "$G35_ARGV_LOG")"
fi

# (b) A later cycle of the SAME session (g39_a, admitted while clean): this invocation's own
# dispatches may have left dirt, so the dirty-tree test is not re-run -- the record, written
# while the tree was clean, carries a null dirty_tree_warning, and a later cycle replays that
# null rather than inventing a warning for dirt the record never saw. The record is not
# rewritten.
g39_before="$(cat "$(g39_record g39_a)" 2>/dev/null)"
g39_count_before_b="$(g39_record_count)"
echo "dirtied by a dispatch" >> "$WORKDIR/src/g39.txt"
run_sut --session g39_a --no-plan-cache -- 9501
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.stop')" = "null" ] && [ "$(jqf '.dirty_tree_warning')" = "null" ]; then
  common_test_pass "Group 39 (later cycle): the dirty-tree test is not re-run once the session has a record (no warning invented either)"
else
  common_test_fail "Group 39 (later cycle): a later cycle unexpectedly refused or warned (stdout: $LAST_STDOUT)"
fi
if [ "$(cat "$(g39_record g39_a)" 2>/dev/null)" = "$g39_before" ] && [ "$(g39_record_count)" = "$g39_count_before_b" ]; then
  common_test_pass "Group 39 (later cycle): the record is byte-identical and no new record appeared"
else
  common_test_fail "Group 39 (later cycle): the record changed or a new one appeared"
fi
( cd "$WORKDIR" && git show HEAD:src/g39.txt > src/g39.txt )

# (c) The same dirt, seen by a FRESH session's first cycle: ADMITS (dirty_primary_tree is no
# longer a refusal reason), with a structured warning naming the dirty path, threaded into the
# dispatch argv built for this cycle.
g39_write_state
echo "dirtied again" >> "$WORKDIR/src/g39.txt"
: > "$G35_ARGV_LOG"
run_sut --session g39_c --no-plan-cache -- 9501
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.stop')" = "null" ]; then
  common_test_pass "Group 39 (dirty tree): a dirty tree ADMITS (no longer a refusal)"
else
  common_test_fail "Group 39 (dirty tree): expected an admit (exit $LAST_EXIT, stdout: $LAST_STDOUT, stderr: $LAST_STDERR)"
fi
if [[ "$(jqf '.dirty_tree_warning')" == *"src/g39.txt"* ]]; then
  common_test_pass "Group 39 (dirty tree): plan_json's dirty_tree_warning names the dirty path"
else
  common_test_fail "Group 39 (dirty tree): plan_json's dirty_tree_warning does not list src/g39.txt ($(jqf '.dirty_tree_warning'))"
fi
if echo "$LAST_STDOUT" | jq -e '.dirty_tree_warning.first_cycle == true and .dirty_tree_warning.replayed == false' >/dev/null 2>&1; then
  common_test_pass "Group 39 (dirty tree): the warning is a fresh first-cycle computation (not a replay)"
else
  common_test_fail "Group 39 (dirty tree): the warning is a fresh first-cycle computation" "  $(jqf '.dirty_tree_warning')"
fi
g39_dispatch_argv_c=$(grep '^9501 research' "$G35_ARGV_LOG" || true)
if [[ "$g39_dispatch_argv_c" == *"--dirty-warning"* ]] && [[ "$g39_dispatch_argv_c" == *"src/g39.txt"* ]]; then
  common_test_pass "Group 39 (dirty tree): the dispatch argv carries --dirty-warning, naming the dirty path"
else
  common_test_fail "Group 39 (dirty tree): the dispatch argv does not carry --dirty-warning naming the path (argv: $g39_dispatch_argv_c)"
fi
g39_c_warning1="$(jqf '.dirty_tree_warning')"

# (c2) A SECOND cycle of the SAME session (g39_c): the recorded warning REPLAYS verbatim
# (replayed: true), never re-derived from a fresh tree read -- pinned by a strict byte-identity
# comparison against the first cycle's own warning (every field but `replayed` unchanged,
# INCLUDING `computed_at`, which a fresh re-derivation would not reproduce).
sleep 1
: > "$G35_ARGV_LOG"
run_sut --session g39_c --no-plan-cache -- 9501
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.stop')" = "null" ] \
   && echo "$LAST_STDOUT" | jq -e '.dirty_tree_warning.replayed == true' >/dev/null 2>&1; then
  common_test_pass "Group 39 (dirty tree, second cycle): the recorded warning replays with replayed: true"
else
  common_test_fail "Group 39 (dirty tree, second cycle): expected a replayed warning (stdout: $LAST_STDOUT)"
fi
g39_c_warning2="$(jqf '.dirty_tree_warning')"
if [ "$(printf '%s' "$g39_c_warning1" | jq -c 'del(.replayed)')" = "$(printf '%s' "$g39_c_warning2" | jq -c 'del(.replayed)')" ]; then
  common_test_pass "Group 39 (dirty tree, second cycle): the replayed warning is byte-identical to the first cycle's (including computed_at) -- no fresh tree read"
else
  common_test_fail "Group 39 (dirty tree, second cycle): the replayed warning differs from the first cycle's" "  first=$g39_c_warning1 second=$g39_c_warning2"
fi
g39_dispatch_argv_c2=$(grep '^9501 research' "$G35_ARGV_LOG" || true)
if [[ "$g39_dispatch_argv_c2" == *"--dirty-warning"* ]]; then
  common_test_pass "Group 39 (dirty tree, second cycle): the replayed warning is STILL threaded into the dispatch argv"
else
  common_test_fail "Group 39 (dirty tree, second cycle): the replayed warning was not threaded into the dispatch argv (argv: $g39_dispatch_argv_c2)"
fi

# (d) --dry-run reports the SAME admit-plus-warning over a fresh session's first cycle, writes
# no record, and the SYNTHESIZED dry-run dispatch row ALSO carries the warning (the dry-run row
# builder mirror, Decisions D2).
run_sut --session g39_d --dry-run -- 9501
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.stop')" = "null" ] && [[ "$(jqf '.dirty_tree_warning')" == *"src/g39.txt"* ]]; then
  common_test_pass "Group 39 (dry-run): admits with a warning naming the dirty path"
else
  common_test_fail "Group 39 (dry-run): expected an admit-plus-warning (stdout: $LAST_STDOUT)"
fi
if [ ! -e "$(g39_record g39_d)" ]; then
  common_test_pass "Group 39 (dry-run): writes no batch record"
else
  common_test_fail "Group 39 (dry-run): wrote $(g39_record g39_d)"
fi
if [[ "$(jqf '.dispatch[0].dirty_tree_warning')" == *"src/g39.txt"* ]]; then
  common_test_pass "Group 39 (dry-run): the synthesized dispatch row also carries the warning (dry-run row builder mirror)"
else
  common_test_fail "Group 39 (dry-run): the synthesized dispatch row does not carry the warning ($(jqf '.dispatch[0].dirty_tree_warning'))"
fi
( cd "$WORKDIR" && git show HEAD:src/g39.txt > src/g39.txt )

# (e) Off the declared branch: refused, naming both; and still refused on a later cycle of a
# session that was admitted earlier (the branch test runs every cycle).
( cd "$WORKDIR" && git checkout -q -b g39-side >/dev/null 2>&1 )
run_sut --session g39_e --no-plan-cache -- 9501
g39_expect_refusal "off branch" g39_e off_integration_branch
if [[ "$(jqf '.stop.message')" == *"g39-side"* ]] && [[ "$(jqf '.stop.message')" == *"$G39_BRANCH"* ]]; then
  common_test_pass "Group 39 (off branch): the message names the checked-out and the declared branch"
else
  common_test_fail "Group 39 (off branch): the message does not name both branches ($(jqf '.stop.message'))"
fi
run_sut --session g39_a --no-plan-cache -- 9501
if [ "$(jqf '.stop.reason')" = "off_integration_branch" ] && [ "$(jqf '.dispatch | length')" = "0" ]; then
  common_test_pass "Group 39 (off branch): the branch test still refuses on a later cycle of an admitted session"
else
  common_test_fail "Group 39 (off branch): a later cycle off the branch was not refused (stdout: $LAST_STDOUT)"
fi

# (e2) The NEW pre-mint, session-free early check (commands/orchestrate.md) ALSO refuses
# off-branch, independently of cycle_plan_admission()'s own every-cycle test above -- proving
# the early check does not displace it, only runs ahead of it. Extracted directly from the
# source-store markdown command file (never the deployed copy), matching
# test-force-phases.sh's own STAGE 0 extraction precedent -- the command file is markdown with
# embedded bash, not a sourced script. The refusal text must be byte-identical to the live
# predicate's own, since both call the SAME `_bal_refusal_message` helper.
ORCH_MD="$CORE_DIR/../commands/orchestrate.md"
EARLY_REFUSAL_SNIPPET=$(awk '/^source \.claude\/scripts\/lib\/batch-admission-lib\.sh$/{flag=1} flag{print} flag && /^# early-refusal-block-end/{exit}' "$ORCH_MD")
if [ -z "$EARLY_REFUSAL_SNIPPET" ]; then
  common_test_fail "Group 39 (e2): could not extract the early-refusal block from $ORCH_MD (anchor text drifted?)"
else
  g39_early_err="$(mktemp)"
  ( cd "$WORKDIR" && eval "$EARLY_REFUSAL_SNIPPET" ) >/dev/null 2>"$g39_early_err"
  g39_early_rc=$?
  g39_early_msg="$(cat "$g39_early_err")"
  rm -f "$g39_early_err"
  g39_expected_msg="$( cd "$WORKDIR" && source .claude/scripts/lib/batch-admission-lib.sh && _bal_refusal_message . off_integration_branch )"
  if [ "$g39_early_rc" = "1" ] && [ "$g39_early_msg" = "$g39_expected_msg" ]; then
    common_test_pass "Group 39 (e2): the new pre-mint early check ALSO refuses off-branch, with byte-identical wording to the live predicate"
  else
    common_test_fail "Group 39 (e2): expected rc=1 and matching message, got rc=$g39_early_rc msg='$g39_early_msg' expected='$g39_expected_msg'"
  fi
fi
( cd "$WORKDIR" && git checkout -q "$G39_BRANCH" >/dev/null 2>&1 )

# (f) worktree_isolation: batch is refused loudly, naming the work that implements it.
g39_declare "{\"integration_branch\":\"$G39_BRANCH\",\"worktree_isolation\":\"batch\"}"
run_sut --session g39_f --no-plan-cache -- 9501
g39_expect_refusal "isolation batch" g39_f isolation_unimplemented
if [[ "$(jqf '.stop.message')" == *"$G39_WORK"* ]] && [[ "$LAST_STDERR" == *"ADMISSION REFUSED (isolation_unimplemented)"* ]]; then
  common_test_pass "Group 39 (isolation batch): the message names the implementing work and the refusal is echoed on stderr"
else
  common_test_fail "Group 39 (isolation batch): message or stderr echo missing ($(jqf '.stop.message'))"
fi

# (f2) The NEW pre-mint, session-free early check also refuses isolation_unimplemented,
# session-free (no --session-id needed -- Decision D3: isolation moves early alongside the
# branch check), with wording byte-identical to the live predicate's own refusal.
g39_early_err="$(mktemp)"
( cd "$WORKDIR" && eval "$EARLY_REFUSAL_SNIPPET" ) >/dev/null 2>"$g39_early_err"
g39_early_rc=$?
g39_early_msg="$(cat "$g39_early_err")"
rm -f "$g39_early_err"
g39_expected_msg="$( cd "$WORKDIR" && source .claude/scripts/lib/batch-admission-lib.sh && _bal_refusal_message . isolation_unimplemented )"
if [ "$g39_early_rc" = "1" ] && [ "$g39_early_msg" = "$g39_expected_msg" ]; then
  common_test_pass "Group 39 (f2): the new pre-mint early check ALSO refuses isolation_unimplemented, with byte-identical wording"
else
  common_test_fail "Group 39 (f2): expected rc=1 and matching message, got rc=$g39_early_rc msg='$g39_early_msg' expected='$g39_expected_msg'"
fi

# (g) Neither key declared: no refusal even with dirt outside the state territory, one advisory
# on stderr, and the record carries the checked-out branch with declared false.
g39_declare '{"extensions":{},"version":1}'
g39_write_state
echo "dirt in an undeclaring repository" >> "$WORKDIR/src/g39.txt"
run_sut --session g39_g --no-plan-cache -- 9501
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.stop')" = "null" ] && [ "$(jqf '.dispatch | length')" = "1" ]; then
  common_test_pass "Group 39 (undeclared): an undeclaring repository is never refused"
else
  common_test_fail "Group 39 (undeclared): expected an admitted dispatch (stdout: $LAST_STDOUT, stderr: $LAST_STDERR)"
fi
if [ "$(printf '%s\n' "$LAST_STDERR" | grep -c '^ADVISORY: integration_branch')" = "1" ]; then
  common_test_pass "Group 39 (undeclared): exactly one advisory line names integration_branch"
else
  common_test_fail "Group 39 (undeclared): expected exactly one advisory line (stderr: $LAST_STDERR)"
fi
if jq -e --arg b "$G39_BRANCH" '.integration_branch == $b and .integration_branch_declared == false' "$(g39_record g39_g)" >/dev/null 2>&1; then
  common_test_pass "Group 39 (undeclared): the record carries the checked-out branch, declared false"
else
  common_test_fail "Group 39 (undeclared): record missing or wrong ($(cat "$(g39_record g39_g)" 2>/dev/null || echo '<none>'))"
fi

fi

# Group-scoped teardown: later groups (and a re-run in the same sandbox) must see the non-git
# $WORKDIR and the declarations file every earlier group saw.
rm -rf "$WORKDIR/.git" "$WORKDIR/src" "$g39_batch_dir"
if [ -n "$G39_DECL_BACKUP" ]; then
  mv -f "$G39_DECL_BACKUP" "$G39_DECL"
else
  rm -f "$G39_DECL"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 40: convergence_guard_evaluate -- the probe-non-empty / dispatch-empty shape.
#
# Discriminator argument: every case below asserts THREE things jointly -- `dispatch` empty AND
# a non-empty `deferred`/`blocked`/`aux_dispatch` array AND the counter having moved as expected.
# A predicate keyed on the read-only lock PROBE (`${#probed_dispatch[@]} -eq 0`) cannot satisfy
# this set on Cases A, B, D or G: in every one of those, at least one candidate survives the
# PROBE (so `probed_dispatch` is non-empty) even though the cycle's `out_dispatch_rows` ends up
# empty. Each case is therefore a genuine discriminator, not merely a shape a probe-keyed
# predicate happens to pass too.
#
# REGRESSION CASES for the SUT's four-class guard INVARIANT (progress / remedy / re-admit /
# idle). What each one pins, so a future edit knows which class it broke:
#   Case F -- REMEDY: an aux-only composition leaves the idle tally UNCHANGED and advances the
#             remedy streak (and still writes no plan_cache -- a separate guard's predicate).
#   Case I -- REMEDY one short of the idle threshold: the run does NOT stop, so the cycle the
#             failed_tasks withhold was written to wait for actually happens.
#   Case K -- the remedy streak is BOUNDED: past (MAX_BLOCKER_ESCALATIONS + 1) x batch width the
#             run stops with the remedy message, never the idle cause list.
#   Case L -- RE-ADMIT: a zero-dispatch call carrying --in-flight-tasks moves neither tally.
#   Case M -- control for L: the identical call without the flag is IDLE and stops.
# Cases F, I and L each seed the idle tally to a NON-ZERO value on purpose: "unchanged" is then
# distinguishable from both "incremented" (the idle misclassification) and "reset to 0" (a
# remedy cycle treated as progress, which would let alternating idle/remedy cycles run forever).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 40: convergence_guard_evaluate (probe-non-empty / dispatch-empty shape)"

# Baseline collaborators: the REAL orchestrate-build-dispatch.sh and update-task-status.sh --
# same precaution Group 27 takes against whatever stub an earlier group left installed.
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"

g40_mt_file() { echo "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-$1.json"; }
g40_seed_counter() {
  # Usage: g40_seed_counter <session> <value>
  jq -n --argjson c "$2" '{consecutive_no_dispatch_cycles: $c}' > "$(g40_mt_file "$1")"
}
g40_counter() { jq -r '.consecutive_no_dispatch_cycles // 0' "$(g40_mt_file "$1")" 2>/dev/null; }
g40_remedy() { jq -r '.remedy_cycles_since_dispatch // 0' "$(g40_mt_file "$1")" 2>/dev/null; }

# ── Case A: build-failure exclusion -- orchestrate-build-dispatch.sh stubbed to always fail.
# One eligible candidate whose lock is free (it passes the PROBE, so probed_dispatch is non-empty
# under the old predicate), excluded only at the build-time step. ─────────────────────────────────
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<'EOF'
#!/usr/bin/env bash
echo "Group 40 fixture: forced build failure" >&2
exit 1
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4001, "project_name": "g40_casea", "task_type": "general", "status": "implementing", "description": "Case A: build-failure exclusion", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4001_g40_casea"
mkdir -p "$WORKDIR/specs/4001_g40_casea/plans"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/4001_g40_casea/plans/01_fixture-plan.md"
g40_seed_counter g40a 0
run_sut --session g40a --no-plan-cache -- 4001
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.deferred | length')" -ge 1 ] && \
   [ "$(g40_counter g40a)" = "1" ]; then
  common_test_pass "Group 40 Case A: build-failure exclusion leaves dispatch empty, deferred non-empty, counter incremented to 1"
else
  common_test_fail "Group 40 Case A: expected dispatch empty / deferred non-empty / counter=1, got dispatch=$(jqf '.dispatch | length') deferred=$(jqf '.deferred | length') counter=$(g40_counter g40a) (stdout: $LAST_STDOUT)"
fi
if [[ "$(jqf '.deferred[0].reason')" == *"orchestrate-build-dispatch.sh failed"* ]]; then
  common_test_pass "Group 40 Case A: deferred reason names the build-dispatch failure"
else
  common_test_fail "Group 40 Case A: deferred reason does not name the build-dispatch failure (got: $(jqf '.deferred[0].reason'))"
fi

# ── Case B: acquire-time exclusion (the dominant real-world blind spot) -- a thin task-lock.sh
# wrapper delegates every subcommand to the REAL script except `acquire`, which it forces to
# fail, simulating the TOCTOU race between the read-only check PROBE and the real acquire. ────────
cp "$WORKDIR/.claude/scripts/task-lock.sh" "$WORKDIR/.claude/scripts/task-lock.sh.g40real"
cat > "$WORKDIR/.claude/scripts/task-lock.sh" <<EOF
#!/usr/bin/env bash
if [ "\$1" = "acquire" ]; then
  echo "Group 40 fixture: simulated race -- locked by another session at acquire time" >&2
  exit 1
fi
exec "$WORKDIR/.claude/scripts/task-lock.sh.g40real" "\$@"
EOF
chmod +x "$WORKDIR/.claude/scripts/task-lock.sh"
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4002, "project_name": "g40_caseb", "task_type": "general", "status": "implementing", "description": "Case B: acquire-time exclusion", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4002_g40_caseb"
mkdir -p "$WORKDIR/specs/4002_g40_caseb/plans"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/4002_g40_caseb/plans/01_fixture-plan.md"
g40_seed_counter g40b 0
run_sut --session g40b --no-plan-cache -- 4002
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.deferred | length')" -ge 1 ] && \
   [ "$(g40_counter g40b)" = "1" ]; then
  common_test_pass "Group 40 Case B: acquire-time exclusion leaves dispatch empty, deferred non-empty, counter incremented to 1"
else
  common_test_fail "Group 40 Case B: expected dispatch empty / deferred non-empty / counter=1, got dispatch=$(jqf '.dispatch | length') deferred=$(jqf '.deferred | length') counter=$(g40_counter g40b) (stdout: $LAST_STDOUT)"
fi
if [[ "$(jqf '.deferred[0].reason')" == *"locked by another session at acquire time"* ]]; then
  common_test_pass "Group 40 Case B: deferred reason names the acquire-time lock conflict"
else
  common_test_fail "Group 40 Case B: deferred reason does not name the acquire-time lock conflict (got: $(jqf '.deferred[0].reason'))"
fi
# Restore the REAL task-lock.sh immediately -- Cases C/D/E below all need genuine lock semantics.
cp "$WORKDIR/.claude/scripts/task-lock.sh.g40real" "$WORKDIR/.claude/scripts/task-lock.sh"
rm -f "$WORKDIR/.claude/scripts/task-lock.sh.g40real"
chmod +x "$WORKDIR/.claude/scripts/task-lock.sh"

# ── Case C: legitimate reset preserved -- a cycle that genuinely dispatches, counter pre-seeded
# to 2, must still clear it to 0 and carry no convergence_guard verdict. ───────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4003, "project_name": "g40_casec", "task_type": "general", "status": "not_started", "description": "Case C: legitimate reset preserved", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4003_g40_casec"
g40_seed_counter g40c 2
run_sut --session g40c --no-plan-cache -- 4003
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.dispatch | length')" = "1" ]; then
  common_test_pass "Group 40 Case C: the candidate genuinely dispatches this cycle"
else
  common_test_fail "Group 40 Case C: expected a genuine dispatch, got exit=$LAST_EXIT stdout: $LAST_STDOUT"
fi
if [ "$(g40_counter g40c)" = "0" ]; then
  common_test_pass "Group 40 Case C: the counter resets to 0 on a genuinely dispatching cycle"
else
  common_test_fail "Group 40 Case C: expected counter 0, got $(g40_counter g40c)"
fi
if [ "$(jqf '.stop')" = "null" ]; then
  common_test_pass "Group 40 Case C: no convergence_guard (or any) stop verdict on a dispatching cycle"
else
  common_test_fail "Group 40 Case C: unexpected stop verdict: $(jqf '.stop')"
fi

# ── Case D: the stop verdict is now reachable -- counter pre-seeded to 2 plus Case A's
# build-failure stub reinstalled; this cycle is the THIRD consecutive zero-dispatch cycle. ─────────
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<'EOF'
#!/usr/bin/env bash
echo "Group 40 fixture: forced build failure" >&2
exit 1
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4004, "project_name": "g40_cased", "task_type": "general", "status": "implementing", "description": "Case D: the stop verdict is now reachable", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4004_g40_cased"
mkdir -p "$WORKDIR/specs/4004_g40_cased/plans"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/4004_g40_cased/plans/01_fixture-plan.md"
g40_seed_counter g40d 2
run_sut --session g40d --no-plan-cache -- 4004
if [ "$(jqf '.stop.reason')" = "convergence_guard" ] && [ "$(jqf '.dispatch | length')" = "0" ] && \
   [ "$(g40_counter g40d)" = "3" ]; then
  common_test_pass "Group 40 Case D: stop_reason=convergence_guard fires on the third consecutive zero-dispatch cycle, dispatch empty, counter=3"
else
  common_test_fail "Group 40 Case D: expected stop.reason=convergence_guard / dispatch empty / counter=3, got stop=$(jqf '.stop') dispatch=$(jqf '.dispatch | length') counter=$(g40_counter g40d)"
fi
g40_case_d_msg=$(jqf '.stop.message')
if [[ "$g40_case_d_msg" == *"acquire-time lock conflict"* ]] && [[ "$g40_case_d_msg" == *"orchestrate-build-dispatch.sh failure"* ]]; then
  common_test_pass "Group 40 Case D: stop.message names both the acquire-time and build-failure exclusion classes"
else
  common_test_fail "Group 40 Case D: stop.message is missing the acquire-time or build-failure class (got: '$g40_case_d_msg')"
fi
# Restore the REAL orchestrate-build-dispatch.sh -- Case E below needs it (dry-run never reaches
# it anyway, but leaving the stub in place would be a latent trap for any future case added here).
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"

# ── Case E: dry-run path reached, nothing persisted -- CORRECTED from the plan's literal wording.
# Verified empirically (not merely read from source) that under --dry-run, orchestrate-cycle-
# plan.sh's mt_json initializer gates its READ of the state file on `dry_run != true` (the exact
# same condition mt_save() gates its WRITE on, immediately below it) -- so a --dry-run invocation
# NEVER reads a pre-existing counter value, not only never persists one. A single --dry-run
# invocation can therefore only ever move the counter 0 -> 1 in memory, never reach the
# threshold of 3 regardless of what is pre-seeded on disk; `stop.reason == "convergence_guard"`
# is consequently unreachable from a single dry-run cycle by construction, not merely preserved
# as a read-only computation the way the plan's Design Decision 4 characterized it. This is a
# genuine discovery, not a choice: see the implementation summary's Plan Deviations section and
# this task's issue log. The corrected assertion pins what IS true: the guard still reaches and
# evaluates (dispatch empty, deferred non-empty, no crash), and the pre-existing on-disk value is
# byte-UNCHANGED (never read, never written) -- the strongest form of "exactly today's dry-run
# posture, preserved rather than changed" that is actually true of this code path.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4005, "project_name": "g40_casee", "task_type": "general", "status": "implementing", "description": "Case E: dry-run path reached, nothing persisted", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
bash "$WORKDIR/.claude/scripts/task-lock.sh" acquire 4005 research g40_other_session >/dev/null 2>&1
g40_seed_counter g40e 2
g40_casee_before=$(cat "$(g40_mt_file g40e)")
run_sut --session g40e --dry-run -- 4005
g40_casee_after=$(cat "$(g40_mt_file g40e)")
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.deferred | length')" -ge 1 ]; then
  common_test_pass "Group 40 Case E: the dry-run guard call is reached (dispatch empty, deferred non-empty)"
else
  common_test_fail "Group 40 Case E: expected dispatch empty / deferred non-empty, got dispatch=$(jqf '.dispatch | length') deferred=$(jqf '.deferred | length') (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.stop')" = "null" ]; then
  common_test_pass "Group 40 Case E: no stop verdict on a single dry-run cycle (the pre-seeded 2 is never read, so the in-memory counter can only reach 1)"
else
  common_test_fail "Group 40 Case E: unexpected stop verdict on a single dry-run cycle: $(jqf '.stop')"
fi
if [ "$g40_casee_before" = "$g40_casee_after" ]; then
  common_test_pass "Group 40 Case E: the on-disk counter is byte-identical before and after --dry-run (never read, never written)"
else
  common_test_fail "Group 40 Case E: the on-disk state file changed across a --dry-run cycle (before: $g40_casee_before, after: $g40_casee_after)"
fi
bash "$WORKDIR/.claude/scripts/task-lock.sh" release 4005 g40_other_session >/dev/null 2>&1 || true

# ── Case F: an aux-only composition is a REMEDY cycle, not an idle one -- Group 10's
# blocker-research aux_pending fixture reused in live mode: out_aux_dispatch_rows gains a row
# while out_dispatch_rows stays empty. The idle tally is seeded to 1 so "unchanged" (1) is
# distinguishable from "incremented" (2) and from "reset" (0). ─────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4006, "project_name": "g40_casef", "task_type": "general", "status": "implementing", "description": "Case F: aux-only is a remedy cycle, not an idle one", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4006_g40_casef"
mkdir -p "$WORKDIR/specs/4006_g40_casef/plans"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/4006_g40_casef/plans/01_fixture-plan.md"
jq -n --arg t "4006" '{consecutive_no_dispatch_cycles: 1, aux_pending: {($t): {kind: "blocker-research", blocker_desc: "Group 40 Case F fixture blocker"}}}' \
  > "$(g40_mt_file g40f)"
run_sut --session g40f -- 4006
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.aux_dispatch | length')" -ge 1 ] && \
   [ "$(g40_counter g40f)" = "1" ]; then
  common_test_pass "Group 40 Case F: an aux-only composition (dispatch empty, aux_dispatch non-empty) leaves the idle tally UNCHANGED at its seeded 1 -- a remedy cycle is not an idle cycle"
else
  common_test_fail "Group 40 Case F: expected dispatch empty / aux_dispatch non-empty / idle tally unchanged at 1 (2 = counted as idle, 0 = treated as progress), got dispatch=$(jqf '.dispatch | length') aux_dispatch=$(jqf '.aux_dispatch | length') counter=$(g40_counter g40f)"
fi
if [ "$(g40_remedy g40f)" = "1" ] && [ "$(jqf '.stop')" = "null" ]; then
  common_test_pass "Group 40 Case F: the remedy streak advances to 1 and no stop verdict is produced"
else
  common_test_fail "Group 40 Case F: expected remedy_cycles_since_dispatch=1 and stop=null, got remedy=$(g40_remedy g40f) stop=$(jqf '.stop')"
fi
if echo "$LAST_STDERR" | grep -q "convergence guard: remedy cycle (aux-only: .*#4006 (blocker-research)) -- NOT counted as idle"; then
  common_test_pass "Group 40 Case F: stderr names the remedy cycle and the row that made it one"
else
  common_test_fail "Group 40 Case F: expected the remedy-cycle stderr note naming #4006 (blocker-research), got: $LAST_STDERR"
fi
if [ "$(jq -r '.plan_cache // "null"' "$(g40_mt_file g40f)")" = "null" ]; then
  common_test_pass "Group 40 Case F: no plan_cache is written for an aux-only composition (consistent with the plan_cache write guard's own out_dispatch_rows-only predicate)"
else
  common_test_fail "Group 40 Case F: plan_cache was unexpectedly written for an aux-only composition"
fi

# ── Case G: H1 hard-mode phase-selection refusal -- Group 9 Case A's non-conforming-heading
# fixture reused as the SOLE candidate: H1 refuses it before a dispatch row is ever built. ─────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4007, "project_name": "g40_caseg", "task_type": "general", "status": "implementing", "description": "Case G: H1 hard-mode phase-selection refusal", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4007_g40_caseg"
mkdir -p "$WORKDIR/specs/4007_g40_caseg/plans"
cat > "$WORKDIR/specs/4007_g40_caseg/plans/01_fixture-plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
### Phase 3a: Bad heading [NOT STARTED]
EOF
g40_seed_counter g40g 0
run_sut --session g40g --hard -- 4007
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.blocked | length')" -ge 1 ] && \
   [ "$(g40_counter g40g)" = "1" ]; then
  common_test_pass "Group 40 Case G: an H1 hard-mode phase-selection refusal (dispatch empty, blocked non-empty) still increments the counter"
else
  common_test_fail "Group 40 Case G: expected dispatch empty / blocked non-empty / counter=1, got dispatch=$(jqf '.dispatch | length') blocked=$(jqf '.blocked | length') counter=$(g40_counter g40g)"
fi

# ── Case H: convergence-guard attribution -- a cross_batch file_scope_collision recorded THIS
# cycle (candidate #4008 overlaps in-flight, non-candidate project #4009) on the third
# consecutive zero-dispatch cycle must have stop.message NAME both the colliding project and the
# waiting candidate, prepended to the existing mechanism-level sentence. ──────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4008, "project_name": "g40_caseh", "task_type": "general", "status": "not_started", "description": "Case H: candidate deferring on a cross_batch collision", "dependencies": [], "file_scope": ["scope/g40h"]},
    {"project_number": 4009, "project_name": "g40_caseh_blocker", "task_type": "general", "status": "implementing", "description": "Case H: in-flight, non-candidate colliding project", "dependencies": [], "file_scope": ["scope/g40h"]}
  ]
}
EOF
reset_lock_dirs
g40_seed_counter g40h 2
run_sut --session g40h --no-plan-cache -- 4008
if [ "$(jqf '.stop.reason')" = "convergence_guard" ] && [ "$(jqf '.dispatch | length')" = "0" ] && \
   [ "$(g40_counter g40h)" = "3" ]; then
  common_test_pass "Group 40 Case H: stop_reason=convergence_guard fires, dispatch empty, counter=3"
else
  common_test_fail "Group 40 Case H: expected stop.reason=convergence_guard / dispatch empty / counter=3, got stop=$(jqf '.stop') dispatch=$(jqf '.dispatch | length') counter=$(g40_counter g40h)"
fi
g40h_msg=$(jqf '.stop.message')
if [[ "$g40h_msg" == *"#4009"* ]] && [[ "$g40h_msg" == *"#4008"* ]] && [[ "$g40h_msg" == *"consecutive cycles with zero dispatched tasks"* ]]; then
  common_test_pass "Group 40 Case H: stop.message names both colliding candidate #4009 and waiting candidate #4008, with the mechanism-level sentence still present"
else
  common_test_fail "Group 40 Case H: stop.message does not name the colliding/waiting candidates as expected (got: '$g40h_msg')"
fi

# ── Case I: a colliding project whose needs_human verdict is caused by an outstanding
# blocker-research obligation is NOT charged to failed_tasks, so it is NOT labelled with the
# "(failed this session...)" clause. Candidate #4012 (status not_started) overlaps #4011, a
# discharge-eligible "blocked" candidate (Group 38's own fixture shape) that is ALSO one of this
# cycle's own positional candidates and therefore admits normally at admission time (so #4012
# genuinely defers citing it). The idle tally is seeded to 2 -- ONE cycle short of the stop --
# and this cycle is aux-only, so it is the exact shape in which counting a remedy cycle as idle
# stops the batch on the very cycle its own blocked[] row says the remedy needs. A seeded aux_pending blocker-research obligation overrides
# #4011's own triage classification to needs_human AFTER admission has already run, but the SAME
# cycle also emits an aux_dispatch[] row (kind: blocker-research, aux_emit_kind[4011] is set by
# the aux decision block since no .blocker-research.json carrier exists yet) for #4011, so Group
# 44's remedy-in-flight withhold keeps #4011 OUT of failed_tasks this cycle (the charge is
# deferred, not forgiven -- see the needs_human charge-site exemption in
# docs/architecture/orchestrate-state-machine.md). This is the exact "second needs_human source"
# scenario named in that exemption's own rationale: the blocker-research round is precisely the
# round the post-triage override forces back to needs_human, so the withhold must cover it too,
# not only the plan-revision round. ──────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4010, "project_name": "g40_casei_dep", "task_type": "general", "status": "completed", "description": "Case I: completed dependency for the discharge fixture", "dependencies": [], "file_scope": []},
    {"project_number": 4011, "project_name": "g40_casei_blocker", "task_type": "general", "status": "blocked", "previous_status": "implementing", "description": "Case I: discharge-eligible, overridden to needs_human by a seeded blocker-research obligation", "dependencies": [4010], "file_scope": ["scope/g40i"]},
    {"project_number": 4012, "project_name": "g40_casei", "task_type": "general", "status": "not_started", "description": "Case I: candidate overlapping #4011's declared scope", "dependencies": [], "file_scope": ["scope/g40i"]}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4011_g40_casei_blocker"
mkdir -p "$WORKDIR/specs/4011_g40_casei_blocker"
jq -n --argjson c 2 --arg t "4011" '{consecutive_no_dispatch_cycles: $c, aux_pending: {($t): {kind: "blocker-research", blocker_desc: "widget X is missing"}}}' \
  > "$(g40_mt_file g40i)"
run_sut --session g40i --no-plan-cache -- 4011 4012
if [ "$(jqf '.stop')" = "null" ] && [ "$(jqf '.dispatch | length')" = "0" ]; then
  common_test_pass "Group 40 Case I: a remedy cycle one short of the idle threshold does NOT stop the run (no convergence_guard verdict), dispatch empty"
else
  common_test_fail "Group 40 Case I: expected stop=null / dispatch empty -- the guard must not deny the next cycle the failed_tasks withhold waits for; got stop=$(jqf '.stop') dispatch=$(jqf '.dispatch | length')"
fi
if [ "$(g40_counter g40i)" = "2" ] && [ "$(g40_remedy g40i)" = "1" ]; then
  common_test_pass "Group 40 Case I: the idle tally stays at its seeded 2 and the remedy streak advances to 1"
else
  common_test_fail "Group 40 Case I: expected idle tally 2 / remedy streak 1, got idle=$(g40_counter g40i) remedy=$(g40_remedy g40i)"
fi
if [ "$(jqf '.blocked | map(select(.task == 4011)) | length')" = "1" ]; then
  common_test_pass "Group 40 Case I: #4011 is routed to needs_human (blocked[]) by the seeded blocker-research obligation"
else
  common_test_fail "Group 40 Case I: expected #4011 in blocked[] (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.failed_tasks // [] | index(4011) // "absent"')" = "absent" ]; then
  common_test_pass "Group 40 Case I: #4011 is NOT charged to failed_tasks (remedy-in-flight withhold: a blocker-research aux row was prepared for it this same cycle)"
else
  common_test_fail "Group 40 Case I: expected #4011 absent from failed_tasks (the remedy-in-flight withhold should apply), got failed_tasks=$(jqf '.failed_tasks')"
fi
if [ "$(jqf '.aux_dispatch | map(select(.task == 4011 and .kind == "blocker-research")) | length')" = "1" ]; then
  common_test_pass "Group 40 Case I: an aux_dispatch[] row (kind: blocker-research) was emitted for #4011 this same cycle"
else
  common_test_fail "Group 40 Case I: expected one aux_dispatch[] row for #4011 kind=blocker-research (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.deferred | map(select(.task == 4012)) | length')" = "1" ]; then
  common_test_pass "Group 40 Case I: waiting candidate #4012 is deferred behind #4011, not dropped"
else
  common_test_fail "Group 40 Case I: expected #4012 in deferred[] (stdout: $LAST_STDOUT)"
fi

# ── Case J: no collision-class defer_ledger entries this cycle -- the message is BYTE-IDENTICAL
# to the pre-attribution-clause text (Case D's own fixture shape, re-run standalone, carries no
# file_scope overlap at all, so the attribution clause is empty). ──────────────────────────────
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<'EOF'
#!/usr/bin/env bash
echo "Group 40 fixture: forced build failure" >&2
exit 1
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4013, "project_name": "g40_casej", "task_type": "general", "status": "implementing", "description": "Case J: no-collision control", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4013_g40_casej"
mkdir -p "$WORKDIR/specs/4013_g40_casej/plans"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/4013_g40_casej/plans/01_fixture-plan.md"
g40_seed_counter g40j 2
run_sut --session g40j --no-plan-cache -- 4013
g40j_msg=$(jqf '.stop.message')
if [ "$(jqf '.stop.reason')" = "convergence_guard" ] && [[ "$g40j_msg" != *"is blocking"* ]] && \
   [[ "$g40j_msg" == "3 consecutive cycles with zero dispatched tasks"* ]]; then
  common_test_pass "Group 40 Case J: with no collision-class defer_ledger entries this cycle, stop.message carries no attribution clause and matches today's text"
else
  common_test_fail "Group 40 Case J: expected an unprefixed, attribution-free message starting with '3 consecutive cycles...' (got: '$g40j_msg')"
fi
# ── Case K: the remedy streak is bounded. Case F's aux-only fixture as a batch of ONE, so the
# bound is (MAX_BLOCKER_ESCALATIONS + 1) x 1 = 3. Seeded at 2, this cycle reaches the bound
# exactly (3) and must NOT stop; seeded at 3, this cycle exceeds it (4) and must stop with the
# REMEDY message -- naming the row and the missing carrier -- never the idle cause list. ───────
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4014, "project_name": "g40_casek", "task_type": "general", "status": "implementing", "description": "Case K: remedy streak bound", "dependencies": [], "file_scope": []}
  ]
}
EOF
for g40k_seed in 2 3; do
  reset_lock_dirs
  rm -rf "$WORKDIR/specs/4014_g40_casek"
  mkdir -p "$WORKDIR/specs/4014_g40_casek/plans"
  printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/4014_g40_casek/plans/01_fixture-plan.md"
  jq -n --arg t "4014" --argjson r "$g40k_seed" '{consecutive_no_dispatch_cycles: 0, remedy_cycles_since_dispatch: $r, aux_pending: {($t): {kind: "blocker-research", blocker_desc: "Group 40 Case K fixture blocker"}}}' \
    > "$(g40_mt_file "g40k$g40k_seed")"
  run_sut --session "g40k$g40k_seed" -- 4014
  if [ "$g40k_seed" = "2" ]; then
    if [ "$(jqf '.stop')" = "null" ] && [ "$(jqf '.aux_dispatch | length')" -ge 1 ] && [ "$(g40_remedy g40k2)" = "3" ]; then
      common_test_pass "Group 40 Case K: a remedy streak AT the bound (3 of 3 for a batch of one) does not stop the run"
    else
      common_test_fail "Group 40 Case K: expected stop=null / aux_dispatch non-empty / remedy streak 3 at the bound, got stop=$(jqf '.stop') aux_dispatch=$(jqf '.aux_dispatch | length') remedy=$(g40_remedy g40k2) ($LAST_STDERR)"
    fi
  else
    if [ "$(jqf '.stop.reason')" = "convergence_guard" ] && [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(g40_remedy g40k3)" = "4" ]; then
      common_test_pass "Group 40 Case K: a remedy streak PAST the bound (4 > 3) stops the run with stop_reason=convergence_guard"
    else
      common_test_fail "Group 40 Case K: expected stop.reason=convergence_guard / dispatch empty / remedy streak 4, got stop=$(jqf '.stop') dispatch=$(jqf '.dispatch | length') remedy=$(g40_remedy g40k3)"
    fi
    g40k_msg=$(jqf '.stop.message')
    if [[ "$g40k_msg" == "4 consecutive remedy-only cycles"* ]] && [[ "$g40k_msg" == *"#4014 (blocker-research)"* ]] && \
       [[ "$g40k_msg" == *"remedy carrier is probably not being written"* ]] && [[ "$g40k_msg" == *".blocker-research.json"* ]]; then
      common_test_pass "Group 40 Case K: stop.message is the REMEDY message -- the count, the row's candidate and kind, and the missing carrier"
    else
      common_test_fail "Group 40 Case K: stop.message is not the remedy message (got: '$g40k_msg')"
    fi
    if [[ "$g40k_msg" != *"consecutive cycles with zero dispatched tasks"* ]] && [[ "$g40k_msg" != *"acquire-time lock conflict (another session"* ]]; then
      common_test_pass "Group 40 Case K: the remedy stop does not carry the idle stop's lock/build cause list"
    else
      common_test_fail "Group 40 Case K: the remedy stop is carrying the idle cause list, which misdirects an operator (got: '$g40k_msg')"
    fi
    if [ "$(g40_counter g40k3)" = "0" ]; then
      common_test_pass "Group 40 Case K: the idle tally is untouched by the remedy stop"
    else
      common_test_fail "Group 40 Case K: expected idle tally 0 after a remedy stop, got $(g40_counter g40k3)"
    fi
  fi
done

# ── Cases L and M: the SAME zero-dispatch, zero-aux call (Case A's forced build failure, idle
# tally seeded to 2) with and without --in-flight-tasks. With a sibling still in flight (Case L)
# the call is a rolling re-admit, not a cycle boundary: neither tally moves and nothing stops.
# Without it (Case M) the call is a genuine third idle cycle and stops. The registered batch is
# seeded as [4015, 4016] so the in-flight sibling is a batch member. ──────────────────────────
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<'EOF'
#!/usr/bin/env bash
echo "Group 40 fixture: forced build failure" >&2
exit 1
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4015, "project_name": "g40_casel", "task_type": "general", "status": "implementing", "description": "Cases L/M: the re-admitted candidate, excluded at build time", "dependencies": [], "file_scope": ["scope/g40l_4015"]},
    {"project_number": 4016, "project_name": "g40_casel_inflight", "task_type": "general", "status": "implementing", "description": "Cases L/M: the still-in-flight sibling", "dependencies": [], "file_scope": ["scope/g40l_4016"]}
  ]
}
EOF
for g40lm in l m; do
  reset_lock_dirs
  rm -rf "$WORKDIR/specs/4015_g40_casel"
  mkdir -p "$WORKDIR/specs/4015_g40_casel/plans"
  printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$WORKDIR/specs/4015_g40_casel/plans/01_fixture-plan.md"
  jq -n '{task_numbers: [4015, 4016], consecutive_no_dispatch_cycles: 2, remedy_cycles_since_dispatch: 1}' > "$(g40_mt_file "g40$g40lm")"
  if [ "$g40lm" = "l" ]; then
    run_sut --session g40l --no-plan-cache --in-flight-tasks "4016" -- 4015  # task-ref-ok: command-usage example, category 3 (flag takes a number)
    if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.aux_dispatch | length')" = "0" ] && [ "$(jqf '.deferred | length')" -ge 1 ]; then
      common_test_pass "Group 40 Case L: the re-admit call emits no dispatch and no aux row (deferred non-empty)"
    else
      common_test_fail "Group 40 Case L: expected dispatch empty / aux_dispatch empty / deferred non-empty (stdout: $LAST_STDOUT)"
    fi
    if [ "$(g40_counter g40l)" = "2" ] && [ "$(g40_remedy g40l)" = "1" ] && [ "$(jqf '.stop')" = "null" ]; then
      common_test_pass "Group 40 Case L: a zero-dispatch call carrying --in-flight-tasks leaves the idle tally (2) and the remedy streak (1) UNCHANGED and does not stop"
    else
      common_test_fail "Group 40 Case L: expected idle tally 2 / remedy streak 1 / stop=null -- a re-admit call is not a cycle boundary; got idle=$(g40_counter g40l) remedy=$(g40_remedy g40l) stop=$(jqf '.stop')"
    fi
    if echo "$LAST_STDERR" | grep -q "convergence guard: re-admit call with 1 sibling(s) still in flight dispatched nothing -- NOT counted as idle"; then
      common_test_pass "Group 40 Case L: stderr names the re-admit exclusion"
    else
      common_test_fail "Group 40 Case L: expected the re-admit stderr note, got: $LAST_STDERR"
    fi
  else
    run_sut --session g40m --no-plan-cache -- 4015
    if [ "$(jqf '.stop.reason')" = "convergence_guard" ] && [ "$(g40_counter g40m)" = "3" ] && [ "$(g40_remedy g40m)" = "1" ]; then
      common_test_pass "Group 40 Case M: the identical call WITHOUT --in-flight-tasks is idle -- tally 2 -> 3, stop_reason=convergence_guard, remedy streak untouched"
    else
      common_test_fail "Group 40 Case M: expected stop.reason=convergence_guard / idle tally 3 / remedy streak 1, got stop=$(jqf '.stop') idle=$(g40_counter g40m) remedy=$(g40_remedy g40m)"
    fi
    g40m_msg=$(jqf '.stop.message')
    if [[ "$g40m_msg" == "3 consecutive cycles with zero dispatched tasks"* ]] && \
       [[ "$g40m_msg" == *"Remedy cycles (aux_dispatch rows only) and rolling re-admit calls (--in-flight-tasks) are excluded from this count"* ]] && \
       [[ "$g40m_msg" == *"1 remedy-only cycle(s) ran since the last real dispatch and are not part of this count"* ]]; then
      common_test_pass "Group 40 Case M: the idle stop.message states what its count excludes and reports the uncounted remedy cycle"
    else
      common_test_fail "Group 40 Case M: the idle stop.message does not state its exclusions (got: '$g40m_msg')"
    fi
  fi
done

# Restore the REAL orchestrate-build-dispatch.sh before the group-scoped teardown below.
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"

# Group-scoped teardown: restore the REAL orchestrate-build-dispatch.sh and update-task-status.sh
# so a re-run of this suite in the same sandbox, or any group appended after this one, sees the
# real collaborators rather than this group's last-installed stub.
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 41: per-cycle `task-lock.sh reap` call (Phase 5 of the same-process-liveness-reap fix)
# -- fires in a non-dry-run cycle (co-sited with section (a)'s session-heartbeat/queue-heartbeat
# refreshes), is suppressed under --dry-run, and is silent (no stderr noise) on a no-op sweep.
# Stubs orchestrate-build-dispatch.sh and update-task-status.sh (Group 4/5's own convention for
# a LIVE fixture) so the one dispatched candidate below is a minimal, self-contained live cycle
# -- the real task-lock.sh is this suite's unmodified collaborator throughout, per this file's
# own header.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 41: per-cycle reap call -- non-dry-run fires, --dry-run suppressed, no-op silent"

G41_ARGV_LOG="$WORKDIR/g41-build-dispatch-argv.log"
: > "$G41_ARGV_LOG"
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$G41_ARGV_LOG"
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/g41-fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<EOF
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4101, "project_name": "g41_simple_candidate", "task_type": "general", "status": "researched", "description": "Group 41: minimal live dispatch to exercise the per-cycle reap call", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs

# ── Case A: a genuinely stale, reap-eligible orphaned lock (unrelated project #4199, far in the
# past, no pid field at all -- holder_is_live() deterministically reports not-live for an
# unresolvable pid, same as the pre-existing raw `kill -0` check always did for this exact
# fixture shape) is removed by a single non-dry-run cycle, with a reaped: line on stderr only,
# never stdout. ─────────────────────────────────────────────────────────────────────────────────
mkdir -p "$WORKDIR/specs/4199_g41_orphan/.lock"
cat > "$WORKDIR/specs/4199_g41_orphan/.lock/holder.json" <<'EOF'
{"session_id": "G41_ORPHAN_SESSION", "task_number": 4199, "operation": "implement", "acquired_at": "2020-01-01T00:00:00Z", "heartbeat_at": "2020-01-01T00:00:00Z", "command": "test"}
EOF

run_sut --session g41a -- 4101

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 41 Case A: SUT exits 0"
else
  common_test_fail "Group 41 Case A: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ ! -d "$WORKDIR/specs/4199_g41_orphan/.lock" ]; then
  common_test_pass "Group 41 Case A: the orphaned lock at #4199 was reaped by the per-cycle call"
else
  common_test_fail "Group 41 Case A: the orphaned lock at specs/4199_g41_orphan/.lock survived a non-dry-run cycle"
fi
if [[ "$LAST_STDERR" == *"reaped:"* ]] && [[ "$LAST_STDERR" == *"4199"* ]]; then
  common_test_pass "Group 41 Case A: a reaped: line naming #4199 appears on stderr"
else
  common_test_fail "Group 41 Case A: expected a reaped: line naming #4199 on stderr, got: $LAST_STDERR"
fi
if ! echo "$LAST_STDOUT" | grep -q "^reaped:"; then
  common_test_pass "Group 41 Case A: stdout carries no raw reaped: line (the JSON contract is preserved)"
else
  common_test_fail "Group 41 Case A: a raw reaped: line leaked into stdout, corrupting the JSON contract: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | jq -e . >/dev/null 2>&1; then
  common_test_pass "Group 41 Case A: stdout is still valid, parseable JSON"
else
  common_test_fail "Group 41 Case A: stdout is not valid JSON: $LAST_STDOUT"
fi

# ── Case B: the SAME orphaned-lock fixture shape at #4198, but --dry-run -- the reap call never
# fires, so the lock survives and no reaped: line appears. ────────────────────────────────────
mkdir -p "$WORKDIR/specs/4198_g41_orphan_dry/.lock"
cat > "$WORKDIR/specs/4198_g41_orphan_dry/.lock/holder.json" <<'EOF'
{"session_id": "G41_ORPHAN_DRY_SESSION", "task_number": 4198, "operation": "implement", "acquired_at": "2020-01-01T00:00:00Z", "heartbeat_at": "2020-01-01T00:00:00Z", "command": "test"}
EOF

run_sut --session g41b --dry-run -- 4101

if [ -d "$WORKDIR/specs/4198_g41_orphan_dry/.lock" ]; then
  common_test_pass "Group 41 Case B: --dry-run never calls reap -- the orphaned lock at #4198 survives"
else
  common_test_fail "Group 41 Case B: the orphaned lock at specs/4198_g41_orphan_dry/.lock was unexpectedly removed under --dry-run"
fi
if [[ "$LAST_STDERR" != *"reaped:"* ]]; then
  common_test_pass "Group 41 Case B: no reaped: line on stderr under --dry-run"
else
  common_test_fail "Group 41 Case B: unexpected reaped: line on stderr under --dry-run: $LAST_STDERR"
fi
rm -rf "$WORKDIR/specs/4198_g41_orphan_dry"

# ── Case C: a non-dry-run cycle with nothing stale enough to reap produces no reaped: line at
# all -- the common no-op case adds no cycle noise. ────────────────────────────────────────────
reset_lock_dirs
run_sut --session g41c -- 4101
if [[ "$LAST_STDERR" != *"reaped:"* ]]; then
  common_test_pass "Group 41 Case C: a no-op sweep (nothing stale) produces no reaped: line on stderr"
else
  common_test_fail "Group 41 Case C: unexpected reaped: line on a no-op sweep: $LAST_STDERR"
fi

# Group-scoped teardown: restore the REAL orchestrate-build-dispatch.sh and update-task-status.sh
# (this is currently the last group, but kept for symmetry with Group 40's own discipline so any
# group appended after this one is unaffected by this group's stub).
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 42: dependency-tagged failed_tasks re-derivation -- a failed_tasks entry charged by the
# dependency verdict is re-derived from current specs/state.json every cycle and retracted once
# its cause is gone (Cases A, E), while an untagged entry charged by any other cause stays
# permanent-for-the-session even when its own dependencies[] would otherwise clear (Cases B, D) --
# the provenance-tag gate that keeps a blanket re-check from wrongly un-charging an unrelated
# cause. Every exclusion that persists now emits a reasoned blocked[] row every cycle (Cases B, C,
# D), so all_terminal can never again be reported with dispatch[], deferred[] and blocked[] all
# empty while a live task sits silently dropped (Case F is the plain control proving an ordinary
# live task never reports all_terminal at all).
#
# Cases A and E need a REAL (non-dry-run) cycle so the retraction is actually persisted to the
# per-session multi-task state file; both stub orchestrate-build-dispatch.sh and
# update-task-status.sh (Group 18/41's own minimal-LIVE-cycle convention) so a retracted
# candidate's resulting dispatch exercises only this SUT's own composition, not the real
# collaborators' behavior. Cases B and D also need a REAL cycle (to prove the ON-DISK entry is
# NOT retracted, not merely that --dry-run never persists), but never reach dispatch, so no stub
# is needed for them. Case C's candidate stays blocked across both its cycles for the same
# reason. Case F uses --dry-run (Group 1's own style): it only exercises composition logic, never
# persistence.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 42: dependency-tagged failed_tasks re-derivation, retraction, provenance gating, fixed-point propagation, and the closed all-terminal silence"

cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/g42-fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

# ── Case A (the measured sequence): charge, fix the cause, run the next cycle in the SAME
# session -- the task is dispatched rather than silently dropped. ───────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4201, "project_name": "g42a_dep_retract", "task_type": "general", "status": "not_started", "description": "dependency-charged, then the blocking edge is removed mid-session", "dependencies": [4299], "file_scope": []},
    {"project_number": 4299, "project_name": "g42a_predecessor", "task_type": "general", "status": "abandoned", "description": "non-completed terminal predecessor", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
g42a_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g42a.json"
rm -f "$g42a_mt_state"

# Cycle 1 dispatches nothing (the task is charged/blocked), so no plan_cache is ever written --
# --no-plan-cache is included defensively only, matching the plan's own conservative guidance.
run_sut --session g42a --no-plan-cache -- 4201

if [ "$(jqf '.blocked | map(select(.task == 4201)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 4201)) | .[0].reason')" = "a predecessor dependency reached a non-completed terminal status or is itself failed; this task can never proceed" ]; then
  common_test_pass "Group 42 Case A: cycle 1 charges candidate #4201 with the dependency blocked[] row"
else
  common_test_fail "Group 42 Case A: cycle 1 did not charge/row #4201 as expected (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r '.failed_tasks | index(4201) != null' "$g42a_mt_state" 2>/dev/null)" = "true" ] && \
   [ "$(jq -r '.failed_tasks_cause["4201"] // ""' "$g42a_mt_state" 2>/dev/null)" = "dependency" ]; then
  common_test_pass "Group 42 Case A: cycle 1 persists failed_tasks_cause[4201] = \"dependency\""
else
  common_test_fail "Group 42 Case A: expected #4201 tagged dependency in $g42a_mt_state, got: $(cat "$g42a_mt_state" 2>/dev/null)"
fi

# Remove the blocking cause -- the dead dependency edge is dropped, exactly as in the measured
# incident -- leaving every remaining dependency (none) completed.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4201, "project_name": "g42a_dep_retract", "task_type": "general", "status": "not_started", "description": "dependency-charged, then the blocking edge is removed mid-session", "dependencies": [], "file_scope": []},
    {"project_number": 4299, "project_name": "g42a_predecessor", "task_type": "general", "status": "abandoned", "description": "non-completed terminal predecessor", "dependencies": [], "file_scope": []}
  ]
}
EOF

# Cycle 2, the SAME session: this cycle DOES build a real dispatch row, but it is also the last
# call in this case, so there is nothing after it to replay -- --no-plan-cache is again included
# defensively only.
run_sut --session g42a --no-plan-cache -- 4201

if [ "$(jqf '.dispatch | map(select(.task == 4201)) | length')" = "1" ]; then
  common_test_pass "Group 42 Case A: cycle 2 (SAME session) dispatches candidate #4201 instead of silently dropping it"
else
  common_test_fail "Group 42 Case A: cycle 2 did not dispatch #4201 (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.stop')" = "null" ] || [ "$(jqf '.stop.reason')" != "all_terminal" ]; then
  common_test_pass "Group 42 Case A: cycle 2 does not report stop.reason == all_terminal"
else
  common_test_fail "Group 42 Case A: cycle 2 wrongly reported stop.reason == all_terminal (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r '.failed_tasks | index(4201) == null' "$g42a_mt_state" 2>/dev/null)" = "true" ] && \
   [ "$(jq -r '.failed_tasks_cause | has("4201") | not' "$g42a_mt_state" 2>/dev/null)" = "true" ]; then
  common_test_pass "Group 42 Case A: cycle 2 retracts both failed_tasks[4201] and failed_tasks_cause[4201]"
else
  common_test_fail "Group 42 Case A: expected #4201 fully retracted from $g42a_mt_state, got: $(cat "$g42a_mt_state" 2>/dev/null)"
fi

# ── Case B (the silence is closed): a batch of one terminal task plus one non-terminal task
# pre-seeded into failed_tasks with NO cause tag -- blocked[] now carries a row naming
# failed_tasks (the measured all-empty triple is closed), while stop.reason stays all_terminal
# because the entry is genuinely unretractable (no cause tag at all, so never re-checked). ──────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4210, "project_name": "g42b_terminal", "task_type": "general", "status": "completed", "description": "ordinary terminal batch member", "dependencies": [], "file_scope": []},
    {"project_number": 4211, "project_name": "g42b_untagged_failed", "task_type": "general", "status": "not_started", "description": "pre-seeded into failed_tasks with no cause tag", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
g42b_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g42b.json"
jq -n '{failed_tasks: [4211]}' > "$g42b_mt_state"

run_sut --session g42b -- 4210 4211

if [ "$(jqf '.stop.reason')" = "all_terminal" ]; then
  common_test_pass "Group 42 Case B: an untagged failed_tasks entry still reports all_terminal (genuinely unretractable)"
else
  common_test_fail "Group 42 Case B: expected stop.reason == all_terminal, got: $(jqf '.stop')"
fi
if [ "$(jqf '.blocked | map(select(.task == 4211)) | length')" = "1" ] && \
   [[ "$(jqf '.blocked | map(select(.task == 4211)) | .[0].reason')" == *"failed_tasks"* ]]; then
  common_test_pass "Group 42 Case B: the all-empty silence is closed -- blocked[] names #4211 via failed_tasks"
else
  common_test_fail "Group 42 Case B: expected a blocked[] row for #4211 naming failed_tasks (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | length')" = "0" ] && [ "$(jqf '.deferred | length')" = "0" ]; then
  common_test_pass "Group 42 Case B: dispatch[] and deferred[] both stay empty (only blocked[] now carries the row)"
else
  common_test_fail "Group 42 Case B: expected empty dispatch[]/deferred[] (stdout: $LAST_STDOUT)"
fi

# ── Case C (reaffirmation, not retraction): a dependency-tagged entry whose blocking cause is
# STILL present -- the row is re-emitted on the second cycle of the same session and the entry
# stays charged. ──────────────────────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4220, "project_name": "g42c_still_blocked", "task_type": "general", "status": "not_started", "description": "dependency-charged; the blocking cause is never removed", "dependencies": [4229], "file_scope": []},
    {"project_number": 4229, "project_name": "g42c_predecessor", "task_type": "general", "status": "abandoned", "description": "non-completed terminal predecessor, stays abandoned throughout", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
g42c_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g42c.json"
rm -f "$g42c_mt_state"

run_sut --session g42c -- 4220
run_sut --session g42c -- 4220

if [ "$(jqf '.blocked | map(select(.task == 4220)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 4220)) | .[0].reason')" = "a predecessor dependency reached a non-completed terminal status or is itself failed; this task can never proceed" ]; then
  common_test_pass "Group 42 Case C: the second cycle of the SAME session re-emits the reaffirmation row"
else
  common_test_fail "Group 42 Case C: expected the dependency blocked[] row re-emitted on cycle 2 (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r '.failed_tasks | index(4220) != null' "$g42c_mt_state" 2>/dev/null)" = "true" ] && \
   [ "$(jq -r '.failed_tasks_cause["4220"] // ""' "$g42c_mt_state" 2>/dev/null)" = "dependency" ]; then
  common_test_pass "Group 42 Case C: #4220 stays charged (not retracted) after the second cycle"
else
  common_test_fail "Group 42 Case C: expected #4220 still tagged dependency in $g42c_mt_state, got: $(cat "$g42c_mt_state" 2>/dev/null)"
fi

# ── Case D (provenance gating -- the unsafe-blanket-recheck negative): a non-terminal task
# pre-seeded into failed_tasks with NO cause tag AND with dependencies: [] (so a tag-blind
# re-check would wrongly see "no failed predecessor" and retract it). Assert it stays charged
# and undispatched, with a reaffirmation row. ────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4230, "project_name": "g42d_untagged_no_deps", "task_type": "general", "status": "not_started", "description": "pre-seeded into failed_tasks with no cause tag and no dependencies at all", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
g42d_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g42d.json"
jq -n '{failed_tasks: [4230]}' > "$g42d_mt_state"

run_sut --session g42d -- 4230

if [ "$(jqf '.dispatch | map(select(.task == 4230)) | length')" = "0" ]; then
  common_test_pass "Group 42 Case D: candidate #4230 stays undispatched (a tag-blind re-check would have wrongly retracted it)"
else
  common_test_fail "Group 42 Case D: candidate #4230 was wrongly dispatched (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.blocked | map(select(.task == 4230)) | length')" = "1" ]; then
  common_test_pass "Group 42 Case D: a reaffirmation blocked[] row is emitted for #4230"
else
  common_test_fail "Group 42 Case D: expected a blocked[] row for #4230 (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r '.failed_tasks | index(4230) != null' "$g42d_mt_state" 2>/dev/null)" = "true" ]; then
  common_test_pass "Group 42 Case D: #4230 stays charged in failed_tasks (an untagged entry is never retracted)"
else
  common_test_fail "Group 42 Case D: #4230 was wrongly retracted from $g42d_mt_state, got: $(cat "$g42d_mt_state" 2>/dev/null)"
fi

# ── Case E (fixed-point propagation): two dependency-charged tasks, the second depending on the
# first. Removing the first's blocking cause retracts BOTH in the SAME cycle, not one cycle
# apart. ──────────────────────────────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4241, "project_name": "g42e_first", "task_type": "general", "status": "not_started", "description": "dependency-charged; its own blocking cause is already removed before this cycle", "dependencies": [], "file_scope": []},
    {"project_number": 4242, "project_name": "g42e_second", "task_type": "general", "status": "not_started", "description": "dependency-charged on #4241, which is retracted in this same cycle", "dependencies": [4241], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
g42e_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g42e.json"
jq -n '{failed_tasks: [4241, 4242], failed_tasks_cause: {"4241": "dependency", "4242": "dependency"}}' > "$g42e_mt_state"

# A single cycle: #4241's predecessor is already fixed BEFORE this call, so the fixed-point loop
# inside this one cycle must retract #4241 and then see #4242 freed in the SAME pass -- this is
# the first and only call for this case, so --no-plan-cache is moot (nothing precedes it to
# replay); included defensively only.
run_sut --session g42e --no-plan-cache -- 4241 4242

if [ "$(jq -r '.failed_tasks | index(4241) == null' "$g42e_mt_state" 2>/dev/null)" = "true" ] && \
   [ "$(jq -r '.failed_tasks | index(4242) == null' "$g42e_mt_state" 2>/dev/null)" = "true" ]; then
  common_test_pass "Group 42 Case E: BOTH #4241 and #4242 are retracted in the SAME cycle"
else
  common_test_fail "Group 42 Case E: expected both #4241 and #4242 retracted from $g42e_mt_state, got: $(cat "$g42e_mt_state" 2>/dev/null)"
fi
if [ "$(jq -r '(.failed_tasks_cause | has("4241")) or (.failed_tasks_cause | has("4242"))' "$g42e_mt_state" 2>/dev/null)" = "false" ]; then
  common_test_pass "Group 42 Case E: both failed_tasks_cause entries are removed alongside the retraction"
else
  common_test_fail "Group 42 Case E: expected both failed_tasks_cause entries removed, got: $(cat "$g42e_mt_state" 2>/dev/null)"
fi

# ── Case F (the dispatch's second assertion, explicitly): a batch containing a live,
# non-terminal, non-charged task never reports stop.reason == all_terminal. Composition-only,
# so --dry-run (Group 1's own style) is sufficient; no stub or persistence check is needed. ─────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4250, "project_name": "g42f_terminal", "task_type": "general", "status": "completed", "description": "ordinary terminal batch member", "dependencies": [], "file_scope": []},
    {"project_number": 4251, "project_name": "g42f_live", "task_type": "general", "status": "not_started", "description": "live, non-terminal, never charged to failed_tasks", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g42f.json"

run_sut --session g42f --dry-run -- 4250 4251

if [ "$(jqf '.stop')" = "null" ]; then
  common_test_pass "Group 42 Case F: a live, non-charged task in the batch never reports all_terminal"
else
  common_test_fail "Group 42 Case F: unexpectedly reported stop: $(jqf '.stop')"
fi
if [ "$(jqf '.dispatch | map(select(.task == 4251)) | length')" = "1" ]; then
  common_test_pass "Group 42 Case F: candidate #4251 dispatches normally"
else
  common_test_fail "Group 42 Case F: candidate #4251 did not dispatch (stdout: $LAST_STDOUT)"
fi

# Group-scoped teardown: restore the REAL orchestrate-build-dispatch.sh and update-task-status.sh
# so a re-run of this suite in the same sandbox, or any group appended after this one, sees the
# real collaborators rather than this group's last-installed stub.
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 43: --failed-tasks wiring into orchestrate-batch-admit.sh -- section (d)'s admission call
# now threads this cycle's current failed_tasks list through to the admission script, so a task
# charged to failed_tasks stops claiming its declared file_scope against a sibling the moment
# nothing will ever dispatch it again this invocation. ALL THREE cases need a REAL (non-dry-run)
# cycle, not --dry-run: --dry-run never reads the pre-existing mt_state_file at all (it always
# starts from a fresh in-memory `{}` -- see this script's own "mt_state_file: derived path"
# section), so a pre-seeded failed_tasks list would be invisible to it regardless of this
# phase's fix. Stubs orchestrate-build-dispatch.sh and update-task-status.sh (Group 42's own
# minimal-LIVE-cycle convention) so a dispatching candidate exercises only this SUT's own
# composition, not the real collaborators.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 43: --failed-tasks wiring from orchestrate-cycle-plan.sh into orchestrate-batch-admit.sh"

cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/g43-fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

# ── Case A: a seeded failed_tasks member (4312) whose file_scope overlaps an eligible sibling
# (4311) -- the sibling dispatches rather than deferring, and no file_scope_collision
# defer_ledger entry naming 4311 (let alone citing 4312) is written. ───────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4311, "project_name": "g43a_sibling", "task_type": "general", "status": "not_started", "description": "eligible candidate overlapping a failed_tasks member's declared scope", "dependencies": [], "file_scope": ["scope/g43a"]},
    {"project_number": 4312, "project_name": "g43a_failed", "task_type": "general", "status": "implementing", "description": "charged to failed_tasks this invocation; status stays non-terminal by design", "dependencies": [], "file_scope": ["scope/g43a"]}
  ]
}
EOF
reset_lock_dirs
g43a_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g43a.json"
jq -n '{failed_tasks: [4312]}' > "$g43a_mt_state"

run_sut --session g43a --no-plan-cache -- 4311

if [ "$(jqf '.dispatch | map(select(.task == 4311)) | length')" = "1" ]; then
  common_test_pass "Group 43 Case A: the eligible sibling (#4311) dispatches rather than deferring against the failed_tasks member"
else
  common_test_fail "Group 43 Case A: expected candidate #4311 to dispatch (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.deferred | map(select(.task == 4311)) | length')" = "0" ]; then
  common_test_pass "Group 43 Case A: candidate #4311 is absent from deferred[]"
else
  common_test_fail "Group 43 Case A: candidate #4311 unexpectedly appears in deferred[] (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r '[.defer_ledger[]? | select(.task == 4311 and .defer_reason == "file_scope_collision")] | length' "$g43a_mt_state" 2>/dev/null)" = "0" ]; then
  common_test_pass "Group 43 Case A: no file_scope_collision defer_ledger entry for #4311 was written"
else
  common_test_fail "Group 43 Case A: unexpected file_scope_collision defer_ledger entry for #4311, got: $(cat "$g43a_mt_state" 2>/dev/null)"
fi

# ── Case B: an empty failed_tasks (no flag threaded at all, since the CSV is only appended when
# non-empty) -- the SAME overlapping pair still defers exactly as it would have before this
# phase, proving the wiring is additive and never fires on an empty list. ───────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4321, "project_name": "g43b_a", "task_type": "general", "status": "not_started", "description": "lower-numbered in-batch candidate", "dependencies": [], "file_scope": ["scope/g43b"]},
    {"project_number": 4322, "project_name": "g43b_b", "task_type": "general", "status": "not_started", "description": "higher-numbered in-batch candidate, overlaps 4321", "dependencies": [], "file_scope": ["scope/g43b"]}
  ]
}
EOF
reset_lock_dirs
g43b_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g43b.json"
rm -f "$g43b_mt_state"

run_sut --session g43b --no-plan-cache -- 4321 4322

if [ "$(jqf '.dispatch | map(select(.task == 4321)) | length')" = "1" ] && \
   [ "$(jqf '.deferred | map(select(.task == 4322)) | length')" = "1" ] && \
   [[ "$(jqf '.deferred | map(select(.task == 4322)) | .[0].reason')" == *"#4321"* ]]; then
  common_test_pass "Group 43 Case B: with an empty failed_tasks, the in-batch deferral still occurs exactly as before this phase"
else
  common_test_fail "Group 43 Case B: expected #4321 to dispatch and #4322 to defer citing #4321 (stdout: $LAST_STDOUT)"
fi

# ── Case C: a dependency-tagged failed_tasks entry (4331) whose blocking predecessor has no
# unresolved dependency at all is retracted DURING this very cycle (the fixed-point loop ahead of
# section (d)) -- so it must NOT be passed in --failed-tasks for this SAME cycle's admission
# call. A lower-numbered sibling (4332) overlapping 4331's declared scope still defers against
# it in the ordinary in_batch way (4331 dispatches normally, so it is a genuine collision, not a
# stranding) -- if the retracted entry were (incorrectly) still passed via --failed-tasks, 4331
# would be wrongly excluded from 4332's comparison set and 4332 would wrongly ADMIT instead. ────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4331, "project_name": "g43c_retracted", "task_type": "general", "status": "not_started", "description": "dependency-tagged failed_tasks member whose cause clears this same cycle", "dependencies": [], "file_scope": ["scope/g43c"]},
    {"project_number": 4332, "project_name": "g43c_sibling", "task_type": "general", "status": "not_started", "description": "higher-numbered in-batch candidate, overlaps 4331's declared scope", "dependencies": [], "file_scope": ["scope/g43c"]}
  ]
}
EOF
reset_lock_dirs
g43c_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g43c.json"
jq -n '{failed_tasks: [4331], failed_tasks_cause: {"4331": "dependency"}}' > "$g43c_mt_state"

run_sut --session g43c --no-plan-cache -- 4331 4332

if [ "$(jqf '.dispatch | map(select(.task == 4331)) | length')" = "1" ]; then
  common_test_pass "Group 43 Case C: the retracted entry (#4331) itself dispatches this cycle (the retraction fired)"
else
  common_test_fail "Group 43 Case C: expected #4331 to dispatch after in-cycle retraction (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.deferred | map(select(.task == 4332)) | length')" = "1" ] && \
   [[ "$(jqf '.deferred | map(select(.task == 4332)) | .[0].reason')" == *"#4331"* ]]; then
  common_test_pass "Group 43 Case C: the sibling (#4332) defers citing #4331 -- #4331 was NOT passed via --failed-tasks despite having been charged at the start of this cycle"
else
  common_test_fail "Group 43 Case C: expected #4332 to defer citing #4331 -- if this fails, #4331 was wrongly still excluded via a stale --failed-tasks value (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r '.failed_tasks | index(4331) == null' "$g43c_mt_state" 2>/dev/null)" = "true" ]; then
  common_test_pass "Group 43 Case C: #4331 is retracted from failed_tasks on disk by the end of this cycle"
else
  common_test_fail "Group 43 Case C: expected #4331 retracted from $g43c_mt_state, got: $(cat "$g43c_mt_state" 2>/dev/null)"
fi

# Group-scoped teardown: restore the REAL orchestrate-build-dispatch.sh and update-task-status.sh
# so any group appended after this one is unaffected by this group's stub.
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 44: the needs_human bucket arm withholds the failed_tasks charge for exactly one cycle
# while that same task's own aux_dispatch[] row is in flight (Case A), and charges exactly as
# before when no remedy is in flight (Case B, the mutation guard pinning the unguarded path is
# untouched). Neither case's candidate ever reaches the primary per-task dispatch-build loop (a
# needs_human verdict `continue`s out of the bucketing loop before that point), so
# orchestrate-build-dispatch.sh and update-task-status.sh are stubbed only for parity with Group
# 42/43's convention, not because either candidate here actually calls them. The REAL
# orchestrate-build-aux-dispatch.sh runs in this group (never stubbed), matching Group 10's own
# precedent (it is safe to exercise for real: no memory/lit/command-route-agent.sh call). Both
# cases need a REAL (non-dry-run) cycle: --dry-run never persists failed_tasks to the per-session
# state file at all, so Case A's "absent from failed_tasks ON DISK" assertion would be vacuous
# under --dry-run, and Case B needs the SAME real-cycle shape for a true apples-to-apples control.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 44: remedy-in-flight failed_tasks charge withhold (needs_human bucket arm)"

cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/g44-fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

# ── Case A (RED on today's code): a partial task with one handoff blocker, no continuation, and
# a parseable .blocker-research.json carrier in its own task dir -- the carrier-present branch of
# the aux decision block (orchestrate-cycle-plan.sh's per-task aux loop) emits a plan-revision aux
# row for it this SAME cycle, so the remedy-in-flight withhold must keep it out of failed_tasks. ──
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4401, "project_name": "g44a_red", "task_type": "general", "status": "partial", "description": "Case A: partial+blockers with a confirmed blocker-research carrier this same cycle", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4401_g44a_red"
mkdir -p "$WORKDIR/specs/4401_g44a_red/plans"
cat > "$WORKDIR/specs/4401_g44a_red/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
EOF
cat > "$WORKDIR/specs/4401_g44a_red/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 1, "phases_total": 2, "blockers": [{"target": "widget X", "verbatim_goal": "ship widget X", "why_it_failed": "upstream missing"}]}
EOF
cat > "$WORKDIR/specs/4401_g44a_red/.blocker-research.json" <<'EOF'
{"summary": "root cause found", "blocker_desc": "widget X is missing", "root_cause": "typo in the asset name", "solution_path": "fix the typo"}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g44a.json"
g44a_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g44a.json"

run_sut --session g44a --no-plan-cache -- 4401

if [ "$(jq -r '(.failed_tasks // []) | index(4401) != null' "$g44a_mt_state" 2>/dev/null)" = "false" ]; then
  common_test_pass "Group 44 Case A: #4401 is NOT persisted to failed_tasks on disk (remedy in flight)"
else
  common_test_fail "Group 44 Case A: expected #4401 absent from failed_tasks in $g44a_mt_state, got: $(cat "$g44a_mt_state" 2>/dev/null)"
fi
if [ "$(jqf '.blocked | map(select(.task == 4401)) | length')" = "1" ]; then
  common_test_pass "Group 44 Case A: exactly one blocked[] row names #4401"
else
  common_test_fail "Group 44 Case A: expected exactly one blocked[] row for #4401 (stdout: $LAST_STDOUT)"
fi
g44a_reason=$(jqf '.blocked | map(select(.task == 4401)) | .[0].reason // ""')
if [[ "$g44a_reason" == *"aux_dispatch"* ]] && [[ "$g44a_reason" == *"plan-revision"* ]]; then
  common_test_pass "Group 44 Case A: #4401's blocked[] reason names the in-flight aux_dispatch[] remedy (kind: plan-revision)"
else
  common_test_fail "Group 44 Case A: #4401's blocked[] reason does not name the in-flight remedy (got: '$g44a_reason')"
fi
if [ "$(jqf '.aux_dispatch | map(select(.task == 4401 and .kind == "plan-revision")) | length')" = "1" ]; then
  common_test_pass "Group 44 Case A: an aux_dispatch[] row (kind: plan-revision) was emitted for #4401 this same cycle"
else
  common_test_fail "Group 44 Case A: expected one aux_dispatch[] row for #4401 kind=plan-revision (stdout: $LAST_STDOUT)"
fi

# ── Case B (mutation guard, must pass both before and after Phase 2's fix): the identical
# partial+one-blocker shape, but with NO .blocker-research.json, NO .drift-inspection.json, and no
# aux_pending entry -- no aux row is prepared this cycle, so the charge fires exactly as before. ──
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4402, "project_name": "g44b_control", "task_type": "general", "status": "partial", "description": "Case B: partial+blockers with NO aux remedy in flight -- the mutation guard", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4402_g44b_control"
mkdir -p "$WORKDIR/specs/4402_g44b_control"
cat > "$WORKDIR/specs/4402_g44b_control/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 1, "phases_total": 2, "blockers": [{"target": "widget Y", "verbatim_goal": "ship widget Y", "why_it_failed": "upstream missing"}]}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g44b.json"
g44b_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g44b.json"

run_sut --session g44b --no-plan-cache -- 4402

if [ "$(jq -r '(.failed_tasks // []) | index(4402) != null' "$g44b_mt_state" 2>/dev/null)" = "true" ]; then
  common_test_pass "Group 44 Case B: #4402 IS charged to failed_tasks on disk (no remedy in flight -- unchanged behavior)"
else
  common_test_fail "Group 44 Case B: expected #4402 charged to failed_tasks in $g44b_mt_state, got: $(cat "$g44b_mt_state" 2>/dev/null)"
fi
g44b_reason=$(jqf '.blocked | map(select(.task == 4402)) | .[0].reason // ""')
if [[ "$g44b_reason" == *"1 unresolved blocker"* ]] && [[ "$g44b_reason" == *"needs human"* ]]; then
  common_test_pass "Group 44 Case B: #4402's blocked[] row carries the unchanged needs_human reason text"
else
  common_test_fail "Group 44 Case B: #4402's blocked[] reason text changed unexpectedly (got: '$g44b_reason')"
fi
if [ "$(jqf '.aux_dispatch | map(select(.task == 4402)) | length')" = "0" ]; then
  common_test_pass "Group 44 Case B: no aux_dispatch[] row was emitted for #4402 (control: no remedy in flight)"
else
  common_test_fail "Group 44 Case B: unexpectedly found an aux_dispatch[] row for #4402 (stdout: $LAST_STDOUT)"
fi

# ── Case C (the dependent-cascade integration proof): a predecessor in the Case A shape, plus a
# dependent naming it in dependencies[], across TWO cycles of the SAME session. Cycle 1 proves
# the dependent is never written off while the predecessor's own aux remedy is in flight; between
# cycles, what the aux dispatch itself would have done is simulated directly (writing
# .plan-revised.json with a fresh reason:"blocker" sentinel, leaving the handoff's blockers[]
# untouched -- that mismatch IS the defect this task closes) rather than actually dispatching the
# reviser; cycle 2 proves the predecessor's classification itself changes (Phase 1) while the
# dependent still carries no "can never proceed" verdict (Phase 2 continuing to hold). Empirically
# verified at implementation time (not assumed from the plan's own prose) that the dependent is
# SILENTLY ABSENT from dispatch[], deferred[], AND blocked[] in both cycles while its predecessor
# remains live and in-batch -- compute_dependency_verdict's own "in-batch -> ordinary wave
# ordering ... Stay silent" comment, not a deferred[] row -- so this case asserts absence from all
# three arrays, not presence in deferred[]. ──────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4411, "project_name": "g44c_predecessor", "task_type": "general", "status": "partial", "description": "Case C predecessor: partial+blockers with a confirmed blocker-research carrier this same cycle", "dependencies": [], "file_scope": []},
    {"project_number": 4412, "project_name": "g44c_dependent", "task_type": "general", "status": "not_started", "description": "Case C dependent: waits on #4411", "dependencies": [4411], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4411_g44c_predecessor"
mkdir -p "$WORKDIR/specs/4411_g44c_predecessor/plans"
cat > "$WORKDIR/specs/4411_g44c_predecessor/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
EOF
cat > "$WORKDIR/specs/4411_g44c_predecessor/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 1, "phases_total": 2, "blockers": [{"target": "widget X", "verbatim_goal": "ship widget X", "why_it_failed": "upstream missing"}]}
EOF
cat > "$WORKDIR/specs/4411_g44c_predecessor/.blocker-research.json" <<'EOF'
{"summary": "root cause found", "blocker_desc": "widget X is missing", "root_cause": "typo in the asset name", "solution_path": "fix the typo"}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g44c.json"
g44c_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g44c.json"

run_sut --session g44c --no-plan-cache -- 4411 4412

if [ "$(jq -r '(.failed_tasks // []) | index(4411) != null' "$g44c_mt_state" 2>/dev/null)" = "false" ]; then
  common_test_pass "Group 44 Case C: cycle 1 -- predecessor #4411 is NOT charged to failed_tasks (remedy in flight)"
else
  common_test_fail "Group 44 Case C: cycle 1 -- expected #4411 absent from failed_tasks in $g44c_mt_state, got: $(cat "$g44c_mt_state" 2>/dev/null)"
fi
if [ "$(jq -r '(.failed_tasks // []) | index(4412) != null' "$g44c_mt_state" 2>/dev/null)" = "false" ]; then
  common_test_pass "Group 44 Case C: cycle 1 -- dependent #4412 is NOT charged to failed_tasks"
else
  common_test_fail "Group 44 Case C: cycle 1 -- expected #4412 absent from failed_tasks in $g44c_mt_state, got: $(cat "$g44c_mt_state" 2>/dev/null)"
fi
if [ "$(jqf '.blocked | map(select(.task == 4412)) | length')" = "0" ] && \
   [ "$(jqf '.deferred | map(select(.task == 4412)) | length')" = "0" ] && \
   [ "$(jqf '.dispatch | map(select(.task == 4412)) | length')" = "0" ]; then
  common_test_pass "Group 44 Case C: cycle 1 -- dependent #4412 is absent from dispatch[], deferred[], AND blocked[] alike (silent in-batch wait, never written off)"
else
  common_test_fail "Group 44 Case C: cycle 1 -- expected #4412 absent from all three arrays (stdout: $LAST_STDOUT)"
fi

# Between cycles: simulate what the aux dispatch itself would have done, WITHOUT actually
# dispatching the reviser -- write the sentinel, leave the handoff's blockers[] untouched. That
# mismatch (a withdrawn blocker the handoff never reflects) is the whole point of the defect this
# task closes.
g44c_handoff_mtime=$(stat -c %Y "$WORKDIR/specs/4411_g44c_predecessor/.orchestrator-handoff.json" 2>/dev/null || stat -f %m "$WORKDIR/specs/4411_g44c_predecessor/.orchestrator-handoff.json")
g44c_revised_at=$((g44c_handoff_mtime + 100))
jq -n --argjson ra "$g44c_revised_at" \
  '{revised_at: $ra, dispatch_seq: 1, reason: "blocker", plan_path: "specs/4411_g44c_predecessor/plans/01_plan.md", summary: "withdrew the blocker"}' \
  > "$WORKDIR/specs/4411_g44c_predecessor/.plan-revised.json"
# The confirmed carrier is consumed (as a real aux-emission cycle would remove it); no aux_pending
# entry was ever seeded on this path (the carrier-present branch never sets one), so cycle 2 takes
# a fresh classification with no leftover aux-decision state.
rm -f "$WORKDIR/specs/4411_g44c_predecessor/.blocker-research.json"

run_sut --session g44c --no-plan-cache -- 4411 4412

if [ "$(jq -r '(.failed_tasks // []) | index(4411) != null' "$g44c_mt_state" 2>/dev/null)" = "false" ]; then
  common_test_pass "Group 44 Case C: cycle 2 -- predecessor #4411 is STILL not charged to failed_tasks"
else
  common_test_fail "Group 44 Case C: cycle 2 -- expected #4411 still absent from failed_tasks in $g44c_mt_state, got: $(cat "$g44c_mt_state" 2>/dev/null)"
fi
if [ "$(jq -r '(.failed_tasks // []) | index(4412) != null' "$g44c_mt_state" 2>/dev/null)" = "false" ]; then
  common_test_pass "Group 44 Case C: cycle 2 -- dependent #4412 is STILL not charged to failed_tasks"
else
  common_test_fail "Group 44 Case C: cycle 2 -- expected #4412 still absent from failed_tasks in $g44c_mt_state, got: $(cat "$g44c_mt_state" 2>/dev/null)"
fi
if [ "$(jqf '.blocked | map(select(.task == 4412 and (.reason | contains("can never proceed")))) | length')" = "0" ]; then  # task-ref-ok test fixture asserting exact literal orchestrator blocked[] reason wording
  common_test_pass "Group 44 Case C: cycle 2 -- dependent #4412 still carries no \"can never proceed\" row"
else
  common_test_fail "Group 44 Case C: cycle 2 -- dependent #4412 unexpectedly carries a can-never-proceed row (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 4411)) | length')" = "1" ] && \
   [ "$(jqf '.blocked | map(select(.task == 4411)) | length')" = "0" ]; then
  common_test_pass "Group 44 Case C: cycle 2 -- predecessor #4411 is no longer classified needs_human (Phase 1's supersession); it dispatches to implement"
else
  common_test_fail "Group 44 Case C: cycle 2 -- expected #4411 to dispatch (Phase 1's supersession should have fired), got dispatch=$(jqf '.dispatch') blocked=$(jqf '.blocked')"
fi

# Group-scoped teardown: restore the REAL orchestrate-build-dispatch.sh and update-task-status.sh
# so any group appended after this one is unaffected by this group's stub.
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 45: a `blocked`-but-not-charged predecessor is a LIVE predecessor -- its dependent is
# never declared "can never proceed" while the question is pending, and a seeded pending_ask_user
# entry is not treated as an independent exclusion signal. compute_dependency_verdict()
# (orchestrate-cycle-plan.sh) checks is_terminal_status() first -- which excludes "blocked" -- and
# only then checks failed_tasks membership, so a `blocked` predecessor absent from failed_tasks
# falls through to the live-predecessor, batch-membership classification, never to has_failed_pred.
# The predecessor (#4501) is deliberately NOT included in run_sut's own task-number arguments in
# any case below, so it is never itself triage-classified this cycle (sidestepping
# orchestrate-triage-classify.sh's unrelated `blocked`-discharge machinery entirely) -- only its
# LIVE, NON-TERMINAL STATUS as read by compute_dependency_verdict via specs/state.json is under
# test. This makes the dependent's predecessor classification land in
# pending_preds_out_of_batch (never pending_preds_in_batch, since the predecessor is never in
# task_args), which the eligibility loop reports as a blocked[] row naming "not in this batch" --
# a real, honest block, but never the bogus "can never proceed" charge-cascade row. REAL
# (non-dry-run) cycles throughout: --dry-run never persists failed_tasks to the per-session state
# file at all, so an "absent from failed_tasks ON DISK" assertion would be vacuous under
# --dry-run (same rationale as Group 44). The dependent never reaches eligible_tasks in any case
# here (the pending-predecessor branch and the has_failed_pred branch both `continue` before that
# point), so neither orchestrate-build-dispatch.sh nor update-task-status.sh needs stubbing for
# this group -- no live dispatch is ever attempted.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 45: blocked-but-not-charged predecessor is live; pending_ask_user is not an exclusion signal"

# ── Case A (the Acceptance case): predecessor #4501 at status "blocked", absent from
# failed_tasks, dependent #4502 naming it in dependencies[]. Assert the dependent does NOT appear
# in blocked[] with a "can never proceed" reason, that it IS classified by the out-of-batch
# live-predecessor path instead, and that neither task is charged to failed_tasks on disk. ───────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4501, "project_name": "g45_predecessor", "task_type": "general", "status": "blocked", "description": "Case A predecessor: blocked on a pending user question, absent from failed_tasks", "dependencies": [], "file_scope": []},
    {"project_number": 4502, "project_name": "g45_dependent", "task_type": "general", "status": "not_started", "description": "Case A dependent: waits on #4501 while its question is pending", "dependencies": [4501], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g45a.json"
g45a_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g45a.json"

run_sut --session g45a -- 4502

if [ "$(jq -r '(.failed_tasks // []) | index(4501) != null' "$g45a_mt_state" 2>/dev/null)" = "false" ]; then
  common_test_pass "Group 45 Case A: predecessor #4501 is NOT charged to failed_tasks on disk (blocked but not charged is live)"
else
  common_test_fail "Group 45 Case A: expected #4501 absent from failed_tasks in $g45a_mt_state, got: $(cat "$g45a_mt_state" 2>/dev/null)"
fi
if [ "$(jq -r '(.failed_tasks // []) | index(4502) != null' "$g45a_mt_state" 2>/dev/null)" = "false" ]; then
  common_test_pass "Group 45 Case A: dependent #4502 is NOT charged to failed_tasks on disk"
else
  common_test_fail "Group 45 Case A: expected #4502 absent from failed_tasks in $g45a_mt_state, got: $(cat "$g45a_mt_state" 2>/dev/null)"
fi
if [ "$(jqf '.blocked | map(select(.task == 4502 and (.reason | contains("can never proceed")))) | length')" = "0" ]; then  # task-ref-ok test fixture asserting exact literal orchestrator blocked[] reason wording
  common_test_pass "Group 45 Case A: dependent #4502 carries no \"can never proceed\" row"
else
  common_test_fail "Group 45 Case A: dependent #4502 unexpectedly carries a can-never-proceed row (stdout: $LAST_STDOUT)"
fi
if [ "$(jqf '.blocked | map(select(.task == 4502 and (.reason | contains("not in this batch")))) | length')" = "1" ]; then
  common_test_pass "Group 45 Case A: dependent #4502 is classified via the out-of-batch live-predecessor path instead"
else
  common_test_fail "Group 45 Case A: expected #4502's blocked[] row to name the out-of-batch live predecessor (stdout: $LAST_STDOUT)"
fi

# ── Case B (negative control, proving discrimination): the identical fixture, except predecessor
# #4501 IS seeded into failed_tasks directly in the per-session state file -- simulating the
# already-charged state the Acceptance clause forbids. Without this case, Case A cannot
# distinguish "correctly not blocked" from "the fixture never reached the predicate". ─────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4501, "project_name": "g45_predecessor", "task_type": "general", "status": "blocked", "description": "Case B predecessor: blocked, but (unlike Case A) already charged to failed_tasks", "dependencies": [], "file_scope": []},
    {"project_number": 4502, "project_name": "g45_dependent", "task_type": "general", "status": "not_started", "description": "Case B dependent: waits on the already-charged #4501", "dependencies": [4501], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g45b.json"
g45b_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g45b.json"
jq -n '{failed_tasks: [4501]}' > "$g45b_mt_state"

run_sut --session g45b -- 4502

if [ "$(jq -r '(.failed_tasks // []) | index(4502) != null' "$g45b_mt_state" 2>/dev/null)" = "true" ]; then
  common_test_pass "Group 45 Case B: dependent #4502 IS charged to failed_tasks on disk (predecessor already charged -- unchanged behavior)"
else
  common_test_fail "Group 45 Case B: expected #4502 charged to failed_tasks in $g45b_mt_state, got: $(cat "$g45b_mt_state" 2>/dev/null)"
fi
if [ "$(jqf '.blocked | map(select(.task == 4502 and (.reason | contains("can never proceed")))) | length')" = "1" ]; then  # task-ref-ok test fixture asserting exact literal orchestrator blocked[] reason wording
  common_test_pass "Group 45 Case B: dependent #4502's blocked[] row DOES carry the \"can never proceed\" reason (discrimination control)"
else
  common_test_fail "Group 45 Case B: expected #4502's blocked[] row to carry \"can never proceed\" (stdout: $LAST_STDOUT)"
fi

# ── Case C: the full observed shape -- predecessor #4501's "blocked" status co-occurring with a
# pending_ask_user entry seeded for it (the exact {"task":, "decision":} shape SKILL.md's Move 3
# writes), alongside absence from failed_tasks. Asserts Case A's conclusions still hold and that
# the engine does not treat the pending-question marker as an independent exclusion signal --
# orchestrate-cycle-plan.sh never reads .pending_ask_user at all, so seeding it must change
# nothing observable. ───────────────────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4501, "project_name": "g45_predecessor", "task_type": "general", "status": "blocked", "description": "Case C predecessor: blocked, absent from failed_tasks, with a pending_ask_user entry seeded alongside", "dependencies": [], "file_scope": []},
    {"project_number": 4502, "project_name": "g45_dependent", "task_type": "general", "status": "not_started", "description": "Case C dependent: waits on #4501 while its question is pending", "dependencies": [4501], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g45c.json"
g45c_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g45c.json"
jq -n --argjson tn 4501 --argjson q '{"status": "blocked", "user_decision": {"question": "which widget should ship?"}}' \
  '{pending_ask_user: [{"task": $tn, "decision": $q}]}' > "$g45c_mt_state"

run_sut --session g45c -- 4502

if [ "$(jq -r '(.failed_tasks // []) | index(4501) != null' "$g45c_mt_state" 2>/dev/null)" = "false" ]; then
  common_test_pass "Group 45 Case C: predecessor #4501 is STILL not charged to failed_tasks (pending_ask_user present)"
else
  common_test_fail "Group 45 Case C: expected #4501 absent from failed_tasks in $g45c_mt_state, got: $(cat "$g45c_mt_state" 2>/dev/null)"
fi
if [ "$(jq -r '(.failed_tasks // []) | index(4502) != null' "$g45c_mt_state" 2>/dev/null)" = "false" ]; then
  common_test_pass "Group 45 Case C: dependent #4502 is STILL not charged to failed_tasks"
else
  common_test_fail "Group 45 Case C: expected #4502 absent from failed_tasks in $g45c_mt_state, got: $(cat "$g45c_mt_state" 2>/dev/null)"
fi
if [ "$(jqf '.blocked | map(select(.task == 4502 and (.reason | contains("can never proceed")))) | length')" = "0" ]; then  # task-ref-ok test fixture asserting exact literal orchestrator blocked[] reason wording
  common_test_pass "Group 45 Case C: dependent #4502 still carries no \"can never proceed\" row (pending_ask_user is not an independent exclusion signal)"
else
  common_test_fail "Group 45 Case C: dependent #4502 unexpectedly carries a can-never-proceed row (stdout: $LAST_STDOUT)"
fi
if [ "$(jq -r '.pending_ask_user // [] | length' "$g45c_mt_state" 2>/dev/null)" = "1" ]; then
  common_test_pass "Group 45 Case C: the seeded pending_ask_user entry survives untouched (orchestrate-cycle-plan.sh never reads or clears it)"
else
  common_test_fail "Group 45 Case C: expected the seeded pending_ask_user entry to survive untouched, got: $(cat "$g45c_mt_state" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 46: discharge guard suppresses a stale blocker-research aux signal once every handoff blocker clears via clears_when (scripts/lib/transient-blocker-lib.sh)"

# Case A (suppressed): a candidate's own .orchestrator-handoff.json carries one blockers[] entry
# whose clears_when predicate (path_absent, pointing at a path that genuinely does not exist
# under this fixture root) evaluates satisfied, AND a pending aux_pending[t].kind ==
# "blocker-research" obligation is seeded for it -- the discharge guard must clear aux_pending[t]
# and emit ZERO aux_dispatch[] rows for it, never counting the suppression as an escalation.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1101, "project_name": "g46_discharged", "task_type": "general", "status": "implementing", "description": "Group 46 Case A: a fully-discharged blocker-bearing handoff with a pending blocker-research signal", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/1101_g46_discharged"
mkdir -p "$WORKDIR/specs/1101_g46_discharged/plans"
cat > "$WORKDIR/specs/1101_g46_discharged/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
EOF
cat > "$WORKDIR/specs/1101_g46_discharged/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "summary": "stopped on a shared-script concurrency stop", "artifacts": [],
 "phases_completed": 1, "phases_total": 3,
 "blockers": [{"phase": 1, "target": "x",
   "clears_when": [{"kind": "path_absent", "path": "does/not/exist/anywhere/g46"}]}]}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g46a.json"
jq -n --arg t "1101" '{aux_pending: {($t): {kind: "blocker-research", blocker_desc: "shared script held by a sibling"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g46a.json"
run_sut --session g46a -- 1101
if [ "$(jqf '.aux_dispatch | map(select(.task == 1101)) | length')" = "0" ]; then
  common_test_pass "Group 46 Case A: a fully-discharged blocker-bearing candidate emits zero aux_dispatch[] rows"
else
  common_test_fail "Group 46 Case A: expected zero aux_dispatch[] rows for the discharged candidate, got: $LAST_STDOUT"
fi
if [ "$(jq -r --arg t "1101" '.aux_pending[$t] // "CLEARED"' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g46a.json")" = "CLEARED" ]; then
  common_test_pass "Group 46 Case A: aux_pending[t] is cleared once every handoff blocker is discharged"
else
  common_test_fail "Group 46 Case A: expected aux_pending[t] cleared, got: $(cat "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g46a.json")"
fi
if [ "$(jq -r --arg t "1101" '.blocker_escalation_count[$t] // 0' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g46a.json")" = "0" ]; then
  common_test_pass "Group 46 Case A: blocker_escalation_count is NOT incremented on the suppressed path (nothing was escalated)"
else
  common_test_fail "Group 46 Case A: expected blocker_escalation_count to stay 0 on the suppressed path, got: $(cat "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g46a.json")"
fi

# Case B (companion, non-suppressed control): same shape as Case A, but the handoff's one
# blockers[] entry carries NO clears_when at all -- the guard must NOT fire, and the aux row
# still emits exactly as it does today (unchanged behavior for the undischarged case).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 1102, "project_name": "g46_undischarged", "task_type": "general", "status": "implementing", "description": "Group 46 Case B: a still-blocking handoff (no clears_when) with a pending blocker-research signal", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/1102_g46_undischarged"
mkdir -p "$WORKDIR/specs/1102_g46_undischarged/plans"
cat > "$WORKDIR/specs/1102_g46_undischarged/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
EOF
cat > "$WORKDIR/specs/1102_g46_undischarged/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "summary": "stopped on a genuine blocker", "artifacts": [],
 "phases_completed": 1, "phases_total": 3,
 "blockers": [{"phase": 1, "target": "x"}]}
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g46b.json"
jq -n --arg t "1102" '{aux_pending: {($t): {kind: "blocker-research", blocker_desc: "a genuinely unresolved blocker"}}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g46b.json"
run_sut --session g46b -- 1102
if [ "$(jqf '.aux_dispatch | map(select(.task == 1102 and .kind == "blocker-research")) | length')" = "1" ]; then
  common_test_pass "Group 46 Case B (companion control): a handoff with no clears_when still emits its aux_dispatch[] row, unchanged"
else
  common_test_fail "Group 46 Case B: expected exactly one aux_dispatch[] row for the undischarged candidate, got: $LAST_STDOUT"
fi
if [ "$(jq -r --arg t "1102" '.aux_pending[$t].kind // "CLEARED"' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g46b.json")" = "blocker-research" ]; then
  common_test_pass "Group 46 Case B: aux_pending[t] survives (confirm-then-clear), exactly as the pre-existing Case A behavior"
else
  common_test_fail "Group 46 Case B: expected aux_pending[t] to survive emission, got: $(cat "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g46b.json")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 47: route-verdict policy end-to-end fixtures (a)-(d) and the no-verdict invariance (apply_route_verdict_policy, LIVE mode throughout so route_verdict_history/route_verdict_usage persistence is directly inspectable)"

# NOTE ON BUDGET ARITHMETIC: effort_budget's own documented default is 3 ACCEPTED back-to-research
# overrides (context/reference/state-management-schema.md's Route Verdict Budget Fields
# subsection); the 4th proposal is what the effort_budget_exhausted gate refuses. Fixture (a)
# below exercises exactly that boundary (3 accepted, a 4th refused) rather than a literal
# "third is refused" count, to stay consistent with the field's own documented default.

# ─── Fixture (a): research repeatedly, then the effort-budget refusal and the linear plan move ──
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4701, "project_name": "g47a_budget", "task_type": "general", "status": "researched", "description": "Group 47 fixture (a): research repeatedly then effort-budget refusal", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "needs_more_research", "rationale": "round 1", "evidence": ["e1"]},
     "route_verdict_history": [{"verdict": "needs_more_research", "phase": "research", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4701_g47a_budget"
mkdir -p "$WORKDIR/specs/4701_g47a_budget/reports"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47a.json"

# --focus varies the composed dispatch body's "User focus:" block across rounds so the identical-
# dispatch convergence guard (Fix 2) never mistakes a genuinely new research round -- real content,
# a fresh route_verdict -- for a repeat of the previous cycle's dispatch.
run_sut --session g47a --no-plan-cache --focus "g47a round 1" -- 4701
if [ "$(jqf '.dispatch | map(select(.task == 4701 and .phase == "research")) | length')" = "1" ]; then
  common_test_pass "Group 47 Fixture (a) round 1: needs_more_research overrides a 'researched' candidate #4701 to a research dispatch"
else
  common_test_fail "Group 47 Fixture (a) round 1: expected a research dispatch for candidate #4701, got: $LAST_STDOUT"
fi
g47a_rr1=$(jq -r '.active_projects[] | select(.project_number==4701) | .route_verdict_usage.research_rounds // -1' "$STATE_FILE")
if [ "$g47a_rr1" = "1" ]; then
  common_test_pass "Group 47 Fixture (a) round 1: route_verdict_usage.research_rounds bumped to 1"
else
  common_test_fail "Group 47 Fixture (a) round 1: expected research_rounds=1, got '$g47a_rr1'"
fi

for g47a_round in 2 3; do
  g47a_seq=$g47a_round
  # Simulate the completed research round settling status back to 'researched' (the live
  # dispatch loop's own preflight write already flipped it to 'researching'; a real research
  # agent's postflight would settle it back to 'researched' with a fresh verdict attached) and
  # append the next round's verdict at a strictly higher dispatch_seq.
  jq --argjson seq "$g47a_seq" '(.active_projects[] | select(.project_number==4701)) |= (
      .status = "researched"
      | .route_verdict = {verdict: "needs_more_research", rationale: ("round " + ($seq|tostring)), evidence: ["e"]}
      | .route_verdict_history += [{verdict: "needs_more_research", phase: "research", dispatch_seq: $seq, timestamp: "2026-01-01T00:0" + ($seq|tostring) + ":00Z", disposition: "accepted"}]
    )' "$STATE_FILE" > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"
  reset_lock_dirs
  run_sut --session g47a --no-plan-cache --focus "g47a round $g47a_round" -- 4701
  if [ "$(jqf '.dispatch | map(select(.task == 4701 and .phase == "research")) | length')" = "1" ]; then
    common_test_pass "Group 47 Fixture (a) round $g47a_round: accepted, dispatches candidate #4701 to research again"
  else
    common_test_fail "Group 47 Fixture (a) round $g47a_round: expected a research dispatch, got: $LAST_STDOUT"
  fi
  g47a_rr=$(jq -r '.active_projects[] | select(.project_number==4701) | .route_verdict_usage.research_rounds // -1' "$STATE_FILE")
  if [ "$g47a_rr" = "$g47a_round" ]; then
    common_test_pass "Group 47 Fixture (a) round $g47a_round: research_rounds bumped to $g47a_round"
  else
    common_test_fail "Group 47 Fixture (a) round $g47a_round: expected research_rounds=$g47a_round, got '$g47a_rr'"
  fi
done

# Round 4: effort_budget (default 3) is now exhausted (research_rounds == 3) -- refused, and the
# candidate takes its linear move (status 'researched' -> classifier's own default group 'plan').
jq '(.active_projects[] | select(.project_number==4701)) |= (
    .status = "researched"
    | .route_verdict = {verdict: "needs_more_research", rationale: "round 4", evidence: ["e"]}
    | .route_verdict_history += [{verdict: "needs_more_research", phase: "research", dispatch_seq: 4, timestamp: "2026-01-01T00:04:00Z", disposition: "accepted"}]
  )' "$STATE_FILE" > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"
reset_lock_dirs
run_sut --session g47a --no-plan-cache --focus "g47a round 4" -- 4701
if [[ "$LAST_STDERR" == *"ROUTE-VERDICT REFUSED"* ]] && [[ "$LAST_STDERR" == *"route_verdict_policy:effort_budget_exhausted"* ]]; then
  common_test_pass "Group 47 Fixture (a) round 4: refused by name (route_verdict_policy:effort_budget_exhausted)"
else
  common_test_fail "Group 47 Fixture (a) round 4: expected the named effort_budget_exhausted refusal on stderr, got: $LAST_STDERR"
fi
if [ "$(jqf '.dispatch | map(select(.task == 4701 and .phase == "plan")) | length')" = "1" ]; then
  common_test_pass "Group 47 Fixture (a) round 4: candidate #4701 takes its linear plan move (status 'researched' -> group 'plan', unchanged)"
else
  common_test_fail "Group 47 Fixture (a) round 4: expected the linear plan dispatch, got: $LAST_STDOUT"
fi
g47a_disp=$(jq -r '.active_projects[] | select(.project_number==4701) | .route_verdict_history[-1].disposition' "$STATE_FILE")
if [ "$g47a_disp" = "refused:route_verdict_policy:effort_budget_exhausted" ]; then
  common_test_pass "Group 47 Fixture (a) round 4: history entry's disposition pins the refusing gate's name"
else
  common_test_fail "Group 47 Fixture (a) round 4: expected refused:route_verdict_policy:effort_budget_exhausted, got '$g47a_disp'"
fi

# ─── Fixture (b): research -> implement_direct -> no plan artifact; and the no-report refusal ──
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4702, "project_name": "g47b_implement_direct", "task_type": "general", "status": "researched", "description": "Group 47 fixture (b): implement_direct with a report present", "dependencies": [], "file_scope": [],
     "artifacts": [{"type": "report", "path": "specs/4702_g47b_implement_direct/reports/01_report.md", "summary": "fixture report"}],
     "route_verdict": {"verdict": "implement_direct", "rationale": "plan not needed", "evidence": ["e"]},
     "route_verdict_history": [{"verdict": "implement_direct", "phase": "research", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4702_g47b_implement_direct"
mkdir -p "$WORKDIR/specs/4702_g47b_implement_direct/reports"
printf '# Fixture report\n\n## Recommendations\n\n- Do the thing.\n' > "$WORKDIR/specs/4702_g47b_implement_direct/reports/01_report.md"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47b.json"

run_sut --session g47b --no-plan-cache -- 4702
if [ "$(jqf '.dispatch | map(select(.task == 4702 and .phase == "implement")) | length')" = "1" ]; then
  common_test_pass "Group 47 Fixture (b): implement_direct overrides a 'researched' candidate #4702 to implement"
else
  common_test_fail "Group 47 Fixture (b): expected an implement dispatch for candidate #4702, got: $LAST_STDOUT"
fi
g47b_dispatch_file="$(jqf '.dispatch | map(select(.task == 4702)) | .[0].dispatch_file // empty')"
if [ -f "$g47b_dispatch_file" ] && grep -q "## Spec (No Plan)" "$g47b_dispatch_file" && ! grep -q "^- plan_path:" "$g47b_dispatch_file"; then
  common_test_pass "Group 47 Fixture (b): the composed dispatch carries '## Spec (No Plan)' naming the report and no plan_path line"
else
  common_test_fail "Group 47 Fixture (b): expected '## Spec (No Plan)' with no plan_path in $g47b_dispatch_file"
fi

# Companion case: the SAME verdict, but the candidate's own task directory holds NO reports/*.md
# -- refused by the admission gate, never composed as a no-plan implement dispatch.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4703, "project_name": "g47b_no_report", "task_type": "general", "status": "researched", "description": "Group 47 fixture (b) companion: implement_direct with NO report present", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "implement_direct", "rationale": "plan not needed", "evidence": ["e"]},
     "route_verdict_history": [{"verdict": "implement_direct", "phase": "research", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4703_g47b_no_report"
mkdir -p "$WORKDIR/specs/4703_g47b_no_report"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47b2.json"

run_sut --session g47b2 --no-plan-cache -- 4703
if [[ "$LAST_STDERR" == *"route_verdict_policy:implement_direct_no_report"* ]]; then
  common_test_pass "Group 47 Fixture (b) companion: refused by name (route_verdict_policy:implement_direct_no_report) with no reports/*.md"
else
  common_test_fail "Group 47 Fixture (b) companion: expected the named no-report refusal on stderr, got: $LAST_STDERR"
fi
if [ "$(jqf '.dispatch | map(select(.task == 4703 and .phase == "implement")) | length')" = "0" ]; then
  common_test_pass "Group 47 Fixture (b) companion: no implement dispatch is composed for the refused candidate"
else
  common_test_fail "Group 47 Fixture (b) companion: unexpectedly composed an implement dispatch, got: $LAST_STDOUT"
fi

# ─── Fixture (c), policy half: light_plan / phased_plan thread their tier onto the composed ────
# plan dispatch (the composition-half assertions on --plan-tier's own byte-identity and value
# rendering live in test-orchestrate-build-dispatch.sh's own Group 29).
for g47c_case in light:4704:g47c_light phased:4705:g47c_phased; do
  g47c_tier="${g47c_case%%:*}"; g47c_rest="${g47c_case#*:}"; g47c_task="${g47c_rest%%:*}"; g47c_proj="${g47c_rest#*:}"
  g47c_verdict="light_plan"
  [ "$g47c_tier" = "phased" ] && g47c_verdict="phased_plan"
  jq -n --argjson t "$g47c_task" --arg proj "$g47c_proj" --arg v "$g47c_verdict" \
    '{active_projects: [{project_number: $t, project_name: $proj, task_type: "general", status: "researched", description: ("Group 47 fixture (c): " + $v + " threads its tier"), dependencies: [], file_scope: [], route_verdict: {verdict: $v, rationale: "tier test", evidence: ["e"]}, route_verdict_history: [{verdict: $v, phase: "research", dispatch_seq: 1, timestamp: "2026-01-01T00:00:00Z", disposition: "accepted"}]}]}' \
    > "$STATE_FILE"
  reset_lock_dirs
  rm -rf "${WORKDIR}/specs/${g47c_task}_${g47c_proj}"
  mkdir -p "${WORKDIR}/specs/${g47c_task}_${g47c_proj}/reports"
  rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-${g47c_proj}.json"
  run_sut --session "$g47c_proj" --no-plan-cache -- "$g47c_task"
  if [ "$(echo "$LAST_STDOUT" | jq -r --argjson t "$g47c_task" '.dispatch | map(select(.task == $t and .phase == "plan")) | length')" = "1" ]; then
    common_test_pass "Group 47 Fixture (c) $g47c_verdict: group stays 'plan' (unchanged) and dispatches"
  else
    common_test_fail "Group 47 Fixture (c) $g47c_verdict: expected a plan dispatch, got: $LAST_STDOUT"
  fi
  g47c_dispatch_file=$(echo "$LAST_STDOUT" | jq -r --argjson t "$g47c_task" '.dispatch | map(select(.task == $t)) | .[0].dispatch_file // empty')
  if [ -n "$g47c_dispatch_file" ] && [ -f "$g47c_dispatch_file" ] && grep -q "^- plan_tier: ${g47c_tier}$" "$g47c_dispatch_file"; then
    common_test_pass "Group 47 Fixture (c) $g47c_verdict: composed plan dispatch carries '- plan_tier: ${g47c_tier}'"
  else
    common_test_fail "Group 47 Fixture (c) $g47c_verdict: expected '- plan_tier: ${g47c_tier}' in $g47c_dispatch_file"
  fi
done

# ─── Fixture (d): an accepted probe proposal writes aux_pending, skips this cycle, and records
# an accepted disposition (probe is a plan-round-only verdict, so its history entry's `phase` is
# "plan", not "research") ────────────────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4706, "project_name": "g47d_probe", "task_type": "general", "status": "researched", "description": "Group 47 fixture (d): an accepted probe verdict writes aux_pending and skips this cycle", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "probe", "rationale": "r", "evidence": ["e"], "question": "Does the vendor API support streaming?"},
     "route_verdict_history": [{"verdict": "probe", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4706_g47d_probe"
mkdir -p "$WORKDIR/specs/4706_g47d_probe"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47d.json"

run_sut --session g47d --no-plan-cache -- 4706
if [ "$(jqf '.dispatch | map(select(.task == 4706)) | length')" = "0" ]; then
  common_test_pass "Group 47 Fixture (d): an accepted probe verdict produces NO plan/research/implement dispatch for candidate #4706 this cycle (to_group=skip)"
else
  common_test_fail "Group 47 Fixture (d): expected no dispatch row for candidate #4706 this cycle, got: $LAST_STDOUT"
fi
g47d_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47d.json"
if [ "$(jq -r --arg t "4706" '.aux_pending[$t].kind // "ABSENT"' "$g47d_mt")" = "probe" ] && \
   [ "$(jq -r --arg t "4706" '.aux_pending[$t].question // ""' "$g47d_mt")" = "Does the vendor API support streaming?" ]; then
  common_test_pass "Group 47 Fixture (d): aux_pending for candidate #4706 is written with kind=probe and the verdict's own question"
else
  common_test_fail "Group 47 Fixture (d): aux_pending for candidate #4706 missing or malformed (mt state: $(cat "$g47d_mt"))"
fi
if [ "$(jq -r --arg t "4706" '.probe_count[$t] // 0' "$g47d_mt")" = "1" ]; then
  common_test_pass "Group 47 Fixture (d): probe_count for candidate #4706 is bumped to 1 at acceptance time"
else
  common_test_fail "Group 47 Fixture (d): expected probe_count=1 for candidate #4706, got: $(cat "$g47d_mt")"
fi
g47d_entry=$(jq -c '.active_projects[] | select(.project_number==4706)' "$STATE_FILE")
g47d_disp=$(echo "$g47d_entry" | jq -r '.route_verdict_history[-1].disposition')
g47d_seq=$(echo "$g47d_entry" | jq -r '.route_verdict_usage.consumed_seq // "null"')
if [ "$g47d_disp" = "accepted" ]; then
  common_test_pass "Group 47 Fixture (d): route_verdict_history records the probe verdict as accepted, not refused"
else
  common_test_fail "Group 47 Fixture (d): expected disposition 'accepted', got '$g47d_disp'"
fi
if [ "$g47d_seq" != "null" ]; then
  common_test_pass "Group 47 Fixture (d): consumed_seq is set so a second cycle does not re-propose the same verdict"
else
  common_test_fail "Group 47 Fixture (d): expected consumed_seq to be set, got 'null'"
fi

# ─── Fixture (d2): one-cycle emission latency -- aux_pending for candidate #4706, written by
# Fixture (d)'s first cycle, is NOT visible to that SAME cycle's own aux-decision loop (which
# runs earlier in the script than apply_route_verdict_policy), but IS visible to the NEXT cycle,
# which actually emits the probe's aux_dispatch[] row (confirm-then-clear: aux_pending stays
# set) ───────────────────────────────────────────────────────────────────────────────────────────
reset_lock_dirs
run_sut --session g47d --no-plan-cache -- 4706
if [ "$(jqf '.aux_dispatch | map(select(.task == 4706 and .kind == "probe")) | length')" = "1" ] && \
   [ "$(jqf '.aux_dispatch | map(select(.task == 4706)) | .[0].agent')" = "fork" ]; then
  common_test_pass "Group 47 Fixture (d2): the NEXT cycle emits the probe aux_dispatch[] row (one-cycle latency), agent=fork"
else
  common_test_fail "Group 47 Fixture (d2): expected a probe aux_dispatch row on the second cycle, got: $LAST_STDOUT"
fi
if [ "$(jq -r --arg t "4706" '.aux_pending[$t].kind // "ABSENT"' "$g47d_mt")" = "probe" ]; then
  common_test_pass "Group 47 Fixture (d2): aux_pending for candidate #4706 stays set after emission (confirm-then-clear, no carrier yet)"
else
  common_test_fail "Group 47 Fixture (d2): aux_pending for candidate #4706 was unexpectedly cleared with no confirming carrier"
fi
# No re-proposal of the already-consumed route verdict itself (distinct from the aux emission
# above, which is driven by aux_pending, not by route_verdict_history re-evaluation).
g47d_refused_count=$(grep -c "ROUTE-VERDICT REFUSED: task #4706" <<< "$LAST_STDERR" || true)  # task-ref-ok test fixture asserting exact literal orchestrator stderr wording
if [ "${g47d_refused_count:-0}" = "0" ]; then
  common_test_pass "Group 47 Fixture (d2): the already-consumed probe verdict is not re-proposed or re-refused"
else
  common_test_fail "Group 47 Fixture (d2): expected no re-proposal, got $g47d_refused_count ROUTE-VERDICT REFUSED line(s)"
fi

# ─── Fixture (d3): carrier consumption -- a confirmed .probe-result.json clears aux_pending,
# produces NO new aux_dispatch[] row, and its answer threads into the ordinary plan dispatch
# candidate #4706 now gets (route_verdict_history is fully consumed, so the linear classifier's
# own "researched" -> "plan" group applies unmodified) ─────────────────────────────────────────
jq -n '{verdict: "answered", answer: "Yes, via a long-lived SSE connection (see API docs section 4.2).", evidence: ["API docs section 4.2"]}' \
  > "$WORKDIR/specs/4706_g47d_probe/.probe-result.json"
reset_lock_dirs
run_sut --session g47d --no-plan-cache -- 4706
if [ "$(jqf '.aux_dispatch | map(select(.task == 4706)) | length')" = "0" ]; then
  common_test_pass "Group 47 Fixture (d3): a confirmed probe carrier produces no new aux_dispatch[] row"
else
  common_test_fail "Group 47 Fixture (d3): expected no aux_dispatch row once the carrier is confirmed, got: $LAST_STDOUT"
fi
if [ "$(jq -r --arg t "4706" '.aux_pending[$t] // "CLEARED"' "$g47d_mt")" = "CLEARED" ]; then
  common_test_pass "Group 47 Fixture (d3): aux_pending for candidate #4706 is cleared once the carrier is confirmed"
else
  common_test_fail "Group 47 Fixture (d3): aux_pending for candidate #4706 was not cleared: $(cat "$g47d_mt")"
fi
if [ ! -f "$WORKDIR/specs/4706_g47d_probe/.probe-result.json" ]; then
  common_test_pass "Group 47 Fixture (d3): .probe-result.json is consumed (removed)"
else
  common_test_fail "Group 47 Fixture (d3): .probe-result.json was not removed after consumption"
fi
g47d3_dispatch_file=$(jqf '.dispatch | map(select(.task == 4706 and .phase == "plan")) | .[0].dispatch_file // ""')
if [ -n "$g47d3_dispatch_file" ] && [ -f "$g47d3_dispatch_file" ]; then
  common_test_pass "Group 47 Fixture (d3): candidate #4706 now gets its ordinary plan dispatch (route_verdict fully consumed)"
else
  common_test_fail "Group 47 Fixture (d3): expected a plan dispatch for candidate #4706, got: $LAST_STDOUT"
fi
if grep -q "## Probe Answer" "$g47d3_dispatch_file" 2>/dev/null && \
   grep -qF "Yes, via a long-lived SSE connection" "$g47d3_dispatch_file" 2>/dev/null; then
  common_test_pass "Group 47 Fixture (d3): the composed plan dispatch carries '## Probe Answer' with the carrier's answer text"
else
  common_test_fail "Group 47 Fixture (d3): composed plan dispatch is missing the Probe Answer section or its text (file: $g47d3_dispatch_file)"
fi

# ─── Fixture (d4): MAX_PROBES=1 cap -- a SECOND probe proposal for a candidate already at the
# cap is refused by name, no aux_pending written ────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4707, "project_name": "g47d4_probe_cap", "task_type": "general", "status": "researched", "description": "Group 47 fixture (d4): MAX_PROBES cap refusal", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "probe", "rationale": "r", "evidence": ["e"], "question": "A second question"},
     "route_verdict_history": [{"verdict": "probe", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4707_g47d4_probe_cap"
mkdir -p "$WORKDIR/specs/4707_g47d4_probe_cap"
g47d4_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47d4.json"
jq -n --arg t "4707" '{probe_count: {($t): 1}}' > "$g47d4_mt"

run_sut --session g47d4 --no-plan-cache -- 4707
g47d4_entry=$(jq -c '.active_projects[] | select(.project_number==4707)' "$STATE_FILE")
g47d4_disp=$(echo "$g47d4_entry" | jq -r '.route_verdict_history[-1].disposition')
if [ "$g47d4_disp" = "refused:route_verdict_policy:probe_budget_exhausted" ]; then
  common_test_pass "Group 47 Fixture (d4): MAX_PROBES cap refuses a second probe verdict by name"
else
  common_test_fail "Group 47 Fixture (d4): expected refused:route_verdict_policy:probe_budget_exhausted, got '$g47d4_disp'"
fi
if [ "$(jq -r --arg t "4707" '.aux_pending[$t] // "ABSENT"' "$g47d4_mt")" = "ABSENT" ]; then
  common_test_pass "Group 47 Fixture (d4): no aux_pending entry is written for the capped-out proposal"
else
  common_test_fail "Group 47 Fixture (d4): aux_pending unexpectedly written for the capped-out proposal: $(cat "$g47d4_mt")"
fi
if [ "$(jqf '.dispatch | map(select(.task == 4707 and .phase == "plan")) | length')" = "1" ]; then
  common_test_pass "Group 47 Fixture (d4): candidate #4707 still takes its default linear plan dispatch despite the refusal"
else
  common_test_fail "Group 47 Fixture (d4): expected the unchanged linear plan dispatch, got: $LAST_STDOUT"
fi

# ─── No-verdict invariance: a candidate entry carrying none of the five route-verdict fields
# produces a decision pass and composed dispatch identical to the pre-policy behavior ───────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4707, "project_name": "g47e_noverdict", "task_type": "general", "status": "researched", "description": "Group 47 no-verdict invariance: no route_verdict, history, budgets, or usage fields", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4707_g47e_noverdict"
mkdir -p "$WORKDIR/specs/4707_g47e_noverdict"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47e.json"

run_sut --session g47e --no-plan-cache -- 4707
if [ "$(jqf '.dispatch | map(select(.task == 4707 and .phase == "plan")) | length')" = "1" ]; then
  common_test_pass "Group 47 no-verdict invariance: a 'researched' candidate with no route-verdict fields dispatches to plan exactly as before this policy existed"
else
  common_test_fail "Group 47 no-verdict invariance: expected the ordinary plan dispatch, got: $LAST_STDOUT"
fi
if [[ "$LAST_STDERR" != *"ROUTE-VERDICT"* ]]; then
  common_test_pass "Group 47 no-verdict invariance: no ROUTE-VERDICT line of any kind is emitted"
else
  common_test_fail "Group 47 no-verdict invariance: unexpectedly emitted a ROUTE-VERDICT line, got: $LAST_STDERR"
fi
g47e_entry_after=$(jq -c '.active_projects[] | select(.project_number==4707) | {route_verdict, route_verdict_history, route_verdict_usage}' "$STATE_FILE")
if [ "$(echo "$g47e_entry_after" | jq -r '.route_verdict // "absent"')" = "absent" ] && \
   [ "$(echo "$g47e_entry_after" | jq -r '.route_verdict_usage // "absent"')" = "absent" ]; then
  common_test_pass "Group 47 no-verdict invariance: no route-verdict field is introduced by this cycle"
else
  common_test_fail "Group 47 no-verdict invariance: a route-verdict field was unexpectedly introduced: $g47e_entry_after"
fi

# ─── Fixture (e): an accepted divide verdict creates children with the right parent_task/
# split_depth, writes the parent LIVE at status "blocked" (never "expanded") with
# previous_status preserved and kind:semantic child dependency edges, and produces no dispatch
# row for the parent this cycle ─────────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "next_project_number": 4800,
  "active_projects": [
    {"project_number": 4710, "project_name": "g47f_divide", "task_type": "general", "status": "researched", "topic": "orchestration", "description": "Group 47 fixture (e): an accepted divide verdict creates children", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "divide", "rationale": "r", "evidence": ["e"], "children": [{"title": "Split off the parser", "description": "Extract the parser into its own module"}, {"title": "Second child", "description": "Another independent part"}]},
     "route_verdict_history": [{"verdict": "divide", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4710_g47f_divide" "$WORKDIR/specs/4711_split_off_the_parser" "$WORKDIR/specs/4712_second_child"
mkdir -p "$WORKDIR/specs/4710_g47f_divide"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47f.json"

run_sut --session g47f --no-plan-cache -- 4710
if [ "$(jqf '.dispatch | map(select(.task == 4710)) | length')" = "0" ]; then
  common_test_pass "Group 47 Fixture (e): an accepted divide verdict produces no dispatch row for the parent this cycle (to_group=skip)"
else
  common_test_fail "Group 47 Fixture (e): expected no dispatch row for candidate #4710 this cycle, got: $LAST_STDOUT"
fi
g47f_parent=$(jq -c '.active_projects[] | select(.project_number==4710)' "$STATE_FILE")
if [ "$(echo "$g47f_parent" | jq -r '.status')" = "blocked" ] && \
   [ "$(echo "$g47f_parent" | jq -r '.previous_status')" = "researched" ]; then
  common_test_pass "Group 47 Fixture (e): the parent is written LIVE at status 'blocked' with previous_status preserved"
else
  common_test_fail "Group 47 Fixture (e): parent status/previous_status malformed: $g47f_parent"
fi
g47f_deps=$(echo "$g47f_parent" | jq -c '.dependencies | sort')
if [ "$g47f_deps" = "[4711,4712]" ]; then
  common_test_pass "Group 47 Fixture (e): the parent's dependencies[] names both children"
else
  common_test_fail "Group 47 Fixture (e): expected dependencies [4711,4712], got: $g47f_deps"
fi
if [ "$(echo "$g47f_parent" | jq -r '.dependency_rationale."4711".kind')" = "semantic" ] && \
   [ "$(echo "$g47f_parent" | jq -r '.dependency_rationale."4712".kind')" = "semantic" ]; then
  common_test_pass "Group 47 Fixture (e): both child dependency edges carry kind:semantic rationale"
else
  common_test_fail "Group 47 Fixture (e): dependency_rationale malformed: $(echo "$g47f_parent" | jq -c '.dependency_rationale')"
fi
g47f_child1=$(jq -c '.active_projects[] | select(.project_number==4711)' "$STATE_FILE")
g47f_child2=$(jq -c '.active_projects[] | select(.project_number==4712)' "$STATE_FILE")
if [ "$(echo "$g47f_child1" | jq -r '.parent_task')" = "4710" ] && [ "$(echo "$g47f_child1" | jq -r '.split_depth')" = "1" ] && \
   [ "$(echo "$g47f_child1" | jq -r '.status')" = "not_started" ] && [ "$(echo "$g47f_child1" | jq -r '.topic')" = "orchestration" ] && \
   [ "$(echo "$g47f_child2" | jq -r '.parent_task')" = "4710" ] && [ "$(echo "$g47f_child2" | jq -r '.split_depth')" = "1" ]; then
  common_test_pass "Group 47 Fixture (e): both children carry parent_task=4710, split_depth=1, status=not_started, inherited topic"
else
  common_test_fail "Group 47 Fixture (e): child shape malformed (child1: $g47f_child1, child2: $g47f_child2)"
fi
if [ "$(jq -r '[.active_projects[].status] | map(select(. == "expanded")) | length' "$STATE_FILE")" = "0" ]; then
  common_test_pass "Group 47 Fixture (e): 'expanded' is written nowhere"
else
  common_test_fail "Group 47 Fixture (e): an 'expanded' status appeared unexpectedly"
fi
if [ -d "$WORKDIR/specs/4711_split_off_the_parser" ] && [ -d "$WORKDIR/specs/4712_second_child" ]; then
  common_test_pass "Group 47 Fixture (e): both child task directories were created"
else
  common_test_fail "Group 47 Fixture (e): one or both child task directories are missing"
fi

# ─── Fixture (e2): dependent-waits bar -- an IN-BATCH candidate depending on the now-blocked
# split parent waits silently (no needs_human group, no blocked[] row) ──────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4710, "project_name": "g47f_divide", "task_type": "general", "status": "blocked", "previous_status": "researched", "description": "parent", "dependencies": [4711, 4712], "dependency_rationale": {"4711": {"kind": "semantic"}, "4712": {"kind": "semantic"}}, "file_scope": []},
    {"project_number": 4711, "project_name": "split_off_the_parser", "task_type": "general", "status": "not_started", "description": "child 1", "dependencies": [], "parent_task": 4710, "split_depth": 1, "file_scope": []},
    {"project_number": 4712, "project_name": "second_child", "task_type": "general", "status": "not_started", "description": "child 2", "dependencies": [], "parent_task": 4710, "split_depth": 1, "file_scope": []},
    {"project_number": 4713, "project_name": "g47f_dependent", "task_type": "general", "status": "not_started", "description": "a third-party candidate depending on the live split parent", "dependencies": [4710], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4713_g47f_dependent"
mkdir -p "$WORKDIR/specs/4713_g47f_dependent"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47f2.json"

run_sut --session g47f2 --no-plan-cache -- 4710 4713
if [ "$(jqf '.blocked | map(select(.task == 4713)) | length')" = "0" ]; then
  common_test_pass "Group 47 Fixture (e2): an in-batch dependent of the live split parent gets no blocked[] row"
else
  common_test_fail "Group 47 Fixture (e2): unexpected blocked[] row for the dependent, got: $LAST_STDOUT"
fi
if [ "$(jqf '.dispatch | map(select(.task == 4713)) | length')" = "0" ]; then
  common_test_pass "Group 47 Fixture (e2): the in-batch dependent is NOT dispatched this cycle (silently waiting, not handed to a person)"
else
  common_test_fail "Group 47 Fixture (e2): the dependent was unexpectedly dispatched despite its live, unresolved predecessor"
fi

# ─── Fixture (e3): the divide parent's own out-of-batch surfacing (Decision 6) -- on a LATER
# cycle where only the parent is in the invocation (its children, never appended to task_args,
# are not), the parent itself emits an out-of-batch blocked row naming the children ─────────────
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47f3.json"
run_sut --session g47f3 --no-plan-cache -- 4710
g47f3_reason=$(jqf '.blocked | map(select(.task == 4710)) | .[0].reason // ""')
if [[ "$g47f3_reason" == *"4711"* ]] && [[ "$g47f3_reason" == *"4712"* ]] && [[ "$g47f3_reason" == *"add them to the invocation"* ]]; then
  common_test_pass "Group 47 Fixture (e3): the parent's own out-of-batch blocked[] row names both children and the operator remedy (Decision 6)"
else
  common_test_fail "Group 47 Fixture (e3): expected the parent's blocked[] row to name both children, got: '$g47f3_reason'"
fi

# ─── Fixture (e4): divide_without_children -- an empty/absent children array is refused by
# name, parent's default linear move taken ────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4714, "project_name": "g47f4_divide_no_children", "task_type": "general", "status": "researched", "description": "Group 47 fixture (e4): divide with no children", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "divide", "rationale": "r", "evidence": ["e"], "children": []},
     "route_verdict_history": [{"verdict": "divide", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4714_g47f4_divide_no_children"
mkdir -p "$WORKDIR/specs/4714_g47f4_divide_no_children"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47f4.json"

run_sut --session g47f4 --no-plan-cache -- 4714
g47f4_disp=$(jq -r '.active_projects[] | select(.project_number==4714) | .route_verdict_history[-1].disposition' "$STATE_FILE")
if [ "$g47f4_disp" = "refused:route_verdict_policy:divide_without_children" ]; then
  common_test_pass "Group 47 Fixture (e4): an empty children array is refused by name"
else
  common_test_fail "Group 47 Fixture (e4): expected refused:route_verdict_policy:divide_without_children, got '$g47f4_disp'"
fi
if [ "$(jqf '.dispatch | map(select(.task == 4714 and .phase == "plan")) | length')" = "1" ]; then
  common_test_pass "Group 47 Fixture (e4): candidate #4714 still takes its default linear plan dispatch despite the refusal"
else
  common_test_fail "Group 47 Fixture (e4): expected the unchanged linear plan dispatch, got: $LAST_STDOUT"
fi

# ─── Fixture (e5): split_depth_exhausted -- a parent already at MAX_SPLIT_DEPTH=3 is refused
# by name, no children created ─────────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4715, "project_name": "g47f5_divide_depth", "task_type": "general", "status": "researched", "split_depth": 3, "description": "Group 47 fixture (e5): split_depth_exhausted", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "divide", "rationale": "r", "evidence": ["e"], "children": [{"title": "Should not be created", "description": "x"}]},
     "route_verdict_history": [{"verdict": "divide", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4715_g47f5_divide_depth"
mkdir -p "$WORKDIR/specs/4715_g47f5_divide_depth"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47f5.json"

run_sut --session g47f5 --no-plan-cache -- 4715
g47f5_disp=$(jq -r '.active_projects[] | select(.project_number==4715) | .route_verdict_history[-1].disposition' "$STATE_FILE")
if [ "$g47f5_disp" = "refused:route_verdict_policy:split_depth_exhausted" ]; then
  common_test_pass "Group 47 Fixture (e5): a parent already at MAX_SPLIT_DEPTH is refused by name"
else
  common_test_fail "Group 47 Fixture (e5): expected refused:route_verdict_policy:split_depth_exhausted, got '$g47f5_disp'"
fi
g47f5_count=$(jq '[.active_projects[] | select(.parent_task == 4715)] | length' "$STATE_FILE")
if [ "$g47f5_count" = "0" ]; then
  common_test_pass "Group 47 Fixture (e5): no child was created for the depth-exhausted candidate"
else
  common_test_fail "Group 47 Fixture (e5): expected 0 children created, got $g47f5_count"
fi

# ─── Fixtures (f)-(f7): hold_until acceptance, the bounded evaluator's five condition kinds,
# the allowlist refusal, and the bare-hold carve-out. A real hold-conditions/ allowlist root is
# created under the fixture's own deployed-shaped tree, matching
# HOLD_CONDITIONS_ALLOWLIST_ROOT="$SCRIPT_DIR/hold-conditions" in the SUT itself (SCRIPT_DIR
# resolves to $WORKDIR/.claude/scripts here) ──────────────────────────────────────────────────────
mkdir -p "$WORKDIR/.claude/scripts/hold-conditions"
printf 'exit 0\n' > "$WORKDIR/.claude/scripts/hold-conditions/g47g-always-true.sh"
printf 'exit 1\n' > "$WORKDIR/.claude/scripts/hold-conditions/g47g-always-false.sh"
chmod +x "$WORKDIR/.claude/scripts/hold-conditions/"*.sh

# Fixture (f): task_status_is -- the named task has not yet reached the named status (holds),
# then does (lifts, restoring prior_status, clearing all three hold fields plus the condition).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4716, "project_name": "g47g_tsi_dep", "task_type": "general", "status": "not_started", "description": "the dependency hold_until watches", "dependencies": [], "file_scope": []},
    {"project_number": 4717, "project_name": "g47g_tsi_hold", "task_type": "general", "status": "planned", "description": "Group 47 fixture (f): task_status_is", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "hold_until", "rationale": "r", "evidence": ["e"], "condition": {"kind": "task_status_is", "task": 4716, "status": "completed"}},
     "route_verdict_history": [{"verdict": "hold_until", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4717_g47g_tsi_hold"
mkdir -p "$WORKDIR/specs/4717_g47g_tsi_hold"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47g_f.json"

run_sut --session g47g_f --no-plan-cache -- 4717
g47g_f_entry=$(jq -c '.active_projects[] | select(.project_number==4717)' "$STATE_FILE")
if [ "$(echo "$g47g_f_entry" | jq -r '.status')" = "hold" ] && \
   [ "$(echo "$g47g_f_entry" | jq -r '.prior_status')" = "planned" ] && \
   [ "$(echo "$g47g_f_entry" | jq -r '.hold_until_condition.kind')" = "task_status_is" ]; then
  common_test_pass "Group 47 Fixture (f): an accepted hold_until verdict writes status=hold, prior_status preserved, and hold_until_condition"
else
  common_test_fail "Group 47 Fixture (f): hold write malformed: $g47g_f_entry"
fi

# Dependency not yet at the named status -- stays held across a second cycle.
reset_lock_dirs
run_sut --session g47g_f --no-plan-cache -- 4717
if [ "$(jq -r '.active_projects[] | select(.project_number==4717) | .status' "$STATE_FILE")" = "hold" ]; then
  common_test_pass "Group 47 Fixture (f): task_status_is -- stays held while the named task has not reached the named status"
else
  common_test_fail "Group 47 Fixture (f): unexpectedly lifted before the dependency reached the named status"
fi

# Dependency reaches the named status -- the NEXT cycle lifts the hold.
jq '(.active_projects[] | select(.project_number==4716) | .status) = "completed"' "$STATE_FILE" > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"
reset_lock_dirs
run_sut --session g47g_f --no-plan-cache -- 4717
g47g_f_lifted=$(jq -c '.active_projects[] | select(.project_number==4717)' "$STATE_FILE")
if [ "$(echo "$g47g_f_lifted" | jq -r '.status')" != "hold" ] && \
   [ "$(echo "$g47g_f_lifted" | jq -r '.hold_until_condition // "CLEARED"')" = "CLEARED" ] && \
   [ "$(echo "$g47g_f_lifted" | jq -r '.hold_reason // "CLEARED"')" = "CLEARED" ] && \
   [ "$(echo "$g47g_f_lifted" | jq -r '.prior_status // "CLEARED"')" = "CLEARED" ]; then
  common_test_pass "Group 47 Fixture (f): task_status_is -- once the named task reaches the named status, the NEXT cycle lifts the hold, restores prior_status, and clears all hold fields"
else
  common_test_fail "Group 47 Fixture (f): expected a clean lift once the dependency completed, got: $g47g_f_lifted"
fi
if [ "$(jqf '.dispatch | map(select(.task == 4717)) | length')" = "1" ]; then
  common_test_pass "Group 47 Fixture (f): the newly-lifted candidate is also eligible and dispatched in this SAME cycle (evaluator runs before the eligibility loop)"
else
  common_test_fail "Group 47 Fixture (f): expected the lifted candidate to be dispatched this same cycle, got: $LAST_STDOUT"
fi

# Fixture (f2): path_exists.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4718, "project_name": "g47g_path_hold", "task_type": "general", "status": "planned", "description": "Group 47 fixture (f2): path_exists", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "hold_until", "rationale": "r", "evidence": ["e"], "condition": {"kind": "path_exists", "path": "specs/4718_g47g_path_hold/.unblocked.marker"}},
     "route_verdict_history": [{"verdict": "hold_until", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4718_g47g_path_hold"
mkdir -p "$WORKDIR/specs/4718_g47g_path_hold"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47g_f2.json"

run_sut --session g47g_f2 --no-plan-cache -- 4718
if [ "$(jq -r '.active_projects[] | select(.project_number==4718) | .status' "$STATE_FILE")" = "hold" ]; then
  common_test_pass "Group 47 Fixture (f2): path_exists -- holds while the named path is absent"
else
  common_test_fail "Group 47 Fixture (f2): expected the task to be held before the marker path exists"
fi
touch "$WORKDIR/specs/4718_g47g_path_hold/.unblocked.marker"
reset_lock_dirs
run_sut --session g47g_f2 --no-plan-cache -- 4718
if [ "$(jq -r '.active_projects[] | select(.project_number==4718) | .status' "$STATE_FILE")" != "hold" ]; then
  common_test_pass "Group 47 Fixture (f2): path_exists -- lifts once the named path exists"
else
  common_test_fail "Group 47 Fixture (f2): expected the hold to lift once the marker path exists"
fi

# Fixture (f3): date_after.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4719, "project_name": "g47g_date_hold", "task_type": "general", "status": "planned", "description": "Group 47 fixture (f3): date_after", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "hold_until", "rationale": "r", "evidence": ["e"], "condition": {"kind": "date_after", "date": "2099-12-31"}},
     "route_verdict_history": [{"verdict": "hold_until", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4719_g47g_date_hold"
mkdir -p "$WORKDIR/specs/4719_g47g_date_hold"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47g_f3.json"
run_sut --session g47g_f3 --no-plan-cache -- 4719
if [ "$(jq -r '.active_projects[] | select(.project_number==4719) | .status' "$STATE_FILE")" = "hold" ]; then
  common_test_pass "Group 47 Fixture (f3): date_after -- holds while the named (far-future) date has not passed"
else
  common_test_fail "Group 47 Fixture (f3): expected the task to be held before the named date"
fi
jq '(.active_projects[] | select(.project_number==4719) | .hold_until_condition.date) = "2000-01-01"' "$STATE_FILE" > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"
reset_lock_dirs
run_sut --session g47g_f3 --no-plan-cache -- 4719
if [ "$(jq -r '.active_projects[] | select(.project_number==4719) | .status' "$STATE_FILE")" != "hold" ]; then
  common_test_pass "Group 47 Fixture (f3): date_after -- lifts once the named date has passed"
else
  common_test_fail "Group 47 Fixture (f3): expected the hold to lift once the named date was in the past"
fi

# Fixture (f4): command_exits_zero against a real allowlisted fixture script.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4723, "project_name": "g47g_cmd_hold", "task_type": "general", "status": "planned", "description": "Group 47 fixture (f4): command_exits_zero", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "hold_until", "rationale": "r", "evidence": ["e"], "condition": {"kind": "command_exits_zero", "command": "g47g-always-false.sh"}},
     "route_verdict_history": [{"verdict": "hold_until", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4723_g47g_cmd_hold"
mkdir -p "$WORKDIR/specs/4723_g47g_cmd_hold"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47g_f4.json"
run_sut --session g47g_f4 --no-plan-cache -- 4723
if [ "$(jq -r '.active_projects[] | select(.project_number==4723) | .status' "$STATE_FILE")" = "hold" ]; then
  common_test_pass "Group 47 Fixture (f4): command_exits_zero -- holds while the allowlisted script exits non-zero"
else
  common_test_fail "Group 47 Fixture (f4): expected the task to be held while the script exits non-zero"
fi
jq '(.active_projects[] | select(.project_number==4723) | .hold_until_condition.command) = "g47g-always-true.sh"' "$STATE_FILE" > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"
reset_lock_dirs
run_sut --session g47g_f4 --no-plan-cache -- 4723
if [ "$(jq -r '.active_projects[] | select(.project_number==4723) | .status' "$STATE_FILE")" != "hold" ]; then
  common_test_pass "Group 47 Fixture (f4): command_exits_zero -- lifts once the allowlisted script exits 0"
else
  common_test_fail "Group 47 Fixture (f4): expected the hold to lift once the script exits 0"
fi

# Fixture (f5): human_only never auto-clears and surfaces in held_on_condition_notices.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4724, "project_name": "g47g_human_hold", "task_type": "general", "status": "planned", "description": "Group 47 fixture (f5): human_only", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "hold_until", "rationale": "r", "evidence": ["e"], "condition": {"kind": "human_only", "note": "needs a scope call"}},
     "route_verdict_history": [{"verdict": "hold_until", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4724_g47g_human_hold"
mkdir -p "$WORKDIR/specs/4724_g47g_human_hold"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47g_f5.json"
run_sut --session g47g_f5 --no-plan-cache -- 4724
reset_lock_dirs
run_sut --session g47g_f5 --no-plan-cache -- 4724
if [ "$(jq -r '.active_projects[] | select(.project_number==4724) | .status' "$STATE_FILE")" = "hold" ]; then
  common_test_pass "Group 47 Fixture (f5): human_only -- never auto-clears across repeated cycles"
else
  common_test_fail "Group 47 Fixture (f5): human_only hold was unexpectedly lifted"
fi
g47g_f5_notice=$(jq -c '.held_on_condition_notices // [] | map(select(.task == 4724)) | .[0] // {}' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47g_f5.json")
if [ "$(echo "$g47g_f5_notice" | jq -r '.kind // ""')" = "human_only" ] && [ "$(echo "$g47g_f5_notice" | jq -r '.note // ""')" = "needs a scope call" ]; then
  common_test_pass "Group 47 Fixture (f5): human_only surfaces a held_on_condition_notices entry naming the condition's note"
else
  common_test_fail "Group 47 Fixture (f5): expected a held_on_condition_notices entry, got: $g47g_f5_notice"
fi

# Fixture (f6): allowlist refusal -- a traversal or absolute-path command value neither executes
# nor clears the hold, and the rejected value is named in the resulting stderr.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4725, "project_name": "g47g_traversal_hold", "task_type": "general", "status": "planned", "description": "Group 47 fixture (f6): allowlist refusal", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "hold_until", "rationale": "r", "evidence": ["e"], "condition": {"kind": "command_exits_zero", "command": "../../etc/passwd"}},
     "route_verdict_history": [{"verdict": "hold_until", "phase": "plan", "dispatch_seq": 1, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4725_g47g_traversal_hold"
mkdir -p "$WORKDIR/specs/4725_g47g_traversal_hold"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47g_f6.json"
run_sut --session g47g_f6 --no-plan-cache -- 4725
reset_lock_dirs
run_sut --session g47g_f6 --no-plan-cache -- 4725
if [ "$(jq -r '.active_projects[] | select(.project_number==4725) | .status' "$STATE_FILE")" = "hold" ] && \
   [ "$(jq -r '.active_projects[] | select(.project_number==4725) | .hold_until_condition // "CLEARED"' "$STATE_FILE")" != "CLEARED" ]; then
  common_test_pass "Group 47 Fixture (f6): a traversal command value neither executes nor clears the hold"
else
  common_test_fail "Group 47 Fixture (f6): expected the hold to survive an allowlist-rejected command value"
fi
if [[ "$LAST_STDERR" == *"../../etc/passwd"* ]] && [[ "$LAST_STDERR" == *"human_only"* ]]; then
  common_test_pass "Group 47 Fixture (f6): the rejected command value is named on stderr, degrading to human_only"
else
  common_test_fail "Group 47 Fixture (f6): stderr does not name the rejected value / human_only degradation, got: $LAST_STDERR"
fi

# Fixture (f7): a BARE operator hold (no hold_until_condition at all) is completely untouched by
# the evaluator -- Decision 4's narrow carve-out.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4726, "project_name": "g47g_bare_hold", "task_type": "general", "status": "hold", "prior_status": "planned", "hold_reason": "operator paused", "held_at": "2026-01-01", "description": "Group 47 fixture (f7): bare operator hold", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/4726_g47g_bare_hold"
mkdir -p "$WORKDIR/specs/4726_g47g_bare_hold"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g47g_f7.json"
run_sut --session g47g_f7 --no-plan-cache -- 4726
g47g_f7_entry=$(jq -c '.active_projects[] | select(.project_number==4726)' "$STATE_FILE")
if [ "$g47g_f7_entry" = '{"project_number":4726,"project_name":"g47g_bare_hold","task_type":"general","status":"hold","prior_status":"planned","hold_reason":"operator paused","held_at":"2026-01-01","description":"Group 47 fixture (f7): bare operator hold","dependencies":[],"file_scope":[]}' ]; then
  common_test_pass "Group 47 Fixture (f7): a bare operator hold (no hold_until_condition) is byte-for-byte untouched by the evaluator"
else
  common_test_fail "Group 47 Fixture (f7): a bare operator hold was unexpectedly modified: $g47g_f7_entry"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 51: creation-time implement_direct reachability (task_creation_entry_estimate) --
# (a) the dispatch_seq: 0 sentinel regression case (a creation-phase history entry is NOT
#     refused as unresolvable), (b) a creation-phase implement_direct with a substantive
#     description accepted with route_spec_from_description set, (c) the same with an absent/
#     trivial description refused under the NEW gate name
#     route_verdict_policy:implement_direct_no_spec_source, with that name appearing in the
#     written disposition string. Fixture (b) of Group 47 above (and its no-report companion)
#     already proves the NON-creation implement_direct path (phase "research",
#     implement_direct_no_report) stays byte-identical -- not duplicated here.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 51: creation-time implement_direct reachability"

# ─── Fixture (a): dispatch_seq: 0 is the creation sentinel, NOT an unresolvable verdict_seq ────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5101, "project_name": "g51a_dsc_zero", "task_type": "general", "status": "not_started", "description": "Group 51 fixture (a): dispatch_seq 0 creation sentinel is not refused as unresolvable", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "light_plan", "rationale": "self-contained, two edit sites named", "evidence": ["e"]},
     "route_verdict_history": [{"verdict": "light_plan", "phase": "creation", "dispatch_seq": 0, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/5101_g51a_dsc_zero"
mkdir -p "$WORKDIR/specs/5101_g51a_dsc_zero/reports"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g51a.json"

run_sut --session g51a --no-plan-cache -- 5101
if [[ "$LAST_STDERR" != *"route_verdict_policy:unresolvable_verdict_seq"* ]]; then
  common_test_pass "Group 51 Fixture (a): a creation-phase dispatch_seq:0 history entry is NOT refused as unresolvable"
else
  common_test_fail "Group 51 Fixture (a): dispatch_seq:0 was wrongly treated as unresolvable, got: $LAST_STDERR"
fi
if [ "$(jqf '.dispatch | map(select(.task == 5101 and .phase == "plan")) | length')" = "1" ]; then
  common_test_pass "Group 51 Fixture (a): light_plan overrides a 'not_started' candidate #5101 to a plan dispatch"
else
  common_test_fail "Group 51 Fixture (a): expected a plan dispatch for candidate #5101, got: $LAST_STDOUT"
fi
g51a_disp=$(jq -r '.active_projects[] | select(.project_number==5101) | .route_verdict_history[-1].disposition' "$STATE_FILE")
if [ "$g51a_disp" = "accepted" ]; then
  common_test_pass "Group 51 Fixture (a): the creation-phase verdict is recorded as accepted (not refused)"
else
  common_test_fail "Group 51 Fixture (a): expected disposition 'accepted', got '$g51a_disp'"
fi
g51a_consumed_seq=$(jq -r '.active_projects[] | select(.project_number==5101) | .route_verdict_usage.consumed_seq // "null"' "$STATE_FILE")
if [ "$g51a_consumed_seq" = "0" ]; then
  common_test_pass "Group 51 Fixture (a): route_verdict_usage.consumed_seq is written as 0 (the creation sentinel), not left null"
else
  common_test_fail "Group 51 Fixture (a): expected consumed_seq 0, got '$g51a_consumed_seq'"
fi
# Once-only consumption: a second apply_route_verdict_policy pass over the SAME task (same
# state, same session, no new dispatch_seq) is a no-op -- no new route_verdict_history entry, no
# re-emitted ROUTE-VERDICT line, same cycle result.
g51a_hist_len_before=$(jq -r '.active_projects[] | select(.project_number==5101) | .route_verdict_history | length' "$STATE_FILE")
reset_lock_dirs
run_sut --session g51a --no-plan-cache -- 5101
g51a_hist_len_after=$(jq -r '.active_projects[] | select(.project_number==5101) | .route_verdict_history | length' "$STATE_FILE")
if [ "$g51a_hist_len_after" = "$g51a_hist_len_before" ]; then
  common_test_pass "Group 51 Fixture (a): a second cycle over the same already-consumed verdict appends no new route_verdict_history entry"
else
  common_test_fail "Group 51 Fixture (a): route_verdict_history grew on a second cycle ($g51a_hist_len_before -> $g51a_hist_len_after)"
fi
if [[ "$LAST_STDERR" != *"ROUTE-VERDICT"* ]]; then
  common_test_pass "Group 51 Fixture (a): a second cycle emits no ROUTE-VERDICT line at all (the once-only short-circuit, not even a refusal)"
else
  common_test_fail "Group 51 Fixture (a): a second cycle unexpectedly emitted a ROUTE-VERDICT line: $LAST_STDERR"
fi
if [ "$(jqf '.dispatch | map(select(.task == 5101 and .phase == "plan")) | length')" = "1" ]; then
  common_test_pass "Group 51 Fixture (a): the second cycle still dispatches to plan via the ordinary linear move (triage alone, verdict already consumed)"
else
  common_test_fail "Group 51 Fixture (a): expected the second cycle to still dispatch to plan, got: $LAST_STDOUT"
fi

# ─── Fixture (b): creation-phase implement_direct with a substantive description -- accepted,
# route_spec_from_description set, composed dispatch carries "## Spec (No Plan — Description)"
# naming the description and the unvalidated-premise sentences, with no plan_path/spec_report_path
# line ────────────────────────────────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5102, "project_name": "g51b_spec_from_desc", "task_type": "general", "status": "not_started", "description": "Group 51 fixture (b): this is a self-contained, substantive description naming exactly what to do -- add a new constant and one new case to an existing dispatcher function, following the pattern three sibling cases already use, with no claims about current code left to verify.", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "implement_direct", "rationale": "self-contained, small, single-area", "evidence": ["e"]},
     "route_verdict_history": [{"verdict": "implement_direct", "phase": "creation", "dispatch_seq": 0, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/5102_g51b_spec_from_desc"
mkdir -p "$WORKDIR/specs/5102_g51b_spec_from_desc"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g51b.json"

run_sut --session g51b --no-plan-cache -- 5102
if [ "$(jqf '.dispatch | map(select(.task == 5102 and .phase == "implement")) | length')" = "1" ]; then
  common_test_pass "Group 51 Fixture (b): creation-phase implement_direct with a substantive description dispatches to implement"
else
  common_test_fail "Group 51 Fixture (b): expected an implement dispatch for candidate #5102, got: $LAST_STDOUT"
fi
g51b_dispatch_file="$(jqf '.dispatch | map(select(.task == 5102)) | .[0].dispatch_file // empty')"
if [ -f "$g51b_dispatch_file" ] && grep -q "## Spec (No Plan — Description)" "$g51b_dispatch_file" \
   && grep -q "self-contained, substantive description" "$g51b_dispatch_file" \
   && grep -qi "NO RESEARCH ROUND" "$g51b_dispatch_file" \
   && ! grep -q "^- plan_path:" "$g51b_dispatch_file" \
   && ! grep -q "^- spec_report_path:" "$g51b_dispatch_file"; then
  common_test_pass "Group 51 Fixture (b): the composed dispatch carries '## Spec (No Plan — Description)' with the description and the unvalidated-premise sentence, no plan_path/spec_report_path line"
else
  common_test_fail "Group 51 Fixture (b): expected the description-spec section in $g51b_dispatch_file"
fi
g51b_consumed_seq=$(jq -r '.active_projects[] | select(.project_number==5102) | .route_verdict_usage.consumed_seq // "null"' "$STATE_FILE")
if [ "$g51b_consumed_seq" = "0" ]; then
  common_test_pass "Group 51 Fixture (b): route_verdict_usage.consumed_seq is written as 0 (the creation sentinel), not left null"
else
  common_test_fail "Group 51 Fixture (b): expected consumed_seq 0, got '$g51b_consumed_seq'"
fi
# Once-only consumption, same technique as Fixture (a) above.
g51b_hist_len_before=$(jq -r '.active_projects[] | select(.project_number==5102) | .route_verdict_history | length' "$STATE_FILE")
reset_lock_dirs
run_sut --session g51b --no-plan-cache -- 5102
g51b_hist_len_after=$(jq -r '.active_projects[] | select(.project_number==5102) | .route_verdict_history | length' "$STATE_FILE")
if [ "$g51b_hist_len_after" = "$g51b_hist_len_before" ]; then
  common_test_pass "Group 51 Fixture (b): a second cycle over the same already-consumed verdict appends no new route_verdict_history entry"
else
  common_test_fail "Group 51 Fixture (b): route_verdict_history grew on a second cycle ($g51b_hist_len_before -> $g51b_hist_len_after)"
fi
if [[ "$LAST_STDERR" != *"ROUTE-VERDICT"* ]]; then
  common_test_pass "Group 51 Fixture (b): a second cycle emits no ROUTE-VERDICT line at all (the once-only short-circuit, not even a refusal)"
else
  common_test_fail "Group 51 Fixture (b): a second cycle unexpectedly emitted a ROUTE-VERDICT line: $LAST_STDERR"
fi

# ─── Fixture (c): the SAME creation-phase implement_direct verdict, but the candidate's own
# description is absent/trivial -- refused under the NEW gate name
# route_verdict_policy:implement_direct_no_spec_source, distinct from implement_direct_no_report,
# with that name appearing in the written disposition string ───────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5103, "project_name": "g51c_no_spec_source", "task_type": "general", "status": "not_started", "description": "too short", "dependencies": [], "file_scope": [],
     "route_verdict": {"verdict": "implement_direct", "rationale": "self-contained, small, single-area", "evidence": ["e"]},
     "route_verdict_history": [{"verdict": "implement_direct", "phase": "creation", "dispatch_seq": 0, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"}]
    }
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/5103_g51c_no_spec_source"
mkdir -p "$WORKDIR/specs/5103_g51c_no_spec_source"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g51c.json"

run_sut --session g51c --no-plan-cache -- 5103
if [[ "$LAST_STDERR" == *"route_verdict_policy:implement_direct_no_spec_source"* ]]; then
  common_test_pass "Group 51 Fixture (c): refused by the NEW name (route_verdict_policy:implement_direct_no_spec_source) with a trivial description"
else
  common_test_fail "Group 51 Fixture (c): expected the named no-spec-source refusal on stderr, got: $LAST_STDERR"
fi
if [[ "$LAST_STDERR" != *"implement_direct_no_report"* ]]; then
  common_test_pass "Group 51 Fixture (c): the creation-phase refusal never falls through to implement_direct_no_report"
else
  common_test_fail "Group 51 Fixture (c): unexpectedly also mentioned implement_direct_no_report: $LAST_STDERR"
fi
if [ "$(jqf '.dispatch | map(select(.task == 5103 and .phase == "implement")) | length')" = "0" ]; then
  common_test_pass "Group 51 Fixture (c): no implement dispatch is composed for the refused candidate"
else
  common_test_fail "Group 51 Fixture (c): unexpectedly composed an implement dispatch, got: $LAST_STDOUT"
fi
g51c_disp=$(jq -r '.active_projects[] | select(.project_number==5103) | .route_verdict_history[-1].disposition' "$STATE_FILE")
if [ "$g51c_disp" = "refused:route_verdict_policy:implement_direct_no_spec_source" ]; then
  common_test_pass "Group 51 Fixture (c): the written disposition string names the new refusing gate"
else
  common_test_fail "Group 51 Fixture (c): expected refused:route_verdict_policy:implement_direct_no_spec_source, got '$g51c_disp'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 52: the DONE WHEN "code-claim fixture" -- a 'not_started' task with NO route_verdict
# field at all stays at the 'research' group with triage_group/triage_reason UNTOUCHED by
# apply_route_verdict_policy (the no-verdict short-circuit), asserting Decision 2's "absence
# means research" contract end-to-end rather than only in prose. Group 47's own no-verdict
# invariance fixture (status "researched") already proves the general invariant; this fixture
# is the CREATION-TIME framing specifically: a freshly created, never-researched task.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 52: the DONE WHEN code-claim fixture -- no route_verdict means research, untouched"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5201, "project_name": "g52_code_claim", "task_type": "general", "status": "not_started", "description": "Group 52: a description asserting a checkable fact about current code -- no creation-time route_verdict was written for this task, so it must stay at the research group untouched.", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -rf "$WORKDIR/specs/5201_g52_code_claim"
mkdir -p "$WORKDIR/specs/5201_g52_code_claim"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g52.json"

run_sut --session g52 --no-plan-cache -- 5201
if [ "$(jqf '.dispatch | map(select(.task == 5201 and .phase == "research")) | length')" = "1" ]; then
  common_test_pass "Group 52: a 'not_started' candidate with no route_verdict dispatches to research (the undecorated default)"
else
  common_test_fail "Group 52: expected a research dispatch for candidate #5201, got: $LAST_STDOUT"
fi
if [[ "$LAST_STDERR" != *"ROUTE-VERDICT"* ]]; then
  common_test_pass "Group 52: no ROUTE-VERDICT line of any kind is emitted (the policy never even considers this task)"
else
  common_test_fail "Group 52: unexpectedly emitted a ROUTE-VERDICT line: $LAST_STDERR"
fi
g52_entry_after=$(jq -c '.active_projects[] | select(.project_number==5201) | {route_verdict, route_verdict_history, route_verdict_usage}' "$STATE_FILE")
if [ "$g52_entry_after" = '{"route_verdict":null,"route_verdict_history":null,"route_verdict_usage":null}' ]; then
  common_test_pass "Group 52: no route-verdict field of any kind is introduced by this cycle"
else
  common_test_fail "Group 52: a route-verdict field was unexpectedly introduced: $g52_entry_after"
fi
# triage_reason[$t] is internal bookkeeping with no direct JSON surface to inspect, but the
# no-ROUTE-VERDICT-line assertion above is itself the proof that route_verdict_policy_refuse (the
# ONLY function that ever writes triage_reason) was never called for this task -- the no-verdict
# short-circuit at apply_route_verdict_policy's own top returns before touching
# triage_group[$t]/triage_reason[$t] at all, so "untouched by the policy" is already established.

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 48: auto_serialization_edge -- goal (c) of the rolling-dispatch-and-shared-record-scope
# decision. An UNORDERED in_batch file_scope_collision defer now backfills a durable
# dependencies[] edge (the deferred candidate depends on the peer that stayed admitted) with
# dependency_rationale kind "serialization", so the pair sequences through the ordinary
# dependency gate on a later cycle instead of re-colliding every cycle. Follows Group 34b's own
# technique exactly: stub orchestrate-batch-admit.sh to return a fixed, hand-controlled verdict
# for the one candidate under test, so this group exercises the CONSUMING side (orchestrate-
# cycle-plan.sh's new case-arm wiring) without depending on a real co-dispatched peer actually
# producing that verdict. The colliding peer still needs a REAL state.json entry (not necessarily
# in this cycle's own task-number arguments, mirroring Group 45's technique) because
# update-task-status.sh's --depends-on-add refuses a predecessor absent from active_projects.
#
# validate-state.sh (+ its own degrade-safe-optional lib/redeploy-remedy-lib.sh) is copied here
# for the FIRST time in this suite: --depends-on-add's mandatory write-time cycle check requires
# it, and no earlier group's REAL update-task-status.sh copy ever exercised that flag.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 48: auto_serialization_edge on an unordered in_batch file_scope_collision defer"

cp "$CORE_DIR/validate-state.sh" "$WORKDIR/.claude/scripts/validate-state.sh"
[ -f "$CORE_DIR/lib/redeploy-remedy-lib.sh" ] && cp "$CORE_DIR/lib/redeploy-remedy-lib.sh" "$WORKDIR/.claude/scripts/lib/redeploy-remedy-lib.sh"
chmod +x "$WORKDIR/.claude/scripts/validate-state.sh"

# stub_batch_admit_defer <defer_reason> <collision_scope> <colliding_task_number_or_null>
# <overlapping_path>: writes a fresh orchestrate-batch-admit.sh stub (Group 34b's own technique)
# that emits the SAME hand-controlled defer verdict for every task_number it is invoked with,
# substituting that caller's own argument as $t -- this suite's existing convention for a
# single-candidate cycle where only one task_number is ever actually passed to the SUT.
stub_batch_admit_defer() {
  local dr="$1" cs="$2" ctn="$3" ov="$4"
  cat > "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do
  case "\$a" in
    --*) prev="\$a"; continue ;;
    *) if [ "\${prev:-}" = "--invocation-count" ] || [ "\${prev:-}" = "--session-id" ] || [ "\${prev:-}" = "--phase-map" ]; then prev=""; continue; fi
       jq -n -c --argjson t "\$a" '{task_number: \$t, decision: "defer", self_modifying: false, defer_reason: "$dr", colliding_task_number: $ctn, colliding_task_status: "not_started", collision_scope: "$cs", overlapping_path: "$ov", reason: "fixture: $dr defer"}' ;;
  esac
done
EOF
  chmod +x "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"
}

# ── Case A (the Acceptance case): an in_batch collision adds the edge, with dependency_rationale
# kind "serialization", and the defer_ledger entry stays present alongside it. ───────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4810, "project_name": "g48_peer_a", "task_type": "general", "status": "implementing", "description": "Group 48 Case A: the peer that stays admitted (never itself this cycle's own candidate)", "dependencies": [], "file_scope": []},
    {"project_number": 4811, "project_name": "g48a_dependent", "task_type": "general", "status": "not_started", "description": "Group 48 Case A: the deferred candidate", "dependencies": [], "file_scope": ["scope/g48real"]}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g48a.json"
stub_batch_admit_defer "file_scope_collision" "in_batch" "4810" "scope/g48real"
run_sut --session g48a --no-plan-cache -- 4811

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case A: the LIVE cycle exits 0"
else
  common_test_fail "Case A: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
g48a_deps=$(jq -c '.active_projects[] | select(.project_number == 4811) | .dependencies // []' "$STATE_FILE")
if [ "$g48a_deps" = "[4810]" ]; then
  common_test_pass "Case A: candidate #4811 now depends on peer #4810"
else
  common_test_fail "Case A: expected dependencies [4810], got $g48a_deps"
fi
g48a_rationale_kind=$(jq -r '.active_projects[] | select(.project_number == 4811) | .dependency_rationale["4810"].kind // "MISSING"' "$STATE_FILE")
if [ "$g48a_rationale_kind" = "serialization" ]; then
  common_test_pass "Case A: dependency_rationale[4810].kind is \"serialization\""
else
  common_test_fail "Case A: expected dependency_rationale[4810].kind serialization, got $g48a_rationale_kind"
fi
mt_g48a="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g48a.json"
g48a_ledger_count=$(jq '[.defer_ledger[]? | select(.task == 4811 and .defer_reason == "file_scope_collision")] | length' "$mt_g48a" 2>/dev/null)
if [ "$g48a_ledger_count" = "1" ]; then
  common_test_pass "Case A: the defer_ledger entry for #4811 is still present (additive, not replaced)"
else
  common_test_fail "Case A: expected exactly one defer_ledger entry for #4811, got $g48a_ledger_count (mt_state: $(cat "$mt_g48a" 2>/dev/null))"
fi
if [[ "$LAST_STDERR" == *"AUTO-EDGE"* && "$LAST_STDERR" == *"#4811"* && "$LAST_STDERR" == *"#4810"* ]]; then
  common_test_pass "Case A: stderr names the auto-added edge and both task numbers"
else
  common_test_fail "Case A: stderr does not name the auto-added edge: $LAST_STDERR"
fi

# ── Case B (repeat cycle): a second identical cycle over the now-edged state must NOT call
# update-task-status.sh again (the pre-check short-circuits) -- asserted by the AUTO-EDGE stderr
# line's ABSENCE (it only ever fires after a successful add) and by a byte-identical state.json.
state_before_b="$(cat "$STATE_FILE")"
run_sut --session g48a2 --no-plan-cache -- 4811
state_after_b="$(cat "$STATE_FILE")"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case B: the repeat LIVE cycle exits 0"
else
  common_test_fail "Case B: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [[ "$LAST_STDERR" != *"AUTO-EDGE"* ]]; then
  common_test_pass "Case B: the repeat cycle's pre-check short-circuits -- no second AUTO-EDGE line"
else
  common_test_fail "Case B: the pre-check did not short-circuit; a second AUTO-EDGE line appeared: $LAST_STDERR"
fi
if [ "$state_before_b" = "$state_after_b" ]; then
  common_test_pass "Case B: state.json is byte-identical across the repeat cycle"
else
  common_test_fail "Case B: state.json changed across the repeat cycle (expected byte-identical)"
fi

# ── Case C: a cross_batch collision must NOT add an edge at all (the auto-edge is in_batch-only,
# matching this phase's own guard). ───────────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4813, "project_name": "g48c_peer", "task_type": "general", "status": "planned", "description": "Group 48 Case C: a cross_batch peer, not in this cycle's own candidates", "dependencies": [], "file_scope": []},
    {"project_number": 4812, "project_name": "g48c_dependent", "task_type": "general", "status": "not_started", "description": "Group 48 Case C: the deferred candidate (cross_batch)", "dependencies": [], "file_scope": ["scope/g48real3"]}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g48c.json"
stub_batch_admit_defer "file_scope_collision" "cross_batch" "4813" "scope/g48real3"
run_sut --session g48c --no-plan-cache -- 4812

g48c_deps=$(jq -c '.active_projects[] | select(.project_number == 4812) | .dependencies // []' "$STATE_FILE")
if [ "$g48c_deps" = "[]" ]; then
  common_test_pass "Case C: a cross_batch collision adds NO edge"
else
  common_test_fail "Case C: expected no dependencies added for a cross_batch collision, got $g48c_deps"
fi
if [[ "$LAST_STDERR" != *"AUTO-EDGE"* ]]; then
  common_test_pass "Case C: no AUTO-EDGE line for a cross_batch collision"
else
  common_test_fail "Case C: unexpected AUTO-EDGE line for a cross_batch collision: $LAST_STDERR"
fi

# ── Case D: colliding_task_number null -- no edge, no crash. ───────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4814, "project_name": "g48d_dependent", "task_type": "general", "status": "not_started", "description": "Group 48 Case D: colliding_task_number is null", "dependencies": [], "file_scope": ["scope/g48real4"]}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g48d.json"
stub_batch_admit_defer "file_scope_collision" "in_batch" "null" "scope/g48real4"
run_sut --session g48d --no-plan-cache -- 4814

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case D: a null colliding_task_number does not crash the cycle"
else
  common_test_fail "Case D: SUT exited $LAST_EXIT with a null colliding_task_number ($LAST_STDERR)"
fi
g48d_deps=$(jq -c '.active_projects[] | select(.project_number == 4814) | .dependencies // []' "$STATE_FILE")
if [ "$g48d_deps" = "[]" ]; then
  common_test_pass "Case D: no edge is added when colliding_task_number is null"
else
  common_test_fail "Case D: expected no dependencies added, got $g48d_deps"
fi
if [[ "$LAST_STDERR" != *"AUTO-EDGE"* ]]; then
  common_test_pass "Case D: no AUTO-EDGE line when colliding_task_number is null"
else
  common_test_fail "Case D: unexpected AUTO-EDGE line with a null colliding_task_number: $LAST_STDERR"
fi

# ── Case E: update-task-status.sh itself fails -- a named WARNING fires and the defer_ledger
# entry (written unconditionally, before this call) is unaffected. ────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4816, "project_name": "g48e_peer", "task_type": "general", "status": "planned", "description": "Group 48 Case E: the peer that stays admitted", "dependencies": [], "file_scope": []},
    {"project_number": 4815, "project_name": "g48e_dependent", "task_type": "general", "status": "not_started", "description": "Group 48 Case E: the deferred candidate, update-task-status.sh forced to fail", "dependencies": [], "file_scope": ["scope/g48real5"]}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g48e.json"
stub_batch_admit_defer "file_scope_collision" "in_batch" "4816" "scope/g48real5"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
echo "fixture: forced update-task-status.sh failure" >&2
exit 1
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"
run_sut --session g48e --no-plan-cache -- 4815

if [[ "$LAST_STDERR" == *"WARNING"* && "$LAST_STDERR" == *"auto-serialization-edge FAILED"* && "$LAST_STDERR" == *"#4815"* ]]; then
  common_test_pass "Case E: a named WARNING fires when update-task-status.sh itself fails"
else
  common_test_fail "Case E: expected a named auto-serialization-edge FAILED WARNING, got: $LAST_STDERR"
fi
g48e_deps=$(jq -c '.active_projects[] | select(.project_number == 4815) | .dependencies // []' "$STATE_FILE")
if [ "$g48e_deps" = "[]" ]; then
  common_test_pass "Case E: no edge is added when update-task-status.sh fails"
else
  common_test_fail "Case E: expected no dependencies added on a failing call, got $g48e_deps"
fi
mt_g48e="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g48e.json"
g48e_ledger_count=$(jq '[.defer_ledger[]? | select(.task == 4815 and .defer_reason == "file_scope_collision")] | length' "$mt_g48e" 2>/dev/null)
if [ "$g48e_ledger_count" = "1" ]; then
  common_test_pass "Case E: the defer_ledger entry for #4815 is unaffected by the failing auto-edge call"
else
  common_test_fail "Case E: expected exactly one defer_ledger entry for #4815, got $g48e_ledger_count (mt_state: $(cat "$mt_g48e" 2>/dev/null))"
fi

# ── Case F (Phase 2, Part 3): the LIVE edge write honors a NON-DEFAULT --state-file target --
# the edge lands in the given target, never in the sandbox's own regular/"live" $STATE_FILE
# (restores the REAL update-task-status.sh first; Case E's fixture forced it to fail and never
# restored it, matching the group's own existing teardown-at-the-end convention -- this case
# needs the real script earlier). ──────────────────────────────────────────────────────────────
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4818, "project_name": "g48f_peer", "task_type": "general", "status": "planned", "description": "Group 48 Case F: the peer that stays admitted", "dependencies": [], "file_scope": []},
    {"project_number": 4817, "project_name": "g48f_dependent", "task_type": "general", "status": "not_started", "description": "Group 48 Case F: the deferred candidate, run against a non-default --state-file target", "dependencies": [], "file_scope": ["scope/g48real6"]}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g48f.json"
stub_batch_admit_defer "file_scope_collision" "in_batch" "4818" "scope/g48real6"

g48f_alt_state="$WORKDIR/specs/alt-state-g48f.json"
cp "$STATE_FILE" "$g48f_alt_state"
g48f_live_state_before="$(cat "$STATE_FILE")"

g48f_stdout_file="$(mktemp)"; g48f_stderr_file="$(mktemp)"
bash "$SUT" --session g48f --no-plan-cache --state-file "$g48f_alt_state" 4817 >"$g48f_stdout_file" 2>"$g48f_stderr_file"
LAST_EXIT=$?
LAST_STDOUT="$(cat "$g48f_stdout_file")"
LAST_STDERR="$(cat "$g48f_stderr_file")"
rm -f "$g48f_stdout_file" "$g48f_stderr_file"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case F: the live cycle against a non-default --state-file target exits 0"
else
  common_test_fail "Case F: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
g48f_alt_deps=$(jq -c '.active_projects[] | select(.project_number == 4817) | .dependencies // []' "$g48f_alt_state" 2>/dev/null)
if [ "$g48f_alt_deps" = "[4818]" ]; then
  common_test_pass "Case F: candidate #4817 now depends on peer #4818, IN THE --state-file TARGET"
else
  common_test_fail "Case F: expected dependencies [4818] in the --state-file target, got $g48f_alt_deps"
fi
g48f_live_state_after="$(cat "$STATE_FILE")"
if [ "$g48f_live_state_before" = "$g48f_live_state_after" ]; then
  common_test_pass "Case F: the sandbox's own default/live state.json stayed byte-identical"
else
  common_test_fail "Case F: the sandbox's own default/live state.json CHANGED when it should have stayed untouched"
fi
if [[ "$LAST_STDERR" == *"AUTO-EDGE"* && "$LAST_STDERR" == *"#4817"* && "$LAST_STDERR" == *"#4818"* ]]; then
  common_test_pass "Case F: stderr names the auto-added edge and both task numbers"
else
  common_test_fail "Case F: stderr does not name the auto-added edge: $LAST_STDERR"
fi
rm -f "$g48f_alt_state"

# Group-scoped teardown: restore the REAL update-task-status.sh and orchestrate-batch-admit.sh --
# matching every earlier group's own restore-after-stub convention, even though this is the last
# group in this suite.
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
cp "$CORE_DIR/orchestrate-batch-admit.sh" "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh" "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 49: --in-flight-tasks unions into build_contended_manifest -- goal (a)'s mid-cycle
# rolling-dispatch re-admit call must rebuild the V5 contention manifest over the union of
# still-in-flight and newly-admitted candidate numbers, never the newly-admitted subset alone
# (the mitigation this plan's own Risks table names for the manifest-shrink hazard). Reuses
# Group 31's own MANIFEST_DIR and real (unstubbed) orchestrate-batch-admit.sh/update-task-status.sh
# -- both are already real at this point in the file (Group 48's teardown just above restored
# them).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 49: --in-flight-tasks unions into build_contended_manifest (rolling-dispatch mid-cycle rebuild)"

# ── Case F (the fix, positive): candidates #4820/#4821 are a STILL-IN-FLIGHT pair from an
# earlier call this same cycle (declared in state.json but deliberately NOT among this call's
# own positional arguments -- neither is being re-evaluated or re-admitted by this call at all),
# sharing a contended path with EACH OTHER. Candidate #4822 is the newly-admitted one this
# narrower re-admit call actually processes, with a DISJOINT path (so admission's own cross-batch
# collision check never gates it on #4820/#4821 at all -- it admits cleanly either way; this
# fixture is purely about whether the manifest still protects the #4820/#4821 pair, not about
# #4822's own admission). Passing "4820,4821" via --in-flight-tasks must union them into the
# manifest even though NEITHER is a candidate of this call. ──────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4820, "project_name": "g49_inflight_a", "task_type": "general", "status": "implementing", "description": "Group 49 Case F: one half of a still-in-flight pair from an earlier call this same cycle", "dependencies": [], "file_scope": ["scope/g49ab"]},
    {"project_number": 4821, "project_name": "g49_inflight_b", "task_type": "general", "status": "implementing", "description": "Group 49 Case F: the other half of the still-in-flight pair, sharing #4820's path", "dependencies": [], "file_scope": ["scope/g49ab"]},
    {"project_number": 4822, "project_name": "g49f_new_admit", "task_type": "general", "status": "not_started", "description": "Group 49 Case F: the newly-admitted candidate this narrower call processes, on a disjoint path", "dependencies": [], "file_scope": ["scope/g49new"]}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g49f.json"
rm -f "$MANIFEST_DIR/g49f.json"
run_sut --session g49f --in-flight-tasks "4820,4821" -- 4822  # task-ref-ok: command-usage example, category 3 (flag takes a number)

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case F: the LIVE cycle with --in-flight-tasks exits 0"
else
  common_test_fail "Case F: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ "$(jqf '.dispatch | map(select(.task == 4822)) | length')" = "1" ]; then
  common_test_pass "Case F: the newly-admitted candidate #4822 dispatches cleanly (disjoint path, no admission-layer collision)"
else
  common_test_fail "Case F: #4822 did not dispatch (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi
g49f_manifest="$MANIFEST_DIR/g49f.json"
if [ -f "$g49f_manifest" ]; then
  common_test_pass "Case F: the manifest is NOT removed -- the still-in-flight #4820/#4821 pair's contention survives this narrower call"
else
  common_test_fail "Case F: expected a manifest at $g49f_manifest (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi
g49f_row=$(jq -c '.contended[] | select(.path == "scope/g49ab")' "$g49f_manifest" 2>/dev/null)
if [ "$g49f_row" = '{"path":"scope/g49ab","tasks":[4820,4821],"granularity":"file"}' ]; then
  common_test_pass "Case F: the contended row still names BOTH still-in-flight siblings (#4820, #4821), neither of which was a candidate of this call"
else
  common_test_fail "Case F: unexpected contended row (expected tasks [4820,4821]): $g49f_row"
fi

# ── Case G (the hazard, demonstrated): the IDENTICAL fixture, but --in-flight-tasks OMITTED --
# this call never learns that #4820/#4821 are still in flight, so build_contended_manifest's own
# `< 2` branch strips the manifest entirely (this call's own probed_dispatch_post_h1 is just
# [#4822] alone) even though the #4820/#4821 pair is genuinely contending. This is the exact
# failure mode the union fix exists to prevent; demonstrating it confirms the fix is load-bearing,
# not merely additive. ─────────────────────────────────────────────────────────────────────────────
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g49g.json"
rm -f "$MANIFEST_DIR/g49g.json"
run_sut --session g49g -- 4822

g49g_manifest="$MANIFEST_DIR/g49g.json"
if [ ! -f "$g49g_manifest" ]; then
  common_test_pass "Case G: WITHOUT --in-flight-tasks, the manifest is removed/absent -- the #4820/#4821 pair's still-in-flight contention is invisible to this call (the hazard the fix closes)"
else
  common_test_fail "Case G: expected no manifest at $g49g_manifest without --in-flight-tasks, but one exists: $(cat "$g49g_manifest" 2>/dev/null)"
fi

# ── Case H: a malformed --in-flight-tasks value is a usage error (exit 2), same shape as the
# --failed-tasks sibling on orchestrate-batch-admit.sh. ─────────────────────────────────────────
run_sut --session g49h --in-flight-tasks "4820,not-a-number" -- 4822  # task-ref-ok: command-usage example, category 3 (flag takes a number)
if [ "$LAST_EXIT" -eq 2 ]; then
  common_test_pass "Case H: a malformed --in-flight-tasks value exits 2"
else
  common_test_fail "Case H: expected exit 2 for a malformed --in-flight-tasks value, got $LAST_EXIT ($LAST_STDERR)"
fi

jq --argjson a 4820 --argjson b 4821 --argjson c 4822 \
  '.active_projects |= map(select(.project_number != $a and .project_number != $b and .project_number != $c))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 50: Integrated three-mechanism fixture -- the three rolling-dispatch-and-shared-record-
# scope mechanisms working together on one scenario: (i) candidates #4901/#4902 share ONLY a
# declared shared-record path and are BOTH admitted in the same cycle; (ii) candidate #4903 has
# an unordered REAL-path overlap with #4902 and is auto-edged (dependency_rationale kind
# serialization) rather than deferred-and-forgotten; (iii) a second, narrower call -- the
# shell-observable proxy for the rolling-dispatch drain loop's mid-cycle re-admit, since no shell
# fixture can exercise the harness's own Agent tool -- still protects #4901/#4902's own
# shared-record contention in the contention manifest via --in-flight-tasks, even though that
# narrower call's own newly-admitted subset (#4904 alone) would otherwise trip the manifest's
# own `< 2` removal branch.
#
# Explicitly recorded here, not merely in the completion notes: this fixture covers the
# shell-observable half of DONE WHEN criterion 1 (the drain loop's re-admit step and the
# manifest union surviving it) ONLY. It does NOT and CANNOT cover the harness-capability half
# ("one finishes early starts its dependent before the others return") -- that requires a real
# top-level `/orchestrate` run with genuinely backgrounded Agent calls, which no shell suite can
# simulate. See `context/patterns/background-agent-dispatch.md` for the full account of what is,
# and is not, confirmed.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 50: integrated three-mechanism fixture (shared-record admission, auto-serialization edge, contention-manifest union)"

sr_fixture_present=false
[ -f "$WORKDIR/.claude/context/reference/shared-record-paths.json" ] && sr_fixture_present=true
if [ "$sr_fixture_present" = "false" ]; then
  common_test_info "Group 50: SKIPPED entirely -- shared-record-paths.json not present in the source store (degrade-safe; this suite copies it only when it exists)"
else
  write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 4901, "project_name": "g50_shared_a", "task_type": "general", "status": "not_started", "description": "Group 50 (i): shares only a declared shared-record path with #4902", "dependencies": [], "file_scope": ["specs/events.jsonl"]},
    {"project_number": 4902, "project_name": "g50_shared_b", "task_type": "general", "status": "not_started", "description": "Group 50 (i)+(ii): shares the shared-record path with #4901 AND a real path with #4903", "dependencies": [], "file_scope": ["specs/events.jsonl", "scope/g50real"]},
    {"project_number": 4903, "project_name": "g50_auto_edge_dependent", "task_type": "general", "status": "not_started", "description": "Group 50 (ii): unordered real-path overlap with #4902, no existing dependencies[] edge", "dependencies": [], "file_scope": ["scope/g50real"]}
  ]
}
EOF
  reset_lock_dirs
  rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g50.json"
  rm -f "$MANIFEST_DIR/g50.json"
  run_sut --session g50 --no-plan-cache -- 4901 4902 4903

  g50_ok=true
  [ "$(jqf '.dispatch | map(select(.task == 4901)) | length')" = "1" ] || { g50_ok=false; common_test_info "Group 50 (i): #4901 did not dispatch: $LAST_STDOUT"; }
  [ "$(jqf '.dispatch | map(select(.task == 4902)) | length')" = "1" ] || { g50_ok=false; common_test_info "Group 50 (i): #4902 did not dispatch: $LAST_STDOUT"; }
  [ "$(jqf '.dispatch | map(select(.task == 4903)) | length')" = "0" ] || { g50_ok=false; common_test_info "Group 50 (ii): #4903 unexpectedly dispatched (expected a defer): $LAST_STDOUT"; }
  if [ "$g50_ok" = true ]; then
    common_test_pass "Group 50 (i)+(ii): #4901 and #4902 both admit (shared-record-confined overlap), #4903 defers (real-path collision with #4902)"
  else
    common_test_fail "Group 50 (i)+(ii): dispatch-set assertion failed (see INFO lines above)"
  fi

  g50_c_deps=$(jq -c '.active_projects[] | select(.project_number == 4903) | .dependencies // []' "$STATE_FILE")
  if [ "$g50_c_deps" = "[4902]" ]; then
    common_test_pass "Group 50 (ii): #4903 was auto-edged to depend on #4902 (the real-path collision peer)"
  else
    common_test_fail "Group 50 (ii): expected #4903 dependencies [4902], got $g50_c_deps"
  fi
  g50_c_rationale=$(jq -r '.active_projects[] | select(.project_number == 4903) | .dependency_rationale["4902"].kind // "MISSING"' "$STATE_FILE")
  if [ "$g50_c_rationale" = "serialization" ]; then
    common_test_pass "Group 50 (ii): the auto-added edge carries dependency_rationale kind serialization"
  else
    common_test_fail "Group 50 (ii): expected dependency_rationale[4902].kind serialization, got $g50_c_rationale"
  fi

  g50_manifest="$MANIFEST_DIR/g50.json"
  g50_sr_row=$(jq -c '.contended[] | select(.path == "specs/events.jsonl")' "$g50_manifest" 2>/dev/null)
  if [ "$g50_sr_row" = '{"path":"specs/events.jsonl","tasks":[4901,4902],"granularity":"file"}' ]; then
    common_test_pass "Group 50 (i): the shared-record path still appears in the commit-time contention manifest (admission's advisory never substitutes for the V5 lease)"
  else
    common_test_fail "Group 50 (i): expected a contended row for specs/events.jsonl naming [4901,4902], got: $g50_sr_row"
  fi
  # scope/g50real deliberately does NOT appear in the manifest: build_contended_manifest is
  # called over probed_dispatch_post_h1 -- the set of tasks ACTUALLY DISPATCHED this cycle -- and
  # #4903 deferred (never dispatched), so it poses no commit-time concurrency risk this cycle at
  # all; its protection is the auto-added dependencies[] edge asserted above, for a LATER cycle,
  # not the contention manifest.
  g50_real_row=$(jq -c '.contended[] | select(.path == "scope/g50real")' "$g50_manifest" 2>/dev/null)
  if [ -z "$g50_real_row" ]; then
    common_test_pass "Group 50 (ii): scope/g50real correctly absent from the manifest -- #4903 deferred, never dispatched, so it needs no commit-time protection this cycle (the auto-edge is its protection, for a later cycle)"
  else
    common_test_fail "Group 50 (ii): expected NO contended row for scope/g50real (deferred #4903 never dispatches), got: $g50_real_row"
  fi

  # (iii) rolling-dispatch drain-loop proxy: a second, narrower call for a brand-new candidate
  # #4904 (disjoint path), with --in-flight-tasks naming #4901/#4902 as still in flight from the
  # call just above. The manifest must still protect their shared-record contention.
  g50_json=$(jq --argjson d 4904 \
    '.active_projects += [
      {"project_number": $d, "project_name": "g50_rolling_new_admit", "task_type": "general", "status": "not_started", "description": "Group 50 (iii): the newly-eligible candidate a mid-cycle re-admit call processes", "dependencies": [], "file_scope": ["scope/g50new"]}
    ]' "$STATE_FILE")
  echo "$g50_json" > "$STATE_FILE"
  run_sut --session g50 --no-plan-cache --in-flight-tasks "4901,4902" -- 4904  # task-ref-ok: command-usage example, category 3 (flag takes a number)

  if [ "$(jqf '.dispatch | map(select(.task == 4904)) | length')" = "1" ]; then
    common_test_pass "Group 50 (iii): the newly-eligible candidate #4904 dispatches cleanly"
  else
    common_test_fail "Group 50 (iii): #4904 did not dispatch: $LAST_STDOUT"
  fi
  g50_sr_row2=$(jq -c '.contended[] | select(.path == "specs/events.jsonl")' "$g50_manifest" 2>/dev/null)
  if [ "$g50_sr_row2" = '{"path":"specs/events.jsonl","tasks":[4901,4902],"granularity":"file"}' ]; then
    common_test_pass "Group 50 (iii): the narrower re-admit call's own manifest STILL protects #4901/#4902's shared-record contention via --in-flight-tasks"
  else
    common_test_fail "Group 50 (iii): expected the shared-record contended row to survive the narrower re-admit call, got: $g50_sr_row2"
  fi

  jq --argjson a 4901 --argjson b 4902 --argjson c 4903 --argjson d 4904 \
    '.active_projects |= map(select(.project_number != $a and .project_number != $b and .project_number != $c and .project_number != $d))' \
    "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 53: quota_exhausted whole-run stop -- a quota_halt-bearing mt_state_file halts the
# WHOLE run at cycle_plan_admission, before any dispatch composition; a marker-absent run is
# byte-unchanged in its ordinary stop behaviour.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 53: quota_exhausted whole-run stop (quota_halt marker consumption)"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9601, "project_name": "g53_quota", "task_type": "general", "status": "implementing", "description": "quota_halt-marked candidate", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g53_sess.json"
jq -n '{quota_halt: {reset_hint: "2026-12-08T00:00:00Z", model: "opus", alternatives: "sonnet,haiku"}}' \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g53_sess.json"

run_sut --session g53_sess -- 9601
if [ "$(jqf '.stop.reason')" = "quota_exhausted" ]; then
  common_test_pass "Group 53 (a): a quota_halt-bearing mt_state_file yields stop.reason=quota_exhausted"
else
  common_test_fail "Group 53 (a): expected stop.reason=quota_exhausted, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if [ -n "$(jqf '.stop.message')" ]; then
  common_test_pass "Group 53 (a): stop.message is non-empty"
else
  common_test_fail "Group 53 (a): expected a non-empty stop.message, got: $LAST_STDOUT"
fi
g53_msg="$(jqf '.stop.message')"
if [[ "$g53_msg" == *"opus"* ]] && [[ "$g53_msg" == *"2026-12-08T00:00:00Z"* ]] && [[ "$g53_msg" == *"sonnet,haiku"* ]]; then
  common_test_pass "Group 53 (a): stop.message carries the marker's model/reset-hint/alternatives fields"
else
  common_test_fail "Group 53 (a): stop.message does not carry the marker's fields, got: $g53_msg"
fi
if [[ "$g53_msg" == *"--haiku"* ]] || [[ "$g53_msg" == *"--sonnet"* ]] || [[ "$g53_msg" == *"--opus"* ]] || [[ "$g53_msg" == *"--fable"* ]]; then
  common_test_pass "Group 53 (a): stop.message cites the documented model-flag vocabulary"
else
  common_test_fail "Group 53 (a): stop.message does not cite any of --haiku/--sonnet/--opus/--fable, got: $g53_msg"
fi
if [ "$(jqf '.dispatch | length')" = "0" ]; then
  common_test_pass "Group 53 (a): zero dispatch rows"
else
  common_test_fail "Group 53 (a): expected zero dispatch rows, got: $LAST_STDOUT"
fi
g53_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g53_sess.json"
if [ "$(jq -r '.plan_cache // "absent"' "$g53_mt_state" 2>/dev/null)" = "absent" ] || [ "$(jq -r '.plan_cache // "absent"' "$g53_mt_state" 2>/dev/null)" = "null" ]; then
  common_test_pass "Group 53 (a): no plan_cache written (builds no dispatch row, so the write guard stays false)"
else
  common_test_fail "Group 53 (a): expected no plan_cache, got: $(jq -c '.plan_cache' "$g53_mt_state")"
fi

# (b) Marker-absent regression pin: byte-identical setup, no quota_halt key at all -- ordinary
# dispatch proceeds exactly as it would without this phase's change.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9602, "project_name": "g53_no_quota", "task_type": "general", "status": "implementing", "description": "no quota_halt marker", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g53_sess_b.json"

run_sut --session g53_sess_b -- 9602
if [ "$(jqf '.stop')" = "null" ] && [ "$(jqf '.dispatch | map(select(.task == 9602)) | length')" = "1" ]; then
  common_test_pass "Group 53 (b): marker-absent run dispatches normally with stop=null (byte-unchanged behaviour)"
else
  common_test_fail "Group 53 (b): expected stop=null and a normal dispatch, got: $LAST_STDOUT ($LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 54: shared pool width is the registered batch, never one call's positional count.
#
# REGRESSION GROUP for the SUT's "INVARIANT: the shared work-cycle pool" block. The pool
# (`.batch_cycle_budget`) is `batch_width * per_task_max_cycles`, where batch_width is the length
# of the PERSISTED `.task_numbers` and per_task_max_cycles is re-derived fresh from --hard on
# every call. A rolling-dispatch re-admit call is narrower than the batch by design (one
# newly-eligible candidate positionally, its still-in-flight siblings via --in-flight-tasks)
# while `.cycle_counts` keeps accumulating batch-wide, so a pool sized from the call's own
# positional count shrinks underneath spend already charged against the full width and the
# eligibility gate reports MAX_CYCLES with candidates still undispatched.
#
# What each case pins, so a future edit knows which half it broke:
#   Case A -- width: a narrowed call leaves the pool at full batch width.
#   Case B -- the write is unconditional: the SAME narrowed call under --hard re-derives the
#             pool from the current effort mode (a conditional/`//=` write would freeze it).
#   Case C -- consequence: batch-wide spend above ONE candidate's contribution but below the
#             pool does not MAX_CYCLES-block the re-admitted candidate.
#   Case D -- an out-of-batch number is announced on stderr and never widens the pool.
#   Case E -- an empty persisted `.task_numbers` degrades loudly to the positional count
#             instead of producing a zero pool.
#
# Every live call below is separated from the next by `del(.plan_cache)`, the shell-observable
# proxy for orchestrate-cycle-postflight.sh's unconditional cache clear: in the real drain loop
# a completion's postflight always runs before the re-admit call it triggers, so the re-admit
# call never replays the wave call's cached plan.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 54: shared pool width is the registered batch, never one call's positional count"

g54_clear_plan_cache() {
  # Usage: g54_clear_plan_cache <mt_state_file>   (postflight proxy; see the group header)
  jq 'del(.plan_cache)' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# Stub orchestrate-build-dispatch.sh and update-task-status.sh (Group 4/5's own convention for a
# LIVE fixture), so this group's verdicts never depend on whichever collaborator an earlier
# group happened to leave installed; the real ones are restored in the teardown below.
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/g54-fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<EOF
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5401, "project_name": "g54_wave_a", "task_type": "general", "status": "implementing", "description": "Group 54: wave member, in flight during the narrowed call", "dependencies": [], "file_scope": ["scope/g54_5401"]},
    {"project_number": 5402, "project_name": "g54_wave_b", "task_type": "general", "status": "implementing", "description": "Group 54: wave member, in flight during the narrowed call", "dependencies": [], "file_scope": ["scope/g54_5402"]},
    {"project_number": 5403, "project_name": "g54_readmit", "task_type": "general", "status": "implementing", "description": "Group 54: the one candidate the narrowed re-admit call names positionally", "dependencies": [], "file_scope": ["scope/g54_5403"]},
    {"project_number": 5404, "project_name": "g54_stray", "task_type": "general", "status": "implementing", "description": "Group 54 Case D: never registered in the session's batch", "dependencies": [], "file_scope": ["scope/g54_5404"]}
  ]
}
EOF
reset_lock_dirs
g54a_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g54a.json"
rm -f "$g54a_mt"

# ── Case A: full-width opening call, then a 1-positional re-admit call. ──────────────────────
run_sut --session g54a -- 5401 5402 5403
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jq -r '.batch_cycle_budget' "$g54a_mt" 2>/dev/null)" = "15" ] && \
   [ "$(jq -c '.task_numbers' "$g54a_mt" 2>/dev/null)" = "[5401,5402,5403]" ]; then
  common_test_pass "Group 54 Case A: a full-width 3-candidate call opens the pool at 15 and registers the batch as .task_numbers"
else
  common_test_fail "Group 54 Case A: expected exit 0, batch_cycle_budget=15, task_numbers=[5401,5402,5403]; got exit $LAST_EXIT, budget=$(jq -r '.batch_cycle_budget' "$g54a_mt" 2>/dev/null), task_numbers=$(jq -c '.task_numbers' "$g54a_mt" 2>/dev/null) ($LAST_STDERR)"
fi
g54_clear_plan_cache "$g54a_mt"
run_sut --session g54a --in-flight-tasks "5401,5402" -- 5403  # task-ref-ok: command-usage example, category 3 (flag takes a number)
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jq -r '.batch_cycle_budget' "$g54a_mt" 2>/dev/null)" = "15" ]; then
  common_test_pass "Group 54 Case A: a narrowed call (1 positional, 2 via --in-flight-tasks) leaves batch_cycle_budget at the full batch width (15, not 5)"
else
  common_test_fail "Group 54 Case A: a narrowed call SHRANK the shared pool -- expected batch_cycle_budget=15, got $(jq -r '.batch_cycle_budget' "$g54a_mt" 2>/dev/null) (exit $LAST_EXIT; the pool must be sized from the persisted .task_numbers, never from this call's positional count)"
fi
if [ "$(jq -c '.task_numbers' "$g54a_mt" 2>/dev/null)" = "[5401,5402,5403]" ]; then
  common_test_pass "Group 54 Case A: the narrowed call leaves the registered batch (.task_numbers) untouched"
else
  common_test_fail "Group 54 Case A: the narrowed call rewrote .task_numbers (got: $(jq -c '.task_numbers' "$g54a_mt" 2>/dev/null))"
fi
if ! echo "$LAST_STDERR" | grep -q "not in this session's registered batch"; then
  common_test_pass "Group 54 Case A: an in-batch narrowed call emits no out-of-batch warning"
else
  common_test_fail "Group 54 Case A: an in-batch narrowed call emitted a spurious out-of-batch warning ($LAST_STDERR)"
fi

# ── Case B: the same narrowed call under --hard re-derives the pool from the CURRENT effort
# mode at full width (3 x 13), proving the write is unconditional as well as full-width. ──────
g54_clear_plan_cache "$g54a_mt"
run_sut --session g54a --hard --in-flight-tasks "5401,5402" -- 5403  # task-ref-ok: command-usage example, category 3 (flag takes a number)
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jq -r '.batch_cycle_budget' "$g54a_mt" 2>/dev/null)" = "39" ]; then
  common_test_pass "Group 54 Case B: the narrowed call under --hard yields batch_cycle_budget=39 (3 registered x 13) -- full width AND a fresh effort-mode re-derivation"
else
  common_test_fail "Group 54 Case B: expected batch_cycle_budget=39 under --hard, got $(jq -r '.batch_cycle_budget' "$g54a_mt" 2>/dev/null) (exit $LAST_EXIT; 13 means the width narrowed, 15 means the write froze the effort mode)"
fi

# ── Case D: an out-of-batch number is announced and never widens the pool. Run against the
# same session (registered batch [5401,5402,5403]) in base mode. ──────────────────────────────
g54_clear_plan_cache "$g54a_mt"
run_sut --session g54a -- 5401 5404
if echo "$LAST_STDERR" | grep -q "WARNING: task(s) #5404 not in this session's registered batch"; then
  common_test_pass "Group 54 Case D: a positional number outside the registered batch draws a stderr WARNING naming it"
else
  common_test_fail "Group 54 Case D: expected an out-of-batch WARNING naming #5404 on stderr, got: $LAST_STDERR"
fi
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jq -r '.batch_cycle_budget' "$g54a_mt" 2>/dev/null)" = "15" ] && \
   [ "$(jq -c '.task_numbers' "$g54a_mt" 2>/dev/null)" = "[5401,5402,5403]" ]; then
  common_test_pass "Group 54 Case D: the warning is non-fatal and the pool stays at the registered width (15); the batch is not re-registered"
else
  common_test_fail "Group 54 Case D: expected exit 0, batch_cycle_budget=15, task_numbers=[5401,5402,5403]; got exit $LAST_EXIT, budget=$(jq -r '.batch_cycle_budget' "$g54a_mt" 2>/dev/null), task_numbers=$(jq -c '.task_numbers' "$g54a_mt" 2>/dev/null)"
fi
g54_clear_plan_cache "$g54a_mt"
run_sut --session g54a --in-flight-tasks "5402,5404" -- 5403  # task-ref-ok: command-usage example, category 3 (flag takes a number)
if echo "$LAST_STDERR" | grep -q "WARNING: task(s) #5404 not in this session's registered batch" && \
   [ "$(jq -r '.batch_cycle_budget' "$g54a_mt" 2>/dev/null)" = "15" ]; then
  common_test_pass "Group 54 Case D: an --in-flight-tasks number outside the registered batch draws the same WARNING and leaves the pool at 15"
else
  common_test_fail "Group 54 Case D: expected the out-of-batch WARNING for an --in-flight-tasks stray and batch_cycle_budget=15; got budget=$(jq -r '.batch_cycle_budget' "$g54a_mt" 2>/dev/null), stderr: $LAST_STDERR"
fi

# ── Case C: the measured failure shape. A 3-candidate batch whose third member waits on the
# first; the wave call dispatches two, the first completes, and batch-wide spend stands at 6 --
# above ONE candidate's contribution (5), well inside the pool (15). The re-admit call names the
# third candidate alone with its still-in-flight sibling in --in-flight-tasks. It must dispatch,
# not be MAX_CYCLES-blocked at "6/5". ───────────────────────────────────────────────────────────
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5411, "project_name": "g54c_first", "task_type": "general", "status": "implementing", "description": "Group 54 Case C: completes before the re-admit call", "dependencies": [], "file_scope": ["scope/g54c_5411"]},
    {"project_number": 5412, "project_name": "g54c_inflight", "task_type": "general", "status": "implementing", "description": "Group 54 Case C: still in flight during the re-admit call", "dependencies": [], "file_scope": ["scope/g54c_5412"]},
    {"project_number": 5413, "project_name": "g54c_dependent", "task_type": "general", "status": "implementing", "description": "Group 54 Case C: waits on #5411, re-admitted once it completes", "dependencies": [5411], "file_scope": ["scope/g54c_5413"]}
  ]
}
EOF
reset_lock_dirs
g54c_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g54c.json"
rm -f "$g54c_mt"
run_sut --session g54c -- 5411 5412 5413
if [ "$(jqf '.dispatch | map(.task) | sort | tojson')" = "[5411,5412]" ] && \
   [ "$(jq -r '.batch_cycle_budget' "$g54c_mt" 2>/dev/null)" = "15" ]; then
  common_test_pass "Group 54 Case C (setup): the wave call dispatches #5411 and #5412, holds #5413 behind its predecessor, and opens the pool at 15"
else
  common_test_fail "Group 54 Case C (setup): expected dispatch [5411,5412] and batch_cycle_budget=15; got dispatch $(jqf '.dispatch | map(.task) | sort | tojson'), budget $(jq -r '.batch_cycle_budget' "$g54c_mt" 2>/dev/null) (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi
# #5411 completes (state.json), its postflight clears the plan cache, and batch-wide spend is 6.
jq '(.active_projects[] | select(.project_number == 5411) | .status) = "completed"' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"
jq 'del(.plan_cache) | .cycle_counts = {"5411": 3, "5412": 3} | .completed_tasks = [5411]' \
  "$g54c_mt" > "$g54c_mt.tmp" && mv "$g54c_mt.tmp" "$g54c_mt"
run_sut --session g54c --in-flight-tasks "5412" -- 5413  # task-ref-ok: command-usage example, category 3 (flag takes a number)
if [ "$(jqf '[.blocked[]? | select(.reason | test("MAX_CYCLES"))] | length')" = "0" ] && \
   [ "$(jqf '.stop')" = "null" ]; then
  common_test_pass "Group 54 Case C: with 6 cycles spent batch-wide, the re-admitted candidate is NOT MAX_CYCLES-blocked and the run does not stop (pool is 15, not 5)"
else
  common_test_fail "Group 54 Case C: the re-admit call hit the budget gate against a narrowed pool (blocked: $(jqf '.blocked | tojson'), stop: $(jqf '.stop | tojson'))"
fi
if [ "$(jqf '.dispatch | map(select(.task == 5413)) | length')" = "1" ]; then
  common_test_pass "Group 54 Case C: the re-admitted candidate #5413 dispatches"
else
  common_test_fail "Group 54 Case C: #5413 did not dispatch on the re-admit call (stdout: $LAST_STDOUT stderr: $LAST_STDERR)"
fi
if [ "$(jq -r '.batch_cycle_budget' "$g54c_mt" 2>/dev/null)" = "15" ]; then
  common_test_pass "Group 54 Case C: batch_cycle_budget is still 15 after the re-admit call"
else
  common_test_fail "Group 54 Case C: batch_cycle_budget is $(jq -r '.batch_cycle_budget' "$g54c_mt" 2>/dev/null) after the re-admit call, expected 15"
fi

# ── Case E: an empty persisted .task_numbers is never a zero pool. ───────────────────────────
reset_lock_dirs
g54e_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g54e.json"
jq -n '{task_numbers: []}' > "$g54e_mt"
run_sut --session g54e -- 5412
if [ "$LAST_EXIT" -eq 0 ] && [ "$(jq -r '.batch_cycle_budget' "$g54e_mt" 2>/dev/null)" = "5" ] && \
   echo "$LAST_STDERR" | grep -q "persisted .task_numbers in the multi-state file is empty or unreadable"; then
  common_test_pass "Group 54 Case E: an empty persisted .task_numbers sizes the pool from the positional count (5) with a loud WARNING, never zero"
else
  common_test_fail "Group 54 Case E: expected exit 0, batch_cycle_budget=5 and the empty-.task_numbers WARNING; got exit $LAST_EXIT, budget=$(jq -r '.batch_cycle_budget' "$g54e_mt" 2>/dev/null), stderr: $LAST_STDERR"
fi

jq '.active_projects |= map(select(.project_number < 5401 or .project_number > 5413))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 55: --sibling-cloud-targets flag composition (build_sibling_cloud_targets helper).
# Mirrors Group 25's own convention exactly: orchestrate-build-dispatch.sh is stubbed to echo its
# argv, so assertions inspect the exact --sibling-cloud-targets JSON string the SUT builds and
# passes, rather than a rendered dispatch file (that half -- the <solver-cloud-context> advisory
# render -- is Group 31 of test-orchestrate-build-dispatch.sh's job, not this suite's).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 55: --sibling-cloud-targets flag composition (multi-task with a declaring sibling, single-task regression, sibling declaring none)"

G55_ARGV_LOG="$WORKDIR/g55-build-dispatch-argv.log"
: > "$G55_ARGV_LOG"
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$G55_ARGV_LOG"
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

# Case A: a multi-task cycle where #5502 declares a cloud offload target and #5501 declares
# none. #5501 (the non-declaring task) must receive --sibling-cloud-targets naming #5502's own
# target; #5502 (the declaring task) must NOT receive it back for its own declaration (the
# helper excludes self -- it collects only OTHER tasks' declared targets).
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5501, "project_name": "g55_no_declare", "task_type": "general", "status": "planned", "description": "declares no cloud offload target", "dependencies": [], "file_scope": ["fixture/g55-path-a.txt"]},
    {"project_number": 5502, "project_name": "g55_declares", "task_type": "general", "status": "planned", "description": "declares a cloud offload target", "dependencies": [], "file_scope": ["fixture/g55-path-b.txt"]}
  ]
}
EOF
reset_lock_dirs
mkdir -p "$WORKDIR/specs/5502_g55_declares/plans"
cat > "$WORKDIR/specs/5502_g55_declares/plans/01_plan.md" <<'EOF'
### Phase 1: Example [NOT STARTED]

**Cloud Offload Target**:
- `sapience-hackathon | LogosAgentSystems | ControlsReach`

**Verification**:
- ok
EOF
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g55a.json"
run_sut --session g55a -- 5501 5502
g55a_5501_argv=$(grep '^5501 implement' "$G55_ARGV_LOG" || true)
g55a_5502_argv=$(grep '^5502 implement' "$G55_ARGV_LOG" || true)
if echo "$g55a_5501_argv" | grep -q -- "--sibling-cloud-targets" && \
   echo "$g55a_5501_argv" | grep -q '"task_number":5502' && \
   echo "$g55a_5501_argv" | grep -q '"repo":"sapience-hackathon"' && \
   echo "$g55a_5501_argv" | grep -q '"target":"ControlsReach"'; then
  common_test_pass "Group 55 Case A: #5501 (non-declaring) receives --sibling-cloud-targets naming #5502's declared target"
else
  common_test_fail "Group 55 Case A: #5501 missing or malformed --sibling-cloud-targets (argv: '$g55a_5501_argv')"
fi
if ! echo "$g55a_5502_argv" | grep -q -- "--sibling-cloud-targets"; then
  common_test_pass "Group 55 Case A: #5502 (declaring task) does NOT receive --sibling-cloud-targets for its own declaration"
else
  common_test_fail "Group 55 Case A: #5502 unexpectedly received --sibling-cloud-targets (argv: '$g55a_5502_argv')"
fi

# Case B (regression guard): a single-task cycle (same state.json, but only #5502 named on the
# command line) never receives --sibling-cloud-targets -- no siblings are scheduled this cycle,
# regardless of what #5502's own plan declares.
reset_lock_dirs
: > "$G55_ARGV_LOG"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g55b.json"
run_sut --session g55b -- 5502
g55b_argv=$(grep '^5502 implement' "$G55_ARGV_LOG" || true)
if [ -n "$g55b_argv" ] && ! echo "$g55b_argv" | grep -q -- "--sibling-cloud-targets"; then
  common_test_pass "Group 55 Case B: a single-task cycle never receives --sibling-cloud-targets (no siblings scheduled)"
else
  common_test_fail "Group 55 Case B: expected no --sibling-cloud-targets in a single-task cycle (argv: '$g55b_argv')"
fi

# Case C: a multi-task cycle where NEITHER sibling declares a cloud offload target anywhere --
# neither task receives the flag.
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5501, "project_name": "g55_no_declare", "task_type": "general", "status": "planned", "description": "declares no cloud offload target", "dependencies": [], "file_scope": ["fixture/g55-path-a.txt"]},
    {"project_number": 5503, "project_name": "g55_no_declare_2", "task_type": "general", "status": "planned", "description": "also declares no cloud offload target", "dependencies": [], "file_scope": ["fixture/g55-path-c.txt"]}
  ]
}
EOF
reset_lock_dirs
: > "$G55_ARGV_LOG"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g55c.json"
run_sut --session g55c -- 5501 5503
g55c_5501_argv=$(grep '^5501 implement' "$G55_ARGV_LOG" || true)
g55c_5503_argv=$(grep '^5503 implement' "$G55_ARGV_LOG" || true)
if [ -n "$g55c_5501_argv" ] && [ -n "$g55c_5503_argv" ] && \
   ! echo "$g55c_5501_argv" | grep -q -- "--sibling-cloud-targets" && \
   ! echo "$g55c_5503_argv" | grep -q -- "--sibling-cloud-targets"; then
  common_test_pass "Group 55 Case C: neither task receives --sibling-cloud-targets when no sibling declares one"
else
  common_test_fail "Group 55 Case C: expected no --sibling-cloud-targets for either task (5501: '$g55c_5501_argv', 5503: '$g55c_5503_argv')"
fi

jq '.active_projects |= map(select(.project_number < 5501 or .project_number > 5503))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"
cp "$CORE_DIR/orchestrate-build-dispatch.sh" "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 56: a solo-batch (single-candidate) non-discharged `blocked` task with an empty
# dependencies[] array must surface its own blocked reason in blocked[] on the FIRST cycle, and
# must never reach a convergence_guard stop for this case -- the end-to-end regression for the
# defect this suite's own originating fix converges (orchestrate-triage-classify.sh's
# empty-dependencies row now returns needs_human unconditionally, so this candidate's own
# `continue` lands in the `needs_human)` case arm, which pushes an out_blocked_rows entry, rather
# than the `skip)` arm it used to land in under `mt`, which silently dropped it). Exercised
# through the REAL (non-stubbed) orchestrate-triage-classify.sh, as a lone batch target so
# out_dispatch_rows is empty and eligible_tasks is non-empty -- the exact PROGRESS-class-miss
# shape convergence_guard_evaluate's Class 4 (IDLE) falls through to; what this fixture pins is
# that the FIRST such call still reports .stop == null (the idle tally's first increment, 1 of
# CONVERGENCE_IDLE_LIMIT=3, never trips the stop on cycle one) while the blocked[] row is already
# visible -- never silence followed by three blind cycles and an unattributed convergence_guard
# halt.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 56: solo blocked/empty-deps candidate surfaces blocked[] on the first cycle, never convergence_guard"

cp "$CORE_DIR/orchestrate-triage-classify.sh" "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"

write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5601, "project_name": "g56_blocked_no_deps", "task_type": "general", "status": "blocked", "description": "solo-batch non-discharged blocked, empty dependencies[], first-cycle regression", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g56_sess.json"
run_sut --session g56_sess --dry-run -- 5601

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 56: SUT exits 0"
else
  common_test_fail "Group 56: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

if [ "$(jqf '.dispatch | length')" = "0" ]; then
  common_test_pass "Group 56: nothing dispatched for the lone blocked candidate"
else
  common_test_fail "Group 56: expected empty dispatch[], got: $(jqf '.dispatch')"
fi

if [ "$(jqf '.blocked | map(select(.task == 5601)) | length')" = "1" ]; then
  common_test_pass "Group 56: solo blocked/empty-deps candidate #5601 surfaces in blocked[] on the FIRST call (not after three silent cycles)"
else
  common_test_fail "Group 56: expected candidate #5601 in blocked[] on the first call, got: $(jqf '.blocked')"
fi

g56_reason=$(jqf '.blocked | map(select(.task == 5601)) | .[0].reason // ""')
if [[ "$g56_reason" == *"likely externally or manually blocked"* ]]; then
  common_test_pass "Group 56: blocked[] reason names 'likely externally or manually blocked' (the live classifier's own reason text, carried through unchanged)"
else
  common_test_fail "Group 56: blocked[] reason missing the expected text (got: '$g56_reason')"
fi

if [ "$(jqf '.stop')" = "null" ]; then
  common_test_pass "Group 56: the first cycle's own verdict is NOT convergence_guard (stop is null)"
else
  common_test_fail "Group 56: expected stop == null on the first cycle, got: $(jqf '.stop')"
fi

jq '.active_projects |= map(select(.project_number != 5601))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g56_sess.json"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 57: one-acceptance hold admission -- the hold) triage arm pushes exactly one
# pending_ask_user[] entry (alongside the existing blocked[] row, never instead of it), never a
# duplicate on a second cycle; a forced task reaches no hold arm at all (so no entry is pushed
# for it); and the next cycle's UNMODIFIED force_phases_remaining consumption logic pops a
# phase seeded by an external writer exactly as it would a CLI-seeded one (the same consumption
# path orchestrate-admit-held-task.sh's own write relies on, exercised here without that script
# itself -- this suite is cycle-plan.sh's own consumption contract, that script's own suite
# covers its write contract).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 57: one-acceptance hold admission -- pending_ask_user push, dedup, forced bypass, consumption"
# Group 55 (immediately above) stubbed update-task-status.sh to a bare "exit 0" no-op and never
# restored it -- but this group's needs_human sub-case (below) needs the REAL script's own
# postflight:blocked --blocked-cause-kind write path. Restore the real copy before anything else
# in this group runs.
cp "$CORE_DIR/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.sh"
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

g57_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g57_sess.json"
rm -f "$g57_mt_state"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5701, "project_name": "g57_held", "task_type": "general", "status": "hold", "hold_reason": "awaiting operator review", "held_at": "2026-01-01", "prior_status": "implementing", "description": "a held candidate for the one-acceptance admission path", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs

# --- Cycle 1 (LIVE, no --dry-run): the hold arm pushes exactly one pending_ask_user[] entry,
# alongside the pre-existing blocked[] row. ---
run_sut --session g57_sess -- 5701
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Group 57: cycle 1 SUT exits 0"
else
  common_test_fail "Group 57: cycle 1 SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if [ "$(jqf '.blocked | map(select(.task == 5701)) | length')" = "1" ]; then
  common_test_pass "Group 57: the blocked[] row is still pushed alongside the ask entry, never replaced"
else
  common_test_fail "Group 57: expected candidate #5701 in blocked[], got: $(jqf '.blocked')"
fi
if [ -f "$g57_mt_state" ]; then
  g57_pending_len=$(jq -r '[.pending_ask_user[]? | select(.task == 5701)] | length' "$g57_mt_state" 2>/dev/null)
  if [ "$g57_pending_len" = "1" ]; then
    common_test_pass "Group 57: exactly one pending_ask_user[] entry is pushed for candidate #5701"
  else
    common_test_fail "Group 57: expected exactly one pending_ask_user[] entry, got $g57_pending_len (file: $(cat "$g57_mt_state"))"
  fi
  g57_decision=$(jq -c '[.pending_ask_user[]? | select(.task == 5701)][0].decision // {}' "$g57_mt_state" 2>/dev/null)
  if echo "$g57_decision" | grep -q "awaiting operator review" && \
     [ "$(echo "$g57_decision" | jq -r '.options | length')" = "2" ] && \
     [ "$(echo "$g57_decision" | jq -r '.recommended')" = "Keep held" ] && \
     [ "$(echo "$g57_decision" | jq -r '.phase')" = "implement" ]; then
    common_test_pass "Group 57: the decision names the hold_reason, carries two options, recommends 'Keep held', and derives phase 'implement' from prior_status='implementing'"
  else
    common_test_fail "Group 57: unexpected decision shape: $g57_decision"
  fi
else
  common_test_fail "Group 57: multi-task state file was not created at $g57_mt_state"
fi

# --- Cycle 2 (LIVE, same session): the task is still held and unforced -- NO duplicate entry. ---
reset_lock_dirs
run_sut --session g57_sess -- 5701
g57_pending_len_2=$(jq -r '[.pending_ask_user[]? | select(.task == 5701)] | length' "$g57_mt_state" 2>/dev/null)
if [ "$g57_pending_len_2" = "1" ]; then
  common_test_pass "Group 57: a second cycle does NOT push a duplicate pending_ask_user[] entry"
else
  common_test_fail "Group 57: expected the entry count to stay 1 after a second cycle, got $g57_pending_len_2"
fi

# --- Durable charge-site write (docs/architecture/task-status-model.md): a needs_human
# classification (a different candidate, via the REAL triage classifier, LIVE -- not dry-run,
# since the durable write is gated on dry_run != true) additionally writes status=blocked + a
# structured cause (kind=needs_human) to specs/state.json, not only into the ephemeral
# failed_tasks[] array. update-task-status.sh is still the REAL, unstubbed copy at this point
# in the file (restored ahead of Group 56, never re-stubbed before this point). ---
g57d_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g57d_sess.json"
rm -f "$g57d_mt_state"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5704, "project_name": "g57d_needs_human", "task_type": "general", "status": "blocked", "description": "solo-batch non-discharged blocked, empty dependencies[] -- routes to needs_human via the real classifier", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
run_sut --session g57d_sess -- 5704
if [ "$(jqf '.blocked | map(select(.task == 5704)) | length')" = "1" ]; then
  common_test_pass "Group 57: candidate #5704 (needs_human) surfaces in blocked[] on the live call"
else
  common_test_fail "Group 57: expected candidate #5704 in blocked[], got: $(jqf '.blocked')"
fi
if jq -e '.active_projects[] | select(.project_number == 5704) | .status == "blocked" and .blocked_cause.kind == "needs_human" and (.blocked_cause.detail | length > 0)' \
    "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Group 57: the needs_human classification durably writes status=blocked with blocked_cause.kind=needs_human"
else
  common_test_fail "Group 57: expected a durable blocked_cause.kind=needs_human write, got: $(jq -c '.active_projects[] | select(.project_number == 5704)' "$STATE_FILE")"
fi
rm -f "$g57d_mt_state"
jq '.active_projects |= map(select(.project_number != 5704))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# --- The re-derived-every-cycle "dependency" cause (a DIFFERENT, pre-existing failed_tasks
# charge site -- Phase 6's own domain, not one of Phase 5's four durable causes) must NEVER
# produce a durable blocked_cause write: it is recomputed fresh from the live dependency graph
# every cycle and would otherwise go stale the instant the blocking predecessor completes. ---
g57e_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g57e_sess.json"
rm -f "$g57e_mt_state"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5705, "project_name": "g57e_pred", "task_type": "general", "status": "abandoned", "description": "a predecessor at a non-completed terminal status", "dependencies": [], "file_scope": []},
    {"project_number": 5706, "project_name": "g57e_dependent", "task_type": "general", "status": "not_started", "description": "depends on a permanently-failed predecessor", "dependencies": [5705], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
run_sut --session g57e_sess -- 5706
if jq -e '.failed_tasks | index(5706)' "$g57e_mt_state" >/dev/null 2>&1; then
  common_test_pass "Group 57: the dependency cause still charges the ephemeral failed_tasks[] array as before"
else
  common_test_fail "Group 57: expected 5706 charged into the ephemeral failed_tasks[], got: $(jq -c '.failed_tasks' "$g57e_mt_state" 2>/dev/null)"
fi
if jq -e '.active_projects[] | select(.project_number == 5706) | has("blocked_cause") | not' "$STATE_FILE" >/dev/null 2>&1; then
  common_test_pass "Group 57: the dependency cause writes NO durable blocked_cause (re-derived every cycle, never durable)"
else
  common_test_fail "Group 57: unexpected durable blocked_cause write for the dependency cause: $(jq -c '.active_projects[] | select(.project_number == 5706)' "$STATE_FILE")"
fi
rm -f "$g57e_mt_state"
jq '.active_projects |= map(select(.project_number | IN(5705, 5706) | not))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# --- A malformed cause is refused by the validator (test-validate-state.sh's own Check 16
# fixtures cover the orphaned/off-enum-kind/empty-detail cases directly; this is a pointer, not
# a duplicate -- validate-state.sh is a separate script with its own dedicated suite). ---

# --- A forced task reaches no hold arm at all: no pending_ask_user entry is pushed for it. ---
g57b_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g57b_sess.json"
rm -f "$g57b_mt_state"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5702, "project_name": "g57b_forced_held", "task_type": "general", "status": "hold", "hold_reason": "r", "held_at": "2026-01-01", "prior_status": "planned", "description": "held but forced this run", "dependencies": [], "file_scope": []}
  ]
}
EOF
mkdir -p "$WORKDIR/specs/5702_g57b_forced_held/plans"
echo "# plan" > "$WORKDIR/specs/5702_g57b_forced_held/plans/01_plan.md"
reset_lock_dirs
# --dry-run, matching Group 33b's identical precedent for "a forced held candidate dispatches" --
# never reaches orchestrate-build-dispatch.sh/update-task-status.sh by construction, so no stub
# is needed for this sub-case.
run_sut --session g57b_sess --dry-run --force-phases implement -- 5702
if [ "$(jqf '.dispatch | map(select(.task == 5702)) | length')" = "1" ]; then
  common_test_pass "Group 57: a forced held candidate dispatches (bypasses the hold arm entirely)"
else
  common_test_fail "Group 57: expected candidate #5702 to dispatch under --force-phases, got: $LAST_STDOUT"
fi
if [ ! -f "$g57b_mt_state" ] || [ "$(jq -r '.pending_ask_user // [] | length' "$g57b_mt_state" 2>/dev/null)" = "0" ]; then
  common_test_pass "Group 57: no pending_ask_user[] entry is pushed for a task forced this run"
else
  common_test_fail "Group 57: unexpected pending_ask_user[] entry for a forced task: $(cat "$g57b_mt_state" 2>/dev/null)"
fi

# --- Consumption: a force_phases_remaining queue seeded by an EXTERNAL writer (simulating
# orchestrate-admit-held-task.sh's own write, exercised independently by that script's own
# suite) is consumed by the SAME unmodified logic a CLI --force-phases seed would be. This is a
# LIVE (non-dry-run) call -- Group 56 restored the REAL orchestrate-build-dispatch.sh ahead of
# this group, so re-install the Group 4/5 fixture stub (dispatch succeeds without any real
# compose-time side effect) before dispatch is actually reached here. ---
g57c_argv_log="$WORKDIR/g57c-build-dispatch-argv.log"
: > "$g57c_argv_log"
cat > "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$g57c_argv_log"
proj_num="\$1"; phase="\$2"; shift 2
seq=""
while [ "\$#" -gt 0 ]; do
  case "\$1" in
    --seq) seq="\$2"; shift 2 ;;
    *) shift ;;
  esac
done
dispatch_dir="$WORKDIR/fake-dispatch-g57c"
mkdir -p "\$dispatch_dir"
dispatch_file="\$dispatch_dir/\${proj_num}-\${phase}.md"
{ echo "## Identity"; echo ""; echo "- dispatch_seq: \${seq}"; } > "\$dispatch_file"
jq -n -c --arg f "\$dispatch_file" '{dispatch_file: \$f, model: ""}'
EOF
chmod +x "$WORKDIR/.claude/scripts/orchestrate-build-dispatch.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"

g57c_mt_state="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g57c_sess.json"
rm -f "$g57c_mt_state"
jq -n '{force_phases_remaining: {"5703": ["implement"]}}' > "$g57c_mt_state"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5703, "project_name": "g57c_consumption", "task_type": "general", "status": "hold", "hold_reason": "r", "held_at": "2026-01-01", "prior_status": "implementing", "description": "externally admitted for one dispatch", "dependencies": [], "file_scope": []}
  ]
}
EOF
mkdir -p "$WORKDIR/specs/5703_g57c_consumption/plans"
echo "# plan" > "$WORKDIR/specs/5703_g57c_consumption/plans/01_plan.md"
reset_lock_dirs
run_sut --session g57c_sess -- 5703
if [ "$(jqf '.dispatch | map(select(.task == 5703)) | length')" = "1" ] && \
   [ "$(jqf '.dispatch | map(select(.task == 5703)) | .[0].phase')" = "implement" ]; then
  common_test_pass "Group 57: an externally-seeded force_phases_remaining entry is consumed exactly as a CLI-seeded one would be, dispatching to 'implement' despite status=='hold'"
else
  common_test_fail "Group 57: expected candidate #5703 to dispatch to implement from the externally-seeded queue, got: $LAST_STDOUT"
fi
if [ "$(jq -r '.force_phases_remaining["5703"] // [] | length' "$g57c_mt_state" 2>/dev/null)" = "0" ]; then
  common_test_pass "Group 57: the consumed phase is popped from force_phases_remaining (queue now empty)"
else
  common_test_fail "Group 57: expected force_phases_remaining[5703] to be popped to empty, got: $(jq -c '.force_phases_remaining' "$g57c_mt_state")"
fi

jq '.active_projects |= map(select(.project_number | IN(5701, 5702, 5703) | not))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"
rm -f "$g57_mt_state" "$g57b_mt_state" "$g57c_mt_state"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 58: EXTERNAL-PREREQ-NO-EFFECT -- the advisory `external_prerequisites` field
# (context/schemas/state-schema.json) is never read by this script. Compares the --dry-run
# composed JSON for a single candidate, once without the field and once with it declared, and
# asserts they are byte-identical. Under --dry-run, `model`/`dispatch_file` are `null` on every
# row (nothing is built) and nothing is persisted, so the composed JSON is fully determined by
# state.json plus the fixed --session value -- no run-specific timestamp/seq normalization is
# needed here, unlike cycle_plan_dispatch_hash()'s own dispatch-FILE comparison elsewhere in the
# main script, which strips dispatch_seq/dispatch_start_ts lines for exactly that reason.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 58: external_prerequisites has no effect on the --dry-run dispatch plan"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 5801, "project_name": "g58_candidate", "task_type": "general", "status": "not_started", "description": "external_prerequisites no-effect check", "dependencies": [], "file_scope": []}
  ]
}
EOF
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g58_sess.json"
rm -rf "$WORKDIR/specs/5801_g58_candidate"
run_sut --session g58_sess --dry-run --no-plan-cache -- 5801
g58_rc_before=$LAST_EXIT
g58_out_before="$LAST_STDOUT"

jq '(.active_projects[] | select(.project_number == 5801) | .external_prerequisites) =
      [{"repo":"sapience-hackathon","anchor":"offload-transport-proof","note":"waiting on the real-control proof there"}]' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"
reset_lock_dirs
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-g58_sess.json"
rm -rf "$WORKDIR/specs/5801_g58_candidate"
run_sut --session g58_sess --dry-run --no-plan-cache -- 5801
g58_rc_after=$LAST_EXIT
g58_out_after="$LAST_STDOUT"

if [ "$g58_rc_before" -eq "$g58_rc_after" ] && [ "$g58_out_before" = "$g58_out_after" ]; then
  common_test_pass "Group 58: the --dry-run composed JSON is byte-identical with and without a declared external_prerequisites entry, same exit status"
else
  common_test_fail "Group 58: --dry-run output differs (rc before=$g58_rc_before after=$g58_rc_after) -- before: $g58_out_before -- after: $g58_out_after"
fi

jq '.active_projects |= map(select(.project_number != 5801))' \
  "$STATE_FILE" > "${STATE_FILE}.tmp" && mv "${STATE_FILE}.tmp" "$STATE_FILE"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
echo ""
echo "Results: $PASSED passed, $FAILED failed"
if [ "$FAILED" -eq 0 ]; then
  exit 0
else
  exit 1
fi

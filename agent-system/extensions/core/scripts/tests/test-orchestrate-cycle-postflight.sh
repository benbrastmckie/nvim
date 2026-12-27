#!/usr/bin/env bash
# test-orchestrate-cycle-postflight.sh - Fixture suite for orchestrate-cycle-postflight.sh,
# covering the five acceptance conditions and three invariants named by this task's own dispatch
# ACCEPTANCE line, modelled on the two live incidents (a still-live predecessor's late write, and
# a git-restored predecessor artifact) plus the spurious-defect case D1 exists to close.
#
# Structural model: test-orchestrate-cycle-plan.sh's sandbox shape (copy real collaborator
# scripts into a synthetic $WORKDIR/.claude/scripts/ tree so deploy-root-guard.sh's `*/.claude`
# parent-directory check passes and every sibling script's own SCRIPT_DIR-anchored resolution
# lands inside the fixture, never the real repo). Every real collaborator this script calls is
# copied in unmodified -- skill-base.sh, orchestrate-recover-outcome.sh, system-defect-record.sh,
# state-write.sh, update-task-status.sh, git-commit-scoped.sh, task-lock.sh, generate-todo.sh --
# so this suite exercises the real call graph, not a stubbed approximation of it.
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

SUT_SRC="$CORE_DIR/orchestrate-cycle-postflight.sh"
require_file "$SUT_SRC"
# Source-store byte-identity invariant: this checksum is re-captured at the very end of the
# suite and compared, so any future edit that reintroduces a write to the real source-store
# file (rather than the sandbox copy under test) fails this suite loudly instead of relying on
# an external observer noticing a concurrency window.
SUT_SRC_CHECKSUM_BEFORE="$(sha256sum "$SUT_SRC" | awk '{print $1}')"
for f in orchestrate-cycle-postflight.sh orchestrate-recover-outcome.sh task-lock.sh \
         dispatch-strand-probe.sh \
         orchestrate-churn.sh orchestrate-loop-guard-init.sh \
         deploy-root-guard.sh command-route-agent.sh skill-base.sh system-defect-record.sh \
         state-write.sh generate-todo.sh generate-task-order.sh update-task-status.sh \
         git-commit-scoped.sh check-staged-citations.sh issue-record.sh task-landing-verify.sh \
         events-append.sh validate-return-meta.sh run-task-observers.sh \
         validate-handoff.sh; do
  require_file "$CORE_DIR/$f"
done
for f in common.sh file-scope-overlap.sh continuation-pointer-lib.sh manifest-routing-lib.sh \
         phase-heading-patterns.sh status-vocabulary.sh task-lookup-lib.sh deploy-freshness-lib.sh \
         derived-artifact-probe-lib.sh engine-written-state-paths-lib.sh \
         containment-predicate-lib.sh \
         return-meta-status-vocabulary.sh return-meta-artifacts-lib.sh specs-ignore-lib.sh \
         task-reference-patterns.sh record-version-patterns.sh scribe-prose-patterns.sh \
         dependency-liveness-lib.sh; do
  require_file "$CORE_DIR/lib/$f"
done

# Resolved once, for the "Open offload runs" fixtures further below -- deploy-tree-first, since
# the real solver-offload-runstate-lib.sh is a SIBLING extension's file, not this suite's own
# subject. A missing resolution degrades those fixtures to a skip (common_test_info), never an
# environment error for the whole suite.
REPO_ROOT_FOR_SOLVER="$(common_test_repo_root "$SCRIPT_DIR")"
# common_test_ext_root is the sanctioned alternative to a literal multi-level
# `$SCRIPT_DIR/../../../solver/...` walk, which lint-test-root-resolution.sh forbids past this
# file's own SAFE_LEVELS boundary (2, for a scripts/tests/*.sh file).
SOLVER_EXT_ROOT_FOR_POSTFLIGHT="$(common_test_ext_root "$REPO_ROOT_FOR_SOLVER")"
REAL_RUNSTATE_LIB="$(common_test_resolve_subject "solver-offload-runstate-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT_FOR_SOLVER/.claude/scripts/lib/solver-offload-runstate-lib.sh" \
  "$SOLVER_EXT_ROOT_FOR_POSTFLIGHT/solver/scripts/lib/solver-offload-runstate-lib.sh" 2>/dev/null)" || REAL_RUNSTATE_LIB=""
[ -n "$REAL_RUNSTATE_LIB" ] && common_test_declare_subject "$REAL_RUNSTATE_LIB"
OFFLOAD_PROBE_LIB_SRC="$CORE_DIR/lib/offload-run-probe-lib.sh"

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 2
fi

common_test_workdir_init

setup_sandbox() {
  rm -rf "$WORKDIR"
  mkdir -p "$WORKDIR/.claude/scripts/lib" "$WORKDIR/.claude/context/reference" "$WORKDIR/specs" "$WORKDIR/specs/.orchestration" "$WORKDIR/specs/.sessions"
  # issue-record.sh: without this copy, every RECOVERY_DECLINED fixture's adjacent
  # issue-record.sh call silently no-ops (the script is simply absent from the sandbox), and
  # the `|| echo "Note: issue recording failed (non-fatal)"` fallback swallows the failure —
  # no fixture can read or assert issues.jsonl content without this line.
  for f in orchestrate-cycle-postflight.sh orchestrate-recover-outcome.sh task-lock.sh \
           dispatch-strand-probe.sh \
           orchestrate-churn.sh orchestrate-loop-guard-init.sh \
           deploy-root-guard.sh command-route-agent.sh skill-base.sh system-defect-record.sh \
           state-write.sh generate-todo.sh generate-task-order.sh update-task-status.sh \
           git-commit-scoped.sh check-staged-citations.sh issue-record.sh task-landing-verify.sh \
           events-append.sh validate-return-meta.sh run-task-observers.sh \
           validate-handoff.sh; do
    cp "$CORE_DIR/$f" "$WORKDIR/.claude/scripts/$f"
  done
  # generate-task-order.sh is a HARD dependency of generate-todo.sh (sourced via
  # "${SCRIPT_DIR}/generate-task-order.sh --print"): omitting it here does not fail loudly --
  # generate-todo.sh degrades to a non-fatal "Warning: generate-todo.sh failed" and TODO.md is
  # left at its pre-run content, silently defeating any fixture that asserts TODO.md was actually
  # regenerated (as opposed to merely attempted).
  # return-meta-status-vocabulary.sh is a HARD dependency of orchestrate-recover-outcome.sh
  # (source-or-exit-2): omitting it here does not fail loudly -- recover-outcome silently
  # exits 2, its caller treats that as recovered=false, and fixtures fall through into an
  # unrelated branch, recording spurious defects. See plans/01_recovery-decline-attribution.md.
  # return-meta-artifacts-lib.sh is the equivalent hard dependency of validate-return-meta.sh
  # (the new return-meta schema probe's own collaborator), added for the same reason.
  # project-number-inuse.sh is a HARD dependency of state-write.sh (a plain `source` under
  # `set -e`): omitting it makes every state write exit non-zero, so a status transition silently
  # fails to persist while the dispatch verdict still reads ok.
  # specs-ignore-lib.sh is git-commit-scoped.sh's own V13 predicate library, guard-sourced
  # (`source ... 2>/dev/null`): omitting it does not fail loudly either -- it silently leaves
  # specs_ignore_lib_available empty, so an authentic gitignored-specs fixture (cases 987/987b)
  # never reaches the V13 gate at all and instead falls through to a plain `git add`, which git
  # silently skips, tripping the UNRELATED V7 staged-but-unindexed check (exit 2) instead of the
  # V13 NOTE/exit-8 path this task's own cases exist to exercise.
  for f in common.sh file-scope-overlap.sh continuation-pointer-lib.sh manifest-routing-lib.sh \
           phase-heading-patterns.sh status-vocabulary.sh task-lookup-lib.sh deploy-freshness-lib.sh \
           derived-artifact-probe-lib.sh engine-written-state-paths-lib.sh \
           containment-predicate-lib.sh \
           return-meta-status-vocabulary.sh runtime-file-patterns.sh return-meta-artifacts-lib.sh \
           project-number-inuse.sh specs-ignore-lib.sh batch-admission-lib.sh \
           commit-attribution-lib.sh route-verdict-vocabulary.sh dependency-liveness-lib.sh \
           task-reference-patterns.sh record-version-patterns.sh scribe-prose-patterns.sh; do
    cp "$CORE_DIR/lib/$f" "$WORKDIR/.claude/scripts/lib/$f"
  done
  cp "$CORE_DIR/../context/reference/orchestrator-critical-paths.json" \
     "$WORKDIR/.claude/context/reference/orchestrator-critical-paths.json" 2>/dev/null || true
  chmod +x "$WORKDIR"/.claude/scripts/*.sh
  ( cd "$WORKDIR" && git init -q && git config user.email t@t.com && git config user.name T )
}

# ─── build_deploy_stale_fixture <candidate_num>: a throwaway source-store stand-in repo plus a
# .claude-extensions.json whose recorded core `source_git_head` is one commit BEHIND the source
# repo's actual HEAD -- the same overlap+stale shape test-postflight-deploy-gate.sh's Case 1
# drives, reused here so update-task-status.sh's real PHASE 0.5 gate (not a stub) refuses the
# postflight with exit 6 inside this suite's own sandbox. Requires setup_sandbox to have already
# run. Writes .claude-extensions.json at $WORKDIR (PROJECT_ROOT, per common_repo_root's 2-levels-
# up resolution from $WORKDIR/.claude/scripts). ─────────────────────────────────────────────────
build_deploy_stale_fixture() {
  local src_repo="$WORKDIR/source-repo"
  mkdir -p "$src_repo/agent-system/extensions/core/scripts"
  ( cd "$src_repo" && git init -q && git config user.email t@t.com && git config user.name T )
  echo "v1" > "$src_repo/agent-system/extensions/core/scripts/foo.sh"
  ( cd "$src_repo" && git add agent-system/extensions/core/scripts/foo.sh && git commit -q -m initial )
  local head_v1
  head_v1="$(git -C "$src_repo" log -1 --format=%H -- agent-system/extensions/core/scripts/foo.sh)"
  cat > "$WORKDIR/.claude-extensions.json" <<EOF
{"version":"1.0.0","extensions":{"core":{"version":"1.0.0","source_dir":"${src_repo}/agent-system/extensions/core","source_git_head":"${head_v1}"}}}
EOF
  # Advance the source repo without updating the recorded head -> STALE.
  echo "v2" > "$src_repo/agent-system/extensions/core/scripts/foo.sh"
  ( cd "$src_repo" && git add agent-system/extensions/core/scripts/foo.sh && git commit -q -m v2 )
}

SUT="$WORKDIR/.claude/scripts/orchestrate-cycle-postflight.sh"
STATE_FILE="$WORKDIR/specs/state.json"

write_state() {
  # Usage: write_state <<'EOF' ... EOF
  cat > "$STATE_FILE"
}

commit_fixture() {
  ( cd "$WORKDIR" && git add specs/ .claude/ >/dev/null 2>&1 && git commit -q -m "fixture" >/dev/null 2>&1 )
}

# stub_agent_file <name>: stubs $WORKDIR/agent-system/extensions/core/agents/<name>.md so BOTH
# system-defect-record.sh's own --dispatched-agent glob and the SUT's local agent-path glob (the
# RECOVERY_DECLINED discrimination added by this task) resolve inside the sandbox rather than
# falling back to the unresolved $attributed_path (skill-orchestrate/SKILL.md). PROJECT_ROOT
# resolves to $WORKDIR (two levels up from $WORKDIR/.claude/scripts), so this path is exactly
# what both globs match.
stub_agent_file() {
  local name="$1"
  mkdir -p "$WORKDIR/agent-system/extensions/core/agents"
  cat > "$WORKDIR/agent-system/extensions/core/agents/${name}.md" <<EOF
---
name: ${name}
---
stub
EOF
}

now_ts() { date -u +%s; }

run_sut() {
  # Usage: run_sut <task_dir_relpath> [extra args...]
  local task_dir="$1"; shift
  local stdout_file stderr_file
  stdout_file="$(mktemp)"; stderr_file="$(mktemp)"
  ( cd "$WORKDIR" && bash "$SUT" "$@" --state-file specs/state.json --task-dir "$task_dir" \
      >"$stdout_file" 2>"$stderr_file" )
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

jqf() { echo "$LAST_STDOUT" | jq -r "$1" 2>/dev/null; }

# ─── Lock/session-registry fixture helpers for stranded_suspected, reused verbatim from
# test-task-lock-liveness.sh's own technique (controlled-epoch timestamps, no sleeping; $$ as
# the guaranteed-live holder pid for a fixture's own duration). ──────────────────────────────
minutes_ago_iso() { date -u -d "@$(( $(date -u +%s) - ($1 * 60) ))" +%Y-%m-%dT%H:%M:%SZ; }

write_lock_fixture() {
  # write_lock_fixture <task_dir_abs> <task_number> <session_id> <heartbeat_minutes_ago>
  local task_dir="$1" task_number="$2" session_id="$3" mins_ago="$4"
  local ts
  ts=$(minutes_ago_iso "$mins_ago")
  mkdir -p "$task_dir/.lock"
  jq -n --arg session_id "$session_id" --argjson task_number "$task_number" \
    --arg operation "implement" --arg ts "$ts" --arg command "/revise $task_number" \
    '{session_id: $session_id, task_number: $task_number, operation: $operation, acquired_at: $ts, heartbeat_at: $ts, command: $command}' \
    > "$task_dir/.lock/holder.json"
}

write_session_registry_fixture() {
  # write_session_registry_fixture <session_id> <pid> <task_numbers_json> <heartbeat_minutes_ago>
  local session_id="$1" pid="$2" task_numbers_json="$3" mins_ago="$4"
  local ts
  ts=$(minutes_ago_iso "$mins_ago")
  mkdir -p "$WORKDIR/specs/.sessions"
  jq -n --arg session_id "$session_id" --argjson pid "$pid" --arg pid_source "test-fixture" \
    --arg command "/test $session_id" --argjson task_numbers "$task_numbers_json" \
    --argjson file_scope "[]" --arg ts "$ts" \
    '{session_id: $session_id, pid: $pid, pid_source: $pid_source, command: $command, task_numbers: $task_numbers, file_scope: $file_scope, started_at: $ts, heartbeat_at: $ts}' \
    > "$WORKDIR/specs/.sessions/${session_id}.json"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (1): a handoff whose mtime predates the dispatch window routes to recovery
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (1): stale mtime routes to recovery, not the trusted handoff"
setup_sandbox
mkdir -p "$WORKDIR/specs/701_candidate/summaries"
echo x > "$WORKDIR/specs/701_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 701, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #701", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/701_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 5, "detected_defects": [], "infra_failures": 0}
EOF
# A stale handoff reporting the WRONG (previous-cycle) outcome: zero phases, "planned".
cat > "$WORKDIR/specs/701_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "planned", "dispatch_seq": 4, "phases_completed": 0, "phases_total": 0}
EOF
future_window=$(( $(now_ts) + 500 ))
cat > "$WORKDIR/specs/701_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":5,"artifacts":[{"type":"summary","path":"specs/701_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":6,"phases_total":6}}
EOF
touch -d "@${future_window}" "$WORKDIR/specs/701_candidate/.return-meta.json" 2>/dev/null || true
run_sut specs/701_candidate --session sess_701 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/701_candidate/.orchestrator-loop-guard \
  --dispatch-seq 5 --dispatch-start-ts "$future_window" 1

if [ "$(jqf '.status')" = "implemented" ] && [ "$(jqf '.phases_completed')" = "6" ]; then
  common_test_pass "acceptance (1): stale-mtime handoff (status=planned, 0/0) is ignored; recovery reports the TRUE outcome (implemented, 6/6)"
else
  common_test_fail "acceptance (1): expected status=implemented phases_completed=6 from recovery, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -q "STALE HANDOFF"; then
  common_test_pass "acceptance (1): stale-handoff detection is logged"
else
  common_test_fail "acceptance (1): no STALE HANDOFF notice in stderr"
fi
if jq -e '.detected_defects | map(select(.defect_class == "HANDOFF_STALE_OR_ABSENT")) | length == 0' \
     "$WORKDIR/specs/701_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "acceptance (1): record-after-recovery -- zero HANDOFF_STALE_OR_ABSENT rows, since recovery succeeded (recovered=true) and suppressed the pending record"
else
  common_test_fail "acceptance (1): expected zero HANDOFF_STALE_OR_ABSENT rows on a recovered outcome"
fi
if echo "$LAST_STDERR" | grep -q "NOTE: a stale/mismatched handoff (HANDOFF_STALE_OR_ABSENT"; then
  common_test_pass "acceptance (1): suppression NOTE printed on stderr for the recovered outcome"
else
  common_test_fail "acceptance (1): expected a suppression NOTE on stderr, got: $LAST_STDERR"
fi
# Dispatch's arm (c): the genuinely-stale-handoff path fires the stale-handoff gate,
# unconditionally, before WORK (d) is ever reached (recovery here is recovered=true) -- this
# task's RECOVERY_DECLINED discrimination must record nothing on this path.
if jq -e '.detected_defects | map(select(.defect_class == "RECOVERY_DECLINED")) | length == 0' \
     "$WORKDIR/specs/701_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "acceptance (1): zero RECOVERY_DECLINED rows on the genuinely-stale-handoff path"
else
  common_test_fail "acceptance (1): unexpected RECOVERY_DECLINED row on the stale-handoff path"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (2): dispatch_seq mismatch routes to recovery, INCLUDING when mtime is newer
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (2): dispatch_seq mismatch routes to recovery even with a newer (in-window) mtime"
setup_sandbox
mkdir -p "$WORKDIR/specs/702_candidate/summaries"
echo x > "$WORKDIR/specs/702_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 702, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #702", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/702_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 7, "detected_defects": [], "infra_failures": 0}
EOF
# A still-live predecessor's late write: mtime is NEWER than the window (it wrote just now), but
# dispatch_seq=4 belongs to an earlier cycle -- the incident shape mtime alone cannot reject.
window_start=$(( $(now_ts) - 5 ))
cat > "$WORKDIR/specs/702_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "planned", "dispatch_seq": 4}
EOF
cat > "$WORKDIR/specs/702_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":7,"artifacts":[{"type":"summary","path":"specs/702_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":2,"phases_total":2}}
EOF
run_sut specs/702_candidate --session sess_702 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/702_candidate/.orchestrator-loop-guard \
  --dispatch-seq 7 --dispatch-start-ts "$window_start" 702

if [ "$(jqf '.status')" = "implemented" ]; then
  common_test_pass "acceptance (2): dispatch_seq-mismatched handoff (mtime newer than window) is rejected; recovery reports the true outcome"
else
  common_test_fail "acceptance (2): expected status=implemented from recovery, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -q "DISPATCH_SEQ MISMATCH"; then
  common_test_pass "acceptance (2): dispatch_seq mismatch is logged"
else
  common_test_fail "acceptance (2): no DISPATCH_SEQ MISMATCH notice in stderr"
fi
if jq -e '.detected_defects | map(select(.defect_class == "HANDOFF_STALE_OR_ABSENT")) | length == 0' \
     "$WORKDIR/specs/702_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "acceptance (2): record-after-recovery -- zero HANDOFF_STALE_OR_ABSENT rows despite the newer mtime, since recovery succeeded and suppressed the pending record"
else
  common_test_fail "acceptance (2): expected zero HANDOFF_STALE_OR_ABSENT rows on a recovered outcome"
fi
if echo "$LAST_STDERR" | grep -q "NOTE: a stale/mismatched handoff (HANDOFF_STALE_OR_ABSENT"; then
  common_test_pass "acceptance (2): suppression NOTE printed on stderr for the recovered outcome"
else
  common_test_fail "acceptance (2): expected a suppression NOTE on stderr, got: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Regression (record-after-recovery, declined side): a present stale-mtime handoff with NO
# .return-meta.json at all -- recovery necessarily declines (nothing to recover from), so the
# deferred record must still fire, unchanged in class/site/attribution from the pre-deferral
# eager record. This is the direct proof the relocation did not become a silent deletion.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Regression: stale-mtime handoff with no .return-meta.json -- recovery declines, deferred record still fires"
setup_sandbox
mkdir -p "$WORKDIR/specs/710_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 710, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #710", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/710_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 2, "detected_defects": [], "infra_failures": 0}
EOF
# A stale handoff, and deliberately NO .return-meta.json anywhere -- recovery cannot succeed.
cat > "$WORKDIR/specs/710_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "planned", "dispatch_seq": 1, "phases_completed": 0, "phases_total": 0}
EOF
future_window=$(( $(now_ts) + 500 ))
run_sut specs/710_candidate --session sess_710 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/710_candidate/.orchestrator-loop-guard \
  --dispatch-seq 2 --dispatch-start-ts "$future_window" 710

if jq -e '.detected_defects | map(select(.defect_class == "HANDOFF_STALE_OR_ABSENT")) | length == 1' \
     "$WORKDIR/specs/710_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "regression (declined, stale): exactly one HANDOFF_STALE_OR_ABSENT row recorded when recovery has nothing to recover from"
else
  common_test_fail "regression (declined, stale): expected exactly one HANDOFF_STALE_OR_ABSENT row"
fi
stale_detecting_site=$(jq -r '.detected_defects[-1].detecting_site' "$WORKDIR/specs/710_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$stale_detecting_site" = "skill-orchestrate/SKILL.md:cycle-postflight-stale-handoff" ]; then
  common_test_pass "regression (declined, stale): detecting_site unchanged ($stale_detecting_site)"
else
  common_test_fail "regression (declined, stale): expected detecting_site=skill-orchestrate/SKILL.md:cycle-postflight-stale-handoff, got $stale_detecting_site"
fi
stale_attributed_path=$(jq -r '.detected_defects[-1].attributed_source_path' "$WORKDIR/specs/710_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$stale_attributed_path" = "agent-system/extensions/core/skills/skill-orchestrate/SKILL.md" ]; then
  common_test_pass "regression (declined, stale): attribution unchanged ($stale_attributed_path)"
else
  common_test_fail "regression (declined, stale): expected attributed_source_path=skill-orchestrate/SKILL.md, got $stale_attributed_path"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Regression (record-after-recovery, declined side): a present dispatch_seq-mismatched handoff
# with NO .return-meta.json at all -- recovery declines, deferred record still fires at the
# mismatch site (older direction, unchanged attribution).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Regression: dispatch_seq-mismatched handoff with no .return-meta.json -- recovery declines, deferred record still fires at the mismatch site"
setup_sandbox
mkdir -p "$WORKDIR/specs/711_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 711, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #711", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/711_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 5, "detected_defects": [], "infra_failures": 0}
EOF
# Fresh mtime (in-window), but dispatch_seq=3 does not match this cycle's minted 5 -- the mtime
# gate alone would pass; the mismatch gate must still catch it. Deliberately NO .return-meta.json.
window_start=$(( $(now_ts) - 5 ))
cat > "$WORKDIR/specs/711_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "planned", "dispatch_seq": 3}
EOF
run_sut specs/711_candidate --session sess_711 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/711_candidate/.orchestrator-loop-guard \
  --dispatch-seq 5 --dispatch-start-ts "$window_start" 711

if jq -e '.detected_defects | map(select(.defect_class == "HANDOFF_STALE_OR_ABSENT")) | length == 1' \
     "$WORKDIR/specs/711_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "regression (declined, mismatch): exactly one HANDOFF_STALE_OR_ABSENT row recorded when recovery has nothing to recover from"
else
  common_test_fail "regression (declined, mismatch): expected exactly one HANDOFF_STALE_OR_ABSENT row"
fi
mismatch_detecting_site=$(jq -r '.detected_defects[-1].detecting_site' "$WORKDIR/specs/711_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$mismatch_detecting_site" = "skill-orchestrate/SKILL.md:cycle-postflight-dispatch-seq-mismatch" ]; then
  common_test_pass "regression (declined, mismatch): detecting_site is the (older-direction) mismatch site ($mismatch_detecting_site)"
else
  common_test_fail "regression (declined, mismatch): expected detecting_site=skill-orchestrate/SKILL.md:cycle-postflight-dispatch-seq-mismatch, got $mismatch_detecting_site"
fi
mismatch_attributed_path_regr=$(jq -r '.detected_defects[-1].attributed_source_path' "$WORKDIR/specs/711_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$mismatch_attributed_path_regr" = "agent-system/extensions/core/skills/skill-orchestrate/SKILL.md" ]; then
  common_test_pass "regression (declined, mismatch): attribution unchanged ($mismatch_attributed_path_regr)"
else
  common_test_fail "regression (declined, mismatch): expected attributed_source_path=skill-orchestrate/SKILL.md, got $mismatch_attributed_path_regr"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (3): a git-restored predecessor .return-meta.json is rejected by recovery too
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (3): git-restored predecessor return-meta (fresh in-window mtime, stale dispatch_seq) rejected"
setup_sandbox
mkdir -p "$WORKDIR/specs/703_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 703, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #703", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/703_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 9, "detected_defects": [], "infra_failures": 0}
EOF
# No handoff at all (absent). The return-meta was "git restored" -- fresh mtime, well inside the
# window, but carries a PREDECESSOR dispatch_seq (4) against this cycle's minted 9.
window_start=$(( $(now_ts) - 100 ))
cat > "$WORKDIR/specs/703_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":4,"artifacts":[{"type":"summary","path":"specs/703_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":0,"phases_total":0}}
EOF
run_sut specs/703_candidate --session sess_703 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/703_candidate/.orchestrator-loop-guard \
  --dispatch-seq 9 --dispatch-start-ts "$window_start" 703

if [ "$(jqf '.verdict')" = "failed" ]; then
  common_test_pass "acceptance (3): git-restored predecessor return-meta is rejected -- verdict=failed, not a false success"
else
  common_test_fail "acceptance (3): expected verdict=failed for a rejected git-restored predecessor, got: $LAST_STDOUT ($LAST_STDERR)"
fi
# Confirm the SPECIFIC gate that fired is D2's dispatch_seq check (not some other rejection
# reason) by calling orchestrate-recover-outcome.sh directly with the same arguments the SUT
# used internally -- this script's own call site discards orchestrate-recover-outcome.sh's
# stderr by design (2>/dev/null, matching the precedent orchestrate-stage5-gates.sh already
# established), so the reason is only observable by asking the sub-script directly.
recover_probe=$(bash "$WORKDIR/.claude/scripts/orchestrate-recover-outcome.sh" \
  "$WORKDIR/specs/703_candidate" "$window_start" 9 2>/dev/null)
if [ "$(echo "$recover_probe" | jq -r '.reason')" = "META_DISPATCH_SEQ_MISMATCH" ]; then
  common_test_pass "acceptance (3): the recovery-path dispatch_seq check (D2, orchestrate-recover-outcome.sh) is specifically what rejected it"
else
  common_test_fail "acceptance (3): expected reason=META_DISPATCH_SEQ_MISMATCH from orchestrate-recover-outcome.sh, got: $recover_probe"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (4), direction A: contractual non-writer with no handoff records NO defect
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (4a): a contractual non-writer's absent handoff records no defect (recovered outcome)"
setup_sandbox
mkdir -p "$WORKDIR/specs/704_candidate/summaries"
echo x > "$WORKDIR/specs/704_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 704, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #704", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/704_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/704_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/704_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/704_candidate --session sess_704 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/704_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 704

if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "acceptance (4a): general-implementation-agent's absent handoff still recovers successfully"
else
  common_test_fail "acceptance (4a): expected verdict=ok, got: $LAST_STDOUT ($LAST_STDERR)"
fi
defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/704_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$defect_count" = "0" ]; then
  common_test_pass "acceptance (4a): zero defects recorded for a non-writer's absent handoff"
else
  common_test_fail "acceptance (4a): expected 0 detected_defects, got $defect_count"
fi
# This is an ordinary (non-ask_user) path, so it exercises the `else` jq -n emit block's own
# copy of persisted_status -- the ask_user block is covered separately by Acceptance (5) above.
persisted_status_val=$(jqf '.persisted_status')
if [ -n "$persisted_status_val" ] && [ "$persisted_status_val" != "null" ]; then
  common_test_pass "acceptance (4a): persisted_status present and non-empty on an ordinary (non-ask_user) path ($persisted_status_val)"
else
  common_test_fail "acceptance (4a): expected a non-empty persisted_status on the else emit block, got: $persisted_status_val"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (4), direction B: a genuine seq-mismatched late write still records
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (4b): a genuine seq-mismatched late write (present handoff) still records, regardless of agent"
setup_sandbox
mkdir -p "$WORKDIR/specs/705_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 705, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #705", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/705_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 3, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/705_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "planned", "dispatch_seq": 1}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/705_candidate --session sess_705 --phase plan --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/705_candidate/.orchestrator-loop-guard \
  --dispatch-seq 3 --dispatch-start-ts "$window_start" 705

defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/705_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$defect_count" -ge 1 ] 2>/dev/null; then
  common_test_pass "acceptance (4b): a present-but-seq-mismatched handoff still records a defect, even from a non-contractual-writer agent"
else
  common_test_fail "acceptance (4b): expected >=1 detected_defects for a present seq-mismatched handoff, got $defect_count"
fi
# handoff dispatch_seq=1 vs minted --dispatch-seq=3: the OLDER direction (1 < 3) -- a
# still-live predecessor's late write. Attribution stays unchanged at skill-orchestrate/SKILL.md,
# and the detecting_site must NOT carry the "-newer" suffix. This is the live, row-level
# counterpart to test-handoff-dispatch-identity.sh's dry-run case 2.
attributed_path=$(jq -r '.detected_defects[-1].attributed_source_path' "$WORKDIR/specs/705_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$attributed_path" = "agent-system/extensions/core/skills/skill-orchestrate/SKILL.md" ]; then
  common_test_pass "acceptance (4b): older-direction mismatch attributed to skill-orchestrate/SKILL.md"
else
  common_test_fail "acceptance (4b): expected attributed_source_path=skill-orchestrate/SKILL.md, got $attributed_path"
fi
detecting_site=$(jq -r '.detected_defects[-1].detecting_site' "$WORKDIR/specs/705_candidate/.orchestrator-loop-guard" 2>/dev/null)
case "$detecting_site" in
  *-newer) common_test_fail "acceptance (4b): older-direction detecting_site must not end in -newer, got $detecting_site" ;;
  *) common_test_pass "acceptance (4b): older-direction detecting_site does not carry the -newer suffix ($detecting_site)" ;;
esac

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (4c): the NEWER direction's recorded row -- the live counterpart to
# test-handoff-dispatch-identity.sh's dry-run case 5. Same fixture shape as (4b) with the seq
# direction flipped: handoff dispatch_seq=5 against minted --dispatch-seq=3 (5 > 3).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (4c): a newer-than-minted handoff dispatch_seq records a defect attributed to the minting script"
setup_sandbox
mkdir -p "$WORKDIR/specs/707_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 707, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #707", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/707_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 3, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/707_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "planned", "dispatch_seq": 5}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/707_candidate --session sess_707 --phase plan --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/707_candidate/.orchestrator-loop-guard \
  --dispatch-seq 3 --dispatch-start-ts "$window_start" 707

defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/707_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$defect_count" -ge 1 ] 2>/dev/null; then
  common_test_pass "acceptance (4c): a present newer-than-minted handoff still records a defect"
else
  common_test_fail "acceptance (4c): expected >=1 detected_defects for a present newer-than-minted handoff, got $defect_count"
fi
attributed_path=$(jq -r '.detected_defects[-1].attributed_source_path' "$WORKDIR/specs/707_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$attributed_path" = "agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh" ]; then
  common_test_pass "acceptance (4c): newer-direction mismatch attributed to orchestrate-cycle-plan.sh (the minting site)"
else
  common_test_fail "acceptance (4c): expected attributed_source_path=orchestrate-cycle-plan.sh, got $attributed_path"
fi
detecting_site=$(jq -r '.detected_defects[-1].detecting_site' "$WORKDIR/specs/707_candidate/.orchestrator-loop-guard" 2>/dev/null)
case "$detecting_site" in
  *:cycle-postflight-dispatch-seq-mismatch-newer) common_test_pass "acceptance (4c): detecting_site ends in the -newer suffix ($detecting_site)" ;;
  *) common_test_fail "acceptance (4c): expected detecting_site ending in :cycle-postflight-dispatch-seq-mismatch-newer, got $detecting_site" ;;
esac
defect_class=$(jq -r '.detected_defects[-1].defect_class' "$WORKDIR/specs/707_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$defect_class" = "HANDOFF_STALE_OR_ABSENT" ]; then
  common_test_pass "acceptance (4c): defect_class is still HANDOFF_STALE_OR_ABSENT (no vocabulary churn, D2)"
else
  common_test_fail "acceptance (4c): expected defect_class=HANDOFF_STALE_OR_ABSENT, got $defect_class"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (5): a user_decision payload is relayed intact with status unchanged
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (5): user_decision payload relayed verbatim, status left as the agent reported it"
setup_sandbox
mkdir -p "$WORKDIR/specs/706_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 706, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #706", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/706_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 2, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/706_candidate/.return-meta.json" <<'EOF'
{"status":"partial","dispatch_seq":2,"partial_progress":{"stage":"needs_input","details":"blocked on a choice"},"user_decision":{"question":"Which approach — A or B?","options":["A","B"]}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/706_candidate --session sess_706 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/706_candidate/.orchestrator-loop-guard \
  --dispatch-seq 2 --dispatch-start-ts "$window_start" 706

if [ "$(jqf '.verdict')" = "ask_user" ]; then
  common_test_pass "acceptance (5): verdict=ask_user when a user_decision payload is present"
else
  common_test_fail "acceptance (5): expected verdict=ask_user, got: $LAST_STDOUT"
fi
expected_ud='{"question":"Which approach — A or B?","options":["A","B"]}'
actual_ud=$(jqf '.user_decision')
if [ "$(jq -c -n --argjson a "$expected_ud" '$a')" = "$(jq -c -n --argjson b "$actual_ud" '$b' 2>/dev/null)" ]; then
  common_test_pass "acceptance (5): user_decision payload relayed verbatim (question and options intact)"
else
  common_test_fail "acceptance (5): user_decision payload not relayed intact: got $actual_ud, expected $expected_ud"
fi
if [ "$(jqf '.status')" = "partial" ]; then
  common_test_pass "acceptance (5): status left exactly as the agent reported it (partial)"
else
  common_test_fail "acceptance (5): expected status=partial (unchanged), got: $(jqf '.status')"
fi
# This is the fixture where status and persisted_status provably DIVERGE -- the whole point of
# the field: this cycle's empty-blocker/ask_user outcome performs no state.json transition by
# design, so persisted_status stays "implementing" (state.json's pre-existing, unchanged value)
# while status echoes the agent's self-reported "partial". Two different values, both now
# legible to a consumer.
if [ "$(jqf '.persisted_status')" = "implementing" ]; then
  common_test_pass "acceptance (5): persisted_status reports state.json's actual unchanged status (implementing), diverging from status=partial"
else
  common_test_fail "acceptance (5): expected persisted_status=implementing, got: $(jqf '.persisted_status')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (5b): persisted_status falls back to "unknown" (never an empty string) when the
# task's row is absent from state.json's active_projects -- the named fallback Phase 4 commits to.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (5b): persisted_status falls back to \"unknown\" when the task row is absent from state.json"
setup_sandbox
mkdir -p "$WORKDIR/specs/709_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1, "project_name": "unrelated", "task_type": "general", "status": "implementing", "description": "a different task, not 709", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/709_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/709_candidate --session sess_709 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/709_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 709

persisted_status_val=$(jqf '.persisted_status')
if [ "$persisted_status_val" = "unknown" ]; then
  common_test_pass "acceptance (5b): persisted_status falls back to \"unknown\" for an absent task row"
else
  common_test_fail "acceptance (5b): expected persisted_status=unknown for an absent task row, got: $persisted_status_val"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (6): research on demand (Stage A.8) -- the needs_research hazard fixture. The
# consequential hazard this task's own plan names: a needs_research status with no dedicated
# postflight arm falls into the off-schema catch-all, which sets halt=true and records an
# OFF_SCHEMA_STATUS system defect. This fixture pins the fix -- modeled directly on the
# "researched" fixture template (Acceptance (4a) above): planner-agent never writes a handoff
# (base-mode, mirroring general-implementation-agent), so recovery reads .return-meta.json.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (6): needs_research verdict -- halt=false, no OFF_SCHEMA_STATUS, researching state write, no artifact-round advance"
setup_sandbox
mkdir -p "$WORKDIR/specs/900_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 900, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #900", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/900_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/900_candidate/.return-meta.json" <<'EOF'
{"status":"needs_research","dispatch_seq":1,"artifacts":[],"research_questions":["Does library X expose a streaming API?","Is the retry policy configurable?"],"metadata":{"phases_completed":0,"phases_total":0}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/900_candidate --session sess_900 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/900_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 900

if [ "$(jqf '.verdict')" = "needs_research" ]; then
  common_test_pass "acceptance (6): verdict=needs_research"
else
  common_test_fail "acceptance (6): expected verdict=needs_research, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if [ "$(jqf '.halt')" = "false" ]; then
  common_test_pass "acceptance (6): halt=false"
else
  common_test_fail "acceptance (6): expected halt=false, got: $(jqf '.halt')"
fi
defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/900_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$defect_count" = "0" ]; then
  common_test_pass "acceptance (6): zero defects recorded (no OFF_SCHEMA_STATUS)"
else
  common_test_fail "acceptance (6): expected 0 detected_defects, got $defect_count: $(jq -c '.detected_defects' "$WORKDIR/specs/900_candidate/.orchestrator-loop-guard")"
fi
if ! echo "$LAST_STDERR" | grep -qi "OFF-SCHEMA\|OFF_SCHEMA"; then
  common_test_pass "acceptance (6): no off-schema mention in stderr"
else
  common_test_fail "acceptance (6): unexpected off-schema mention in stderr: $LAST_STDERR"
fi
new_status=$(jq -r --argjson n 900 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status" = "researching" ]; then
  common_test_pass "acceptance (6): state.json status -> researching"
else
  common_test_fail "acceptance (6): expected state.json status=researching, got: $new_status"
fi
new_rq=$(jq -c --argjson n 900 '.active_projects[] | select(.project_number == $n) | .research_questions' "$WORKDIR/specs/state.json")
if [ "$new_rq" = '["Does library X expose a streaming API?","Is the retry policy configurable?"]' ]; then
  common_test_pass "acceptance (6): research_questions persisted to state.json"
else
  common_test_fail "acceptance (6): expected research_questions persisted, got: $new_rq"
fi
new_next_artifact=$(jq -r --argjson n 900 '.active_projects[] | select(.project_number == $n) | .next_artifact_number' "$WORKDIR/specs/state.json")
if [ "$new_next_artifact" = "1" ]; then
  common_test_pass "acceptance (6): next_artifact_number NOT advanced (no plan artifact was produced)"
else
  common_test_fail "acceptance (6): expected next_artifact_number unchanged at 1, got: $new_next_artifact"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (6b): route-verdict read-and-pass through the SAME needs_research arm -- confirms
# the "no separate implementation needed" finding recorded in this file's needs_research case
# arm comment: a `next` key on .return-meta.json, alongside research_questions, lands on
# state.json's route_verdict/route_verdict_history fields via the single skill-base.sh
# implementation, with no second code path in this file.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (6b): needs_research verdict carrying a route verdict -- route_verdict/route_verdict_history persisted to state.json"
setup_sandbox
mkdir -p "$WORKDIR/specs/902_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 902, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #902", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/902_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 7, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/902_candidate/.return-meta.json" <<'EOF'
{"status":"needs_research","dispatch_seq":7,"artifacts":[],"research_questions":["Does the vendor still support this SDK?"],"next":{"verdict":"research","rationale":"premise unsettled","evidence":["stale description"]},"metadata":{"phases_completed":0,"phases_total":0}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/902_candidate --session sess_902 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/902_candidate/.orchestrator-loop-guard \
  --dispatch-seq 7 --dispatch-start-ts "$window_start" 902

new_rv=$(jq -c --argjson n 902 '.active_projects[] | select(.project_number == $n) | .route_verdict' "$WORKDIR/specs/state.json")
if [ "$new_rv" = '{"verdict":"research","rationale":"premise unsettled","evidence":["stale description"]}' ]; then
  common_test_pass "acceptance (6b): route_verdict persisted to state.json"
else
  common_test_fail "acceptance (6b): expected route_verdict persisted, got: $new_rv"
fi
new_rv_hist=$(jq -c --argjson n 902 '.active_projects[] | select(.project_number == $n) | .route_verdict_history' "$WORKDIR/specs/state.json")
if [ "$(echo "$new_rv_hist" | jq 'length')" = "1" ] \
    && [ "$(echo "$new_rv_hist" | jq -r '.[0].verdict')" = "research" ] \
    && [ "$(echo "$new_rv_hist" | jq -r '.[0].phase')" = "plan" ] \
    && [ "$(echo "$new_rv_hist" | jq -r '.[0].dispatch_seq')" = "7" ] \
    && [ "$(echo "$new_rv_hist" | jq -r '.[0].disposition')" = "accepted" ]; then
  common_test_pass "acceptance (6b): route_verdict_history carries one well-formed entry (phase=plan, dispatch_seq=7, disposition=accepted)"
else
  common_test_fail "acceptance (6b): expected a well-formed single history entry, got: $new_rv_hist"
fi
new_rq_6b=$(jq -c --argjson n 902 '.active_projects[] | select(.project_number == $n) | .research_questions' "$WORKDIR/specs/state.json")
if [ "$new_rq_6b" = '["Does the vendor still support this SDK?"]' ]; then
  common_test_pass "acceptance (6b): research_questions still persisted alongside route_verdict (same write, no mutual clobber)"
else
  common_test_fail "acceptance (6b): expected research_questions persisted alongside route_verdict, got: $new_rq_6b"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (7): needs_research under a forced dispatch (clamp_mode=monotonic-max) -- the
# monotonic-max clamp interaction Phase 3/skill-base.sh recorded as intended: needs_research is
# deliberately absent from STATUS_VOCABULARY_LIFECYCLE_RANK, so the clamp can never skip this
# write, even when the task's current status (planning, rank 3) outranks the resting state the
# write resolves to (researching, rank 1) -- which a naive monotonic-max check would otherwise
# treat as a regression and skip.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (7): needs_research under --force-invoked (monotonic-max clamp does not block it)"
setup_sandbox
mkdir -p "$WORKDIR/specs/901_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 901, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #901", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/901_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/901_candidate/.return-meta.json" <<'EOF'
{"status":"needs_research","dispatch_seq":1,"artifacts":[],"research_questions":["Is the vendor SDK still maintained?"],"metadata":{"phases_completed":0,"phases_total":0}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/901_candidate --session sess_901 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/901_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" --force-invoked true 901

if [ "$(jqf '.verdict')" = "needs_research" ] && [ "$(jqf '.halt')" = "false" ]; then
  common_test_pass "acceptance (7): force-invoked needs_research still yields verdict=needs_research, halt=false"
else
  common_test_fail "acceptance (7): expected verdict=needs_research/halt=false under force-invoked, got: $LAST_STDOUT ($LAST_STDERR)"
fi
new_status_901=$(jq -r --argjson n 901 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_901" = "researching" ]; then
  common_test_pass "acceptance (7): state.json status -> researching even though current status (planning, rank 3) outranks the resting state (researching, rank 1) -- clamp does not apply, by construction"
else
  common_test_fail "acceptance (7): expected state.json status=researching (clamp must not block needs_research), got: $new_status_901"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Acceptance (8): end-to-end assertion for this task's own ACCEPTANCE line -- "a
# specification-shaped task goes [NOT STARTED] -> [PLANNED] -> [COMPLETED] in two dispatches with
# a plan that passes validate-artifact.sh". This suite cannot dispatch a real planner-agent (an
# LLM), so it composes the two halves this suite CAN mechanically verify into one fixture: (a) a
# genuinely conforming plan artifact -- the SAME minimal-valid-plan shape
# test-gate-out-repair-reporting.sh's write_valid_plan() uses -- passes validate-artifact.sh
# directly, and (b) orchestrate-cycle-postflight.sh resolves a "planned" dispatch_status to
# [PLANNED] and links that exact artifact, for a task whose PRECEDING dispatch was the task's
# very first (no prior research round) -- i.e. the "one dispatch" half of not_started->planned
# that Phase 4's triage-classify fixtures (not_started routes to plan, not research) already
# proved is reachable in a single hop under the research-on-demand default.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Acceptance (8): not_started -> planned in one dispatch, with a plan that passes validate-artifact.sh"
setup_sandbox
mkdir -p "$WORKDIR/specs/902_candidate/plans"
cat > "$WORKDIR/specs/902_candidate/plans/01_fixture-spec.md" << 'EOF'
# Fixture Plan

- **Task**: 902 - fixture
- **Status**: [NOT STARTED]
- **Effort**: 1h
- **Dependencies**: None
- **Research Inputs**: none
- **Artifacts**: plans/01_fixture-spec.md
- **Standards**: none
- **Type**: meta

## Overview
x

## Goals & Non-Goals
x

## Risks & Mitigations
x

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases |
|------|--------|
| 1 | 1 |

### Phase 1: Fixture [NOT STARTED]
- **Verification Tier**: local
- **Files to modify**:
  - `path/to/fixture.ext`

## Testing & Validation
x

## Artifacts & Outputs
x

## Rollback/Contingency
x
EOF

if bash "$CORE_DIR/validate-artifact.sh" "$WORKDIR/specs/902_candidate/plans/01_fixture-spec.md" plan >/tmp/va-out-$$.log 2>&1; then
  common_test_pass "acceptance (8a): the plan artifact passes validate-artifact.sh"
else
  common_test_fail "acceptance (8a): plan artifact failed validate-artifact.sh: $(cat /tmp/va-out-$$.log)"
fi
rm -f /tmp/va-out-$$.log

write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 902, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #902 -- no research_path, no prior report: this is the task's FIRST dispatch, reached directly from not_started via the research-on-demand default", "dependencies": [], "file_scope": [], "next_artifact_number": 2}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/902_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/902_candidate/.return-meta.json" <<'EOF'
{"status":"planned","dispatch_seq":1,"artifacts":[{"type":"plan","path":"specs/902_candidate/plans/01_fixture-spec.md","summary":"fixture plan"}],"metadata":{"phase_count":1,"estimated_hours":1}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/902_candidate --session sess_902 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/902_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 902

if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "acceptance (8b): verdict=ok for a planned outcome reached directly from not_started (no research round)"
else
  common_test_fail "acceptance (8b): expected verdict=ok, got: $LAST_STDOUT ($LAST_STDERR)"
fi
new_status_902=$(jq -r --argjson n 902 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_902" = "planned" ]; then
  common_test_pass "acceptance (8b): state.json status -> planned (the [NOT STARTED] -> [PLANNED] half of the acceptance line, in one dispatch)"
else
  common_test_fail "acceptance (8b): expected state.json status=planned, got: $new_status_902"
fi
linked_artifact=$(jq -r --argjson n 902 '.active_projects[] | select(.project_number == $n) | .artifacts // [] | map(select(.type == "plan")) | .[0].path // ""' "$WORKDIR/specs/state.json")
if [ "$linked_artifact" = "specs/902_candidate/plans/01_fixture-spec.md" ]; then
  common_test_pass "acceptance (8b): the validate-artifact.sh-passing plan was linked into state.json's artifacts"
else
  common_test_fail "acceptance (8b): expected the fixture plan linked as a plan artifact, got: $linked_artifact"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (A): the observed live incident -- general-implementation-agent (base-mode, never on
# the old agent-name allowlist) writes NEITHER .orchestrator-handoff.json NOR .return-meta.json
# (a context-exhaustion death mid-implement). Under D1's dispatch-derived predicate
# (--handoff-expected defaults to true), this now records HANDOFF_STALE_OR_ABSENT -- the exact
# gap the old allowlist left silently unrecorded.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (A): general-implementation-agent double-miss (no handoff, no return-meta) now records a defect"
setup_sandbox
mkdir -p "$WORKDIR/specs/910_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 910, "project_name": "candidate", "task_type": "meta", "status": "implementing", "description": "candidate #910 -- double-miss fixture", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/910_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/910_candidate --session sess_910 --phase implement --task-type meta \
  --agent general-implementation-agent --loop-guard-file specs/910_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 910

if [ "$(jqf '.verdict')" = "failed" ]; then
  common_test_pass "fixture (A): verdict=failed for the double-miss"
else
  common_test_fail "fixture (A): expected verdict=failed, got: $LAST_STDOUT ($LAST_STDERR)"
fi
a_defect_count=$(jq '.detected_defects | map(select(.defect_class == "HANDOFF_STALE_OR_ABSENT")) | length' \
  "$WORKDIR/specs/910_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$a_defect_count" = "1" ]; then
  common_test_pass "fixture (A): exactly one HANDOFF_STALE_OR_ABSENT defect row recorded"
else
  common_test_fail "fixture (A): expected exactly 1 HANDOFF_STALE_OR_ABSENT defect, got $a_defect_count"
fi
# Sub-case (i), META_MISSING: this task's WORK (d) discrimination must not touch this arm at
# all -- attribution stays skill-orchestrate/SKILL.md and zero RECOVERY_DECLINED rows are
# recorded, made an assertion rather than an assumption per the dispatch's arm (b).
if jq -e '.detected_defects[] | select(.defect_class == "HANDOFF_STALE_OR_ABSENT") | .attributed_source_path == "agent-system/extensions/core/skills/skill-orchestrate/SKILL.md"' \
     "$WORKDIR/specs/910_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "fixture (A): HANDOFF_STALE_OR_ABSENT still attributed to skill-orchestrate/SKILL.md, unchanged"
else
  common_test_fail "fixture (A): HANDOFF_STALE_OR_ABSENT attribution changed unexpectedly"
fi
a_recovery_declined_count=$(jq '.detected_defects | map(select(.defect_class == "RECOVERY_DECLINED")) | length' \
  "$WORKDIR/specs/910_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$a_recovery_declined_count" = "0" ]; then
  common_test_pass "fixture (A): zero RECOVERY_DECLINED rows recorded for the META_MISSING sub-case"
else
  common_test_fail "fixture (A): expected 0 RECOVERY_DECLINED rows, got $a_recovery_declined_count"
fi
if echo "$LAST_STDERR" | grep -q "not on the contractual handoff-writer allowlist"; then
  common_test_fail "fixture (A): stale allowlist WARN text still present on stderr"
else
  common_test_pass "fixture (A): no allowlist WARN text on stderr (the removed mechanism's wording is gone)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (B): the explicit opt-out. Same double-miss, but the caller passes
# --handoff-expected false -- the aux-dispatch-equivalent case. No defect is recorded.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (B): --handoff-expected false double-miss records zero defects"
setup_sandbox
mkdir -p "$WORKDIR/specs/911_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 911, "project_name": "candidate", "task_type": "meta", "status": "implementing", "description": "candidate #911 -- opt-out fixture", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/911_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/911_candidate --session sess_911 --phase implement --task-type meta \
  --agent general-implementation-agent --loop-guard-file specs/911_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" --handoff-expected false 911

b_defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/911_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$b_defect_count" = "0" ]; then
  common_test_pass "fixture (B): --handoff-expected false records zero defects for the same double-miss"
else
  common_test_fail "fixture (B): expected 0 detected_defects, got $b_defect_count"
fi
if echo "$LAST_STDERR" | grep -q "handoff not expected for this dispatch"; then
  common_test_pass "fixture (B): neutral INFO line present for the explicit opt-out"
else
  common_test_fail "fixture (B): expected the neutral opt-out INFO line on stderr, got: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (C): the same double-miss shape, but on the research phase with
# general-research-agent -- the task's own OBSERVED incident (5 of 7 research subagents wrote
# neither file). Asserts verdict=failed, one defect, and task status unchanged (never
# "researched").
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (C): general-research-agent double-miss (research phase) records a defect and never advances to researched"
setup_sandbox
mkdir -p "$WORKDIR/specs/912_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 912, "project_name": "candidate", "task_type": "general", "status": "researching", "description": "candidate #912 -- research double-miss fixture", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/912_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/912_candidate --session sess_912 --phase research --task-type general \
  --agent general-research-agent --loop-guard-file specs/912_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 912

if [ "$(jqf '.verdict')" = "failed" ]; then
  common_test_pass "fixture (C): verdict=failed for the research-phase double-miss"
else
  common_test_fail "fixture (C): expected verdict=failed, got: $LAST_STDOUT ($LAST_STDERR)"
fi
c_defect_count=$(jq '.detected_defects | map(select(.defect_class == "HANDOFF_STALE_OR_ABSENT")) | length' \
  "$WORKDIR/specs/912_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$c_defect_count" = "1" ]; then
  common_test_pass "fixture (C): exactly one HANDOFF_STALE_OR_ABSENT defect row recorded"
else
  common_test_fail "fixture (C): expected exactly 1 HANDOFF_STALE_OR_ABSENT defect, got $c_defect_count"
fi
# Sub-case (i), META_MISSING (research phase, this task's own observed incident's sibling
# shape): attribution stays skill-orchestrate/SKILL.md and zero RECOVERY_DECLINED rows.
if jq -e '.detected_defects[] | select(.defect_class == "HANDOFF_STALE_OR_ABSENT") | .attributed_source_path == "agent-system/extensions/core/skills/skill-orchestrate/SKILL.md"' \
     "$WORKDIR/specs/912_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "fixture (C): HANDOFF_STALE_OR_ABSENT still attributed to skill-orchestrate/SKILL.md, unchanged"
else
  common_test_fail "fixture (C): HANDOFF_STALE_OR_ABSENT attribution changed unexpectedly"
fi
c_recovery_declined_count=$(jq '.detected_defects | map(select(.defect_class == "RECOVERY_DECLINED")) | length' \
  "$WORKDIR/specs/912_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$c_recovery_declined_count" = "0" ]; then
  common_test_pass "fixture (C): zero RECOVERY_DECLINED rows recorded for the META_MISSING sub-case"
else
  common_test_fail "fixture (C): expected 0 RECOVERY_DECLINED rows, got $c_recovery_declined_count"
fi
new_status_912=$(jq -r --argjson n 912 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_912" = "researching" ]; then
  common_test_pass "fixture (C): task status unchanged (still researching, never advanced to researched)"
else
  common_test_fail "fixture (C): expected status to remain researching, got: $new_status_912"
fi
if [ "$(jqf '.report_missing')" = "true" ]; then
  common_test_pass "fixture (G): fixture C's double-miss also surfaces report_missing=true for the message-recovery consumer"
else
  common_test_fail "fixture (G): expected report_missing=true for fixture C's double-miss, got: $(jqf '.report_missing') ($LAST_STDOUT)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (H): sub-case (iii), STATUS_NOT_SUCCESS -- a research dispatch writes no handoff (as
# contractually required) but its .return-meta.json carries an out-of-vocabulary terminal status
# ("completed", explicitly forbidden). This is the task's own observed incident: recovery
# declines, but a .return-meta.json genuinely exists and was read -- the fix must record
# RECOVERY_DECLINED attributed to the dispatched agent's own file, never HANDOFF_STALE_OR_ABSENT
# attributed to skill-orchestrate/SKILL.md.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (H): STATUS_NOT_SUCCESS (status=completed) records RECOVERY_DECLINED attributed to the dispatched agent"
setup_sandbox
stub_agent_file general-research-agent
mkdir -p "$WORKDIR/specs/913_candidate/reports"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 913, "project_name": "candidate", "task_type": "general", "status": "researching", "description": "candidate #913 -- STATUS_NOT_SUCCESS fixture", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/913_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(( $(now_ts) - 5 ))
cat > "$WORKDIR/specs/913_candidate/.return-meta.json" <<'EOF'
{"status":"completed","dispatch_seq":1,"artifacts":[]}
EOF
run_sut specs/913_candidate --session sess_913 --phase research --task-type general \
  --agent general-research-agent --loop-guard-file specs/913_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 913

if [ "$(jqf '.verdict')" = "failed" ]; then
  common_test_pass "fixture (H): verdict=failed"
else
  common_test_fail "fixture (H): expected verdict=failed, got: $LAST_STDOUT ($LAST_STDERR)"
fi
h_recovery_declined=$(jq '.detected_defects | map(select(.defect_class == "RECOVERY_DECLINED")) | length' \
  "$WORKDIR/specs/913_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$h_recovery_declined" = "1" ]; then
  common_test_pass "fixture (H): exactly one RECOVERY_DECLINED defect row recorded"
else
  common_test_fail "fixture (H): expected exactly 1 RECOVERY_DECLINED defect, got $h_recovery_declined"
fi
h_stale_absent=$(jq '.detected_defects | map(select(.defect_class == "HANDOFF_STALE_OR_ABSENT")) | length' \
  "$WORKDIR/specs/913_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$h_stale_absent" = "0" ]; then
  common_test_pass "fixture (H): zero HANDOFF_STALE_OR_ABSENT rows recorded"
else
  common_test_fail "fixture (H): expected 0 HANDOFF_STALE_OR_ABSENT rows, got $h_stale_absent"
fi
if jq -e '.detected_defects[] | select(.defect_class == "RECOVERY_DECLINED") | .attributed_source_path == "agent-system/extensions/core/agents/general-research-agent.md"' \
     "$WORKDIR/specs/913_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "fixture (H): RECOVERY_DECLINED attributed to the dispatched agent's own file, not skill-orchestrate/SKILL.md"
else
  common_test_fail "fixture (H): RECOVERY_DECLINED attribution did not resolve to the dispatched agent's file"
fi
if echo "$LAST_STDERR" | grep -q "Skill did not write orchestrator handoff"; then
  common_test_fail "fixture (H): stale 'Skill did not write orchestrator handoff' text still present on stderr"
else
  common_test_pass "fixture (H): no longer claims the skill failed to write a handoff"
fi
if echo "$LAST_STDERR" | grep -q "status value is 'completed', which is explicitly forbidden"; then
  common_test_pass "fixture (H): stderr names the forbidden status value, sourced from the shared vocabulary library"
else
  common_test_fail "fixture (H): expected the forbidden-status message on stderr, got: $LAST_STDERR"
fi
new_status_913=$(jq -r --argjson n 913 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_913" = "researching" ]; then
  common_test_pass "fixture (H): task status unchanged (never advanced on the strength of an unaccepted status)"
else
  common_test_fail "fixture (H): expected status to remain researching, got: $new_status_913"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (I): sub-case (ii), STATUS_IN_PROGRESS -- a research dispatch writes no handoff and its
# .return-meta.json's terminal write never happened (status=in_progress, a valid non-terminal
# vocabulary member, not itself a violation). Same class and attribution as fixture (H); the
# message must read as an interrupted write, not a vocabulary violation.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (I): STATUS_IN_PROGRESS records RECOVERY_DECLINED attributed to the dispatched agent"
setup_sandbox
stub_agent_file general-research-agent
mkdir -p "$WORKDIR/specs/914_candidate/reports"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 914, "project_name": "candidate", "task_type": "general", "status": "researching", "description": "candidate #914 -- STATUS_IN_PROGRESS fixture", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/914_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(( $(now_ts) - 5 ))
cat > "$WORKDIR/specs/914_candidate/.return-meta.json" <<'EOF'
{"status":"in_progress","dispatch_seq":1,"artifacts":[]}
EOF
run_sut specs/914_candidate --session sess_914 --phase research --task-type general \
  --agent general-research-agent --loop-guard-file specs/914_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 914

if [ "$(jqf '.verdict')" = "failed" ]; then
  common_test_pass "fixture (I): verdict=failed"
else
  common_test_fail "fixture (I): expected verdict=failed, got: $LAST_STDOUT ($LAST_STDERR)"
fi
i_recovery_declined=$(jq '.detected_defects | map(select(.defect_class == "RECOVERY_DECLINED")) | length' \
  "$WORKDIR/specs/914_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$i_recovery_declined" = "1" ]; then
  common_test_pass "fixture (I): exactly one RECOVERY_DECLINED defect row recorded"
else
  common_test_fail "fixture (I): expected exactly 1 RECOVERY_DECLINED defect, got $i_recovery_declined"
fi
i_stale_absent=$(jq '.detected_defects | map(select(.defect_class == "HANDOFF_STALE_OR_ABSENT")) | length' \
  "$WORKDIR/specs/914_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$i_stale_absent" = "0" ]; then
  common_test_pass "fixture (I): zero HANDOFF_STALE_OR_ABSENT rows recorded"
else
  common_test_fail "fixture (I): expected 0 HANDOFF_STALE_OR_ABSENT rows, got $i_stale_absent"
fi
if jq -e '.detected_defects[] | select(.defect_class == "RECOVERY_DECLINED") | .attributed_source_path == "agent-system/extensions/core/agents/general-research-agent.md"' \
     "$WORKDIR/specs/914_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "fixture (I): RECOVERY_DECLINED attributed to the dispatched agent's own file, not skill-orchestrate/SKILL.md"
else
  common_test_fail "fixture (I): RECOVERY_DECLINED attribution did not resolve to the dispatched agent's file"
fi
if echo "$LAST_STDERR" | grep -q "terminal write never happened"; then
  common_test_pass "fixture (I): stderr phrases the failure as a terminal write that never happened, not a vocabulary violation"
else
  common_test_fail "fixture (I): expected the terminal-write-never-happened phrasing on stderr, got: $LAST_STDERR"
fi
# VERIFY (1)/(2): the adjacent issue-record.sh call (now live in the sandbox -- see
# setup_sandbox's issue-record.sh copy-list comment) carries the dispatch's real phase and a
# non-null dispatch_seq equal to this fixture's own --dispatch-seq 1, proving DEFECT B and
# DEFECT C are fixed. research can never be produced by the old `--phase implement` literal,
# so .phase == "research" alone proves the literal is gone.
i_issues_file="$WORKDIR/specs/914_candidate/issues.jsonl"
i_od_count=0
[ -f "$i_issues_file" ] && i_od_count=$(jq -s '[.[] | select(.class == "orchestration defect")] | length' "$i_issues_file" 2>/dev/null)
if [ "$i_od_count" = "1" ]; then
  common_test_pass "fixture (I): exactly one orchestration-defect issues.jsonl entry recorded"
else
  common_test_fail "fixture (I): expected exactly 1 orchestration-defect issues.jsonl entry, got ${i_od_count:-0}"
fi
i_issue_phase=$(jq -s -r '[.[] | select(.class == "orchestration defect")][0].phase // "MISSING"' "$i_issues_file" 2>/dev/null)
if [ "$i_issue_phase" = "research" ]; then
  common_test_pass "fixture (I): issues.jsonl entry carries phase=research, not the old --phase implement literal (VERIFY 1)"
else
  common_test_fail "fixture (I): expected issues.jsonl .phase == research, got: $i_issue_phase"
fi
i_issue_seq=$(jq -s -r '[.[] | select(.class == "orchestration defect")][0].dispatch_seq // "MISSING"' "$i_issues_file" 2>/dev/null)
if [ "$i_issue_seq" = "1" ]; then
  common_test_pass "fixture (I): issues.jsonl entry carries non-null dispatch_seq=1, matching this fixture's --dispatch-seq 1 (VERIFY 2)"
else
  common_test_fail "fixture (I): expected issues.jsonl .dispatch_seq == 1 (non-null), got: $i_issue_seq"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (I2): sub-case (ii) reproduced at --phase plan -- the direct regression pin for the
# cited live incident (a PLANNER dispatch whose .return-meta.json stayed status=in_progress and
# produced no handoff). Mirrors fixture (I)'s shape exactly except for phase/agent/dispatch_seq,
# confirming VERIFY (1)/(2) hold outside the research-only fixture (I) above.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (I2): STATUS_IN_PROGRESS at --phase plan records the real phase and dispatch_seq (regression pin for the cited incident)"
setup_sandbox
stub_agent_file planner-agent
mkdir -p "$WORKDIR/specs/915_candidate/plans"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 915, "project_name": "candidate", "task_type": "general", "status": "planning", "description": "candidate #915 -- STATUS_IN_PROGRESS --phase plan fixture", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/915_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 7, "detected_defects": [], "infra_failures": 0}
EOF
i2_window_start=$(( $(now_ts) - 5 ))
cat > "$WORKDIR/specs/915_candidate/.return-meta.json" <<'EOF'
{"status":"in_progress","dispatch_seq":7,"artifacts":[]}
EOF
run_sut specs/915_candidate --session sess_915 --phase plan --task-type general \
  --agent planner-agent --loop-guard-file specs/915_candidate/.orchestrator-loop-guard \
  --dispatch-seq 7 --dispatch-start-ts "$i2_window_start" 915

if [ "$(jqf '.verdict')" = "failed" ]; then
  common_test_pass "fixture (I2): verdict=failed"
else
  common_test_fail "fixture (I2): expected verdict=failed, got: $LAST_STDOUT ($LAST_STDERR)"
fi
i2_recovery_declined=$(jq '.detected_defects | map(select(.defect_class == "RECOVERY_DECLINED")) | length' \
  "$WORKDIR/specs/915_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$i2_recovery_declined" = "1" ]; then
  common_test_pass "fixture (I2): exactly one RECOVERY_DECLINED defect row recorded"
else
  common_test_fail "fixture (I2): expected exactly 1 RECOVERY_DECLINED defect, got $i2_recovery_declined"
fi
i2_issues_file="$WORKDIR/specs/915_candidate/issues.jsonl"
i2_issue_phase=$(jq -s -r '[.[] | select(.class == "orchestration defect")][0].phase // "MISSING"' "$i2_issues_file" 2>/dev/null)
if [ "$i2_issue_phase" = "plan" ]; then
  common_test_pass "fixture (I2): issues.jsonl entry carries phase=plan -- the direct regression pin for the cited planner-dispatch incident (VERIFY 1)"
else
  common_test_fail "fixture (I2): expected issues.jsonl .phase == plan, got: $i2_issue_phase"
fi
i2_issue_seq=$(jq -s -r '[.[] | select(.class == "orchestration defect")][0].dispatch_seq // "MISSING"' "$i2_issues_file" 2>/dev/null)
if [ "$i2_issue_seq" = "7" ]; then
  common_test_pass "fixture (I2): issues.jsonl entry carries non-null dispatch_seq=7, matching this fixture's minted seq (VERIFY 2)"
else
  common_test_fail "fixture (I2): expected issues.jsonl .dispatch_seq == 7 (non-null), got: $i2_issue_seq"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (J1)/(J2): VERIFY (3) -- the in_progress-meta-plus-absent-handoff case is annotated
# DIFFERENTLY when a task commit landed inside the dispatch window (J1) than when none did (J2),
# in both the structured tags and the what_happened prose, while the defect class and severity
# stay unchanged in both -- the annotation discriminates, it never reclassifies.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (J1): a commit inside the dispatch window -> tags.stall_corroborated=true (VERIFY 3a)"
setup_sandbox
stub_agent_file planner-agent
mkdir -p "$WORKDIR/specs/916_candidate/plans"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 916, "project_name": "candidate", "task_type": "general", "status": "planning", "description": "candidate #916 -- VERIFY(3) stall-corroborated fixture", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/916_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 3, "detected_defects": [], "infra_failures": 0}
EOF
j1_window_start=$(( $(now_ts) - 5 ))
cat > "$WORKDIR/specs/916_candidate/.return-meta.json" <<'EOF'
{"status":"in_progress","dispatch_seq":3,"artifacts":[]}
EOF
# A commit lands INSIDE the dispatch window -- the abandoned-wrap-up signature, mirroring the
# stall_suspected (S1) fixture's own technique.
echo "phase 1 plan draft" > "$WORKDIR/specs/916_candidate/plans/01_p.md"
# task-ref-ok:begin category 6-adjacent: the commit subject below is synthetic fixture data
# asserting commit-attribution-lib.sh's own message-key convention match on a real-shaped
# subject -- never a citation of this repo's own ephemeral task tracker. 916 is the fixture's
# arbitrary candidate number and carries no relationship to any real specs/{NNN}_{SLUG}/ task.
( cd "$WORKDIR" && git add specs/916_candidate >/dev/null 2>&1 \
    && git commit -q -m "task 916 phase 1: plan draft landed, wrap-up abandoned" >/dev/null 2>&1 )
# task-ref-ok:end
run_sut specs/916_candidate --session sess_916 --phase plan --task-type general \
  --agent planner-agent --loop-guard-file specs/916_candidate/.orchestrator-loop-guard \
  --dispatch-seq 3 --dispatch-start-ts "$j1_window_start" 916

j1_recovery_declined=$(jq '.detected_defects | map(select(.defect_class == "RECOVERY_DECLINED")) | length' \
  "$WORKDIR/specs/916_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$j1_recovery_declined" = "1" ]; then
  common_test_pass "fixture (J1): exactly one RECOVERY_DECLINED defect row recorded"
else
  common_test_fail "fixture (J1): expected exactly 1 RECOVERY_DECLINED defect, got $j1_recovery_declined"
fi
j1_entry=$(jq -s '[.[] | select(.class == "orchestration defect")][0]' "$WORKDIR/specs/916_candidate/issues.jsonl" 2>/dev/null)
j1_severity=$(echo "$j1_entry" | jq -r '.severity // "MISSING"')
if [ "$j1_severity" = "blocking" ]; then
  common_test_pass "fixture (J1): issues.jsonl entry severity stays blocking (annotation discriminates, does not reclassify)"
else
  common_test_fail "fixture (J1): expected severity=blocking, got $j1_severity"
fi
j1_stall_corr=$(echo "$j1_entry" | jq -r 'if (.tags | has("stall_corroborated")) then (.tags.stall_corroborated | tostring) else "MISSING" end')
if [ "$j1_stall_corr" = "true" ]; then
  common_test_pass "fixture (J1): tags.stall_corroborated == true when a commit lands inside the dispatch window (VERIFY 3a)"
else
  common_test_fail "fixture (J1): expected tags.stall_corroborated == true, got $j1_stall_corr"
fi
j1_commit_count=$(echo "$j1_entry" | jq -r '.tags.stall_commit_count // 0')
if [ "${j1_commit_count:-0}" -gt 0 ] 2>/dev/null; then
  common_test_pass "fixture (J1): tags.stall_commit_count is positive ($j1_commit_count)"
else
  common_test_fail "fixture (J1): expected a positive tags.stall_commit_count, got $j1_commit_count"
fi
j1_what_happened=$(echo "$j1_entry" | jq -r '.what_happened // ""')
if echo "$j1_what_happened" | grep -q "one re-prompt"; then
  common_test_pass "fixture (J1): what_happened carries the one-re-prompt remedy phrasing"
else
  common_test_fail "fixture (J1): expected the one-re-prompt remedy phrasing in what_happened, got: $j1_what_happened"
fi

common_test_info "Fixture (J2): no commit inside the dispatch window -> tags.stall_corroborated=false (VERIFY 3b)"
setup_sandbox
stub_agent_file planner-agent
mkdir -p "$WORKDIR/specs/917_candidate/plans"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 917, "project_name": "candidate", "task_type": "general", "status": "planning", "description": "candidate #917 -- VERIFY(3) stall-NOT-corroborated fixture", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/917_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 4, "detected_defects": [], "infra_failures": 0}
EOF
j2_window_start=$(( $(now_ts) - 5 ))
cat > "$WORKDIR/specs/917_candidate/.return-meta.json" <<'EOF'
{"status":"in_progress","dispatch_seq":4,"artifacts":[]}
EOF
# Deliberately NO commit touching this task directory -- a genuinely dead dispatch, not a stall.
run_sut specs/917_candidate --session sess_917 --phase plan --task-type general \
  --agent planner-agent --loop-guard-file specs/917_candidate/.orchestrator-loop-guard \
  --dispatch-seq 4 --dispatch-start-ts "$j2_window_start" 917

j2_recovery_declined=$(jq '.detected_defects | map(select(.defect_class == "RECOVERY_DECLINED")) | length' \
  "$WORKDIR/specs/917_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$j2_recovery_declined" = "1" ]; then
  common_test_pass "fixture (J2): exactly one RECOVERY_DECLINED defect row recorded"
else
  common_test_fail "fixture (J2): expected exactly 1 RECOVERY_DECLINED defect, got $j2_recovery_declined"
fi
j2_entry=$(jq -s '[.[] | select(.class == "orchestration defect")][0]' "$WORKDIR/specs/917_candidate/issues.jsonl" 2>/dev/null)
j2_severity=$(echo "$j2_entry" | jq -r '.severity // "MISSING"')
if [ "$j2_severity" = "blocking" ]; then
  common_test_pass "fixture (J2): issues.jsonl entry severity stays blocking (annotation discriminates, does not reclassify)"
else
  common_test_fail "fixture (J2): expected severity=blocking, got $j2_severity"
fi
j2_stall_corr=$(echo "$j2_entry" | jq -r 'if (.tags | has("stall_corroborated")) then (.tags.stall_corroborated | tostring) else "MISSING" end')
if [ "$j2_stall_corr" = "false" ]; then
  common_test_pass "fixture (J2): tags.stall_corroborated == false when no commit landed inside the window (VERIFY 3b)"
else
  common_test_fail "fixture (J2): expected tags.stall_corroborated == false, got $j2_stall_corr"
fi
j2_what_happened=$(echo "$j2_entry" | jq -r '.what_happened // ""')
if echo "$j2_what_happened" | grep -q "none found"; then
  common_test_pass "fixture (J2): what_happened carries the explicit no-corroborating-signal phrasing"
else
  common_test_fail "fixture (J2): expected the no-corroborating-signal phrasing in what_happened, got: $j2_what_happened"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (J3): the strand variant -- a stranded lock fixture (identical shape to
# stranded_suspected's own T1 case: live holder pid, stale heartbeat, quiescent task directory)
# combined with the RECOVERY_DECLINED path. Proves tags.stranded_corroborated and
# tags.stall_corroborated are independent at the record site, exactly as the emitted fields are.
#
# Deliberately MULTI-TASK engine (no --loop-guard-file, mirroring T1's own setup exactly) rather
# than the single-task engine I/I2/J1/J2 use: WORK (b)'s unconditional, engine-agnostic
# `orchestrate-loop-guard-init.sh --clear-pending "$TASK_DIR"` call (fired early, before this
# arm ever runs) REWRITES a pre-existing ${TASK_DIR}/.orchestrator-loop-guard file on every
# postflight invocation, which would bump its mtime to "now" and defeat artifact quiescence
# before the arm-local probe ever ran -- a single-task-loop-guard-file dispatch can therefore
# never legitimately observe stranded_corroborated=true at the record site. `--clear-pending` is
# a safe no-op when the file never existed in the first place (exactly T1's own precondition),
# which is why T1 omits --loop-guard-file too. This is a structural property of the production
# script, not a fixture bug to work around by backdating .orchestrator-loop-guard.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (J3): stranded lock fixture -> tags.stranded_corroborated=true, stall_corroborated=false"
setup_sandbox
stub_agent_file general-implementation-agent
mkdir -p "$WORKDIR/specs/918_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 918, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #918 -- VERIFY(3) strand-corroborated fixture", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
# Deliberately AFTER commit_fixture, like T1: this task directory is never staged/committed.
write_lock_fixture "$WORKDIR/specs/918_candidate" 918 "sess_918" 120
write_session_registry_fixture "sess_918" "$$" "[918]" 120
echo "old, never touched since" > "$WORKDIR/specs/918_candidate/old.md"
touch -d "$(minutes_ago_iso 120)" "$WORKDIR/specs/918_candidate/old.md"
cat > "$WORKDIR/specs/918_candidate/.return-meta.json" <<'EOF'
{"status":"in_progress","dispatch_seq":5,"artifacts":[]}
EOF
# Backdate, exactly like old.md above: the artifact-quiescence leg of dispatch-strand-probe.sh's
# measured conjunction treats ANY regular file under the task directory with a recent mtime as
# live evidence (it excludes only .lock/ and .dispatch/), so a freshly-written .return-meta.json
# at "now" would defeat quiescence and force verdict=live regardless of the lock/session fixture
# above.
touch -d "$(minutes_ago_iso 120)" "$WORKDIR/specs/918_candidate/.return-meta.json"
# --dispatch-start-ts must be OLDER than the backdated mtime above (125 min ago vs. its 120),
# never "now - 5" as in the other RECOVERY_DECLINED fixtures: orchestrate-recover-outcome.sh
# treats .return-meta.json as META_STALE (a different, non-RECOVERY_DECLINED case arm entirely)
# whenever its mtime is OLDER than window_start (== --dispatch-start-ts verbatim). Mirrors the
# real stranded scenario this fixture models: the agent wrote .return-meta.json near the start
# of a dispatch that began well in the past, then never touched it again.
j3_window_start=$(( $(now_ts) - 125 * 60 ))
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_918.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"918": 5}, "dispatch_start_ts": {}}
EOF
run_sut specs/918_candidate --session sess_918 --phase implement --task-type general \
  --agent general-implementation-agent \
  --dispatch-seq 5 --dispatch-start-ts "$j3_window_start" 918

j3_recovery_declined=$(jq '.detected_defects | map(select(.defect_class == "RECOVERY_DECLINED")) | length' \
  "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_918.json" 2>/dev/null)
if [ "$j3_recovery_declined" = "1" ]; then
  common_test_pass "fixture (J3): exactly one RECOVERY_DECLINED defect row recorded"
else
  common_test_fail "fixture (J3): expected exactly 1 RECOVERY_DECLINED defect, got $j3_recovery_declined"
fi
j3_entry=$(jq -s '[.[] | select(.class == "orchestration defect")][0]' "$WORKDIR/specs/918_candidate/issues.jsonl" 2>/dev/null)
j3_severity=$(echo "$j3_entry" | jq -r '.severity // "MISSING"')
if [ "$j3_severity" = "blocking" ]; then
  common_test_pass "fixture (J3): issues.jsonl entry severity stays blocking (annotation discriminates, does not reclassify)"
else
  common_test_fail "fixture (J3): expected severity=blocking, got $j3_severity"
fi
j3_strand_corr=$(echo "$j3_entry" | jq -r 'if (.tags | has("stranded_corroborated")) then (.tags.stranded_corroborated | tostring) else "MISSING" end')
if [ "$j3_strand_corr" = "true" ]; then
  common_test_pass "fixture (J3): tags.stranded_corroborated == true for a stranded lock fixture"
else
  common_test_fail "fixture (J3): expected tags.stranded_corroborated == true, got $j3_strand_corr"
fi
j3_stall_corr=$(echo "$j3_entry" | jq -r 'if (.tags | has("stall_corroborated")) then (.tags.stall_corroborated | tostring) else "MISSING" end')
if [ "$j3_stall_corr" = "false" ]; then
  common_test_pass "fixture (J3): tags.stall_corroborated == false alongside stranded_corroborated=true (the two annotations are independent, exactly as the emitted fields are)"
else
  common_test_fail "fixture (J3): expected tags.stall_corroborated == false, got $j3_stall_corr"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# VERIFY (4): non-widening pin. Enforces the two on-the-record DELIBERATE NON-WIDENING rulings
# (stall_suspected must stay commit-gated and never ORed against a stale dispatch_seq;
# stranded_suspected must stay a lexically separate field, never an added disjunct) by grepping
# the CANONICAL block's own lines (the few lines immediately following its own
# `..._suspected=false` assignment), never a bare whole-file grep -- a whole-file grep would also
# match Fixture (J1) above's deliberate, plan-directed reuse of the IDENTICAL stall conjunction
# text at the RECOVERY_DECLINED record site (Phase 3's rd_stall_* computation), which is a
# sanctioned CONSUMER of the signal, not a widening of the canonical trigger, and must not make
# this pin flaky. This test must be updated only alongside an explicit decision to revise either
# ruling -- never to make a widening change pass.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "VERIFY (4): stall_suspected's and stranded_suspected's canonical trigger expressions are unwidened"
stall_canonical_block=$(sed -n '/^stall_suspected=false$/,+6p' "$SUT_SRC" | sed ':a;N;$!ba;s/\\\n[ \t]*/ /g' | tr -s ' ')
stall_trigger_count=$(echo "$stall_canonical_block" | grep -o -F \
  '{ [ "$phase" = "implement" ] || [ "$phase" = "plan" ]; } && [ "$have_outcome" != "true" ] && [ "$dispatch_start_ts" != "9999999999" ]' \
  | wc -l)
if [ "$stall_trigger_count" = "1" ]; then
  common_test_pass "VERIFY (4): stall_suspected's canonical trigger expression is present verbatim exactly once in its own block"
else
  common_test_fail "VERIFY (4): expected stall_suspected's canonical trigger expression exactly once in its own block, got $stall_trigger_count"
fi
stranded_canonical_block=$(sed -n '/^stranded_suspected=false$/,+6p' "$SUT_SRC" | sed ':a;N;$!ba;s/\\\n[ \t]*/ /g' | tr -s ' ')
stranded_trigger_count=$(echo "$stranded_canonical_block" | grep -o -F \
  '[ "$have_outcome" != "true" ] && [ "$dispatch_start_ts" != "9999999999" ] && [ "$strand_probe_verdict" = "stranded" ]' \
  | wc -l)
if [ "$stranded_trigger_count" = "1" ]; then
  common_test_pass "VERIFY (4): stranded_suspected's canonical trigger expression is present verbatim exactly once in its own block"
else
  common_test_fail "VERIFY (4): expected stranded_suspected's canonical trigger expression exactly once in its own block, got $stranded_trigger_count"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (D): a "researched" outcome whose claimed report artifact does not exist on disk.
# verdict=failed, task status never advances to researched, one ARTIFACTS_MISSING_ON_SUCCESS
# defect, report_missing=true.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (D): researched outcome with a nonexistent report file is refused"
setup_sandbox
mkdir -p "$WORKDIR/specs/920_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 920, "project_name": "candidate", "task_type": "general", "status": "researching", "description": "candidate #920 -- nonexistent report fixture", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/920_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/920_candidate/.return-meta.json" <<'EOF'
{"status":"researched","dispatch_seq":1,"artifacts":[{"type":"report","path":"specs/920_candidate/reports/01_x-report.md","summary":"y"}],"metadata":{}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/920_candidate --session sess_920 --phase research --task-type general \
  --agent general-research-agent --loop-guard-file specs/920_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 920

if [ "$(jqf '.verdict')" = "failed" ]; then
  common_test_pass "fixture (D): verdict=failed for a nonexistent report file"
else
  common_test_fail "fixture (D): expected verdict=failed, got: $LAST_STDOUT ($LAST_STDERR)"
fi
new_status_920=$(jq -r --argjson n 920 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_920" = "researching" ]; then
  common_test_pass "fixture (D): task status never advanced to researched"
else
  common_test_fail "fixture (D): expected status to remain researching, got: $new_status_920"
fi
d_defect_count=$(jq '.detected_defects | map(select(.defect_class == "ARTIFACTS_MISSING_ON_SUCCESS")) | length' \
  "$WORKDIR/specs/920_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$d_defect_count" = "1" ]; then
  common_test_pass "fixture (D): exactly one ARTIFACTS_MISSING_ON_SUCCESS defect recorded"
else
  common_test_fail "fixture (D): expected exactly 1 ARTIFACTS_MISSING_ON_SUCCESS defect, got $d_defect_count"
fi
if [ "$(jqf '.report_missing')" = "true" ]; then
  common_test_pass "fixture (D): report_missing=true"
else
  common_test_fail "fixture (D): expected report_missing=true, got: $(jqf '.report_missing')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (E): a "researched" outcome whose claimed report artifact exists but is EMPTY (0
# bytes). Same assertions as (D) -- an empty file is not a usable report.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (E): researched outcome with an empty report file is refused"
setup_sandbox
mkdir -p "$WORKDIR/specs/921_candidate/reports"
: > "$WORKDIR/specs/921_candidate/reports/01_x-report.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 921, "project_name": "candidate", "task_type": "general", "status": "researching", "description": "candidate #921 -- empty report fixture", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/921_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/921_candidate/.return-meta.json" <<'EOF'
{"status":"researched","dispatch_seq":1,"artifacts":[{"type":"report","path":"specs/921_candidate/reports/01_x-report.md","summary":"y"}],"metadata":{}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/921_candidate --session sess_921 --phase research --task-type general \
  --agent general-research-agent --loop-guard-file specs/921_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 921

if [ "$(jqf '.verdict')" = "failed" ]; then
  common_test_pass "fixture (E): verdict=failed for an empty report file"
else
  common_test_fail "fixture (E): expected verdict=failed, got: $LAST_STDOUT ($LAST_STDERR)"
fi
new_status_921=$(jq -r --argjson n 921 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_921" = "researching" ]; then
  common_test_pass "fixture (E): task status never advanced to researched"
else
  common_test_fail "fixture (E): expected status to remain researching, got: $new_status_921"
fi
e_defect_count=$(jq '.detected_defects | map(select(.defect_class == "ARTIFACTS_MISSING_ON_SUCCESS")) | length' \
  "$WORKDIR/specs/921_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$e_defect_count" = "1" ]; then
  common_test_pass "fixture (E): exactly one ARTIFACTS_MISSING_ON_SUCCESS defect recorded"
else
  common_test_fail "fixture (E): expected exactly 1 ARTIFACTS_MISSING_ON_SUCCESS defect, got $e_defect_count"
fi
if [ "$(jqf '.report_missing')" = "true" ]; then
  common_test_pass "fixture (E): report_missing=true"
else
  common_test_fail "fixture (E): expected report_missing=true, got: $(jqf '.report_missing')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (F): regression guard -- a genuine, non-empty report file plus a valid
# .return-meta.json still yields verdict=ok, status->researched, report_missing=false, and the
# artifact gets linked.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (F): a real non-empty report still transitions to researched (regression guard)"
setup_sandbox
mkdir -p "$WORKDIR/specs/922_candidate/reports"
echo "real findings" > "$WORKDIR/specs/922_candidate/reports/01_x-report.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 922, "project_name": "candidate", "task_type": "general", "status": "researching", "description": "candidate #922 -- regression guard fixture", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/922_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/922_candidate/.return-meta.json" <<'EOF'
{"status":"researched","dispatch_seq":1,"artifacts":[{"type":"report","path":"specs/922_candidate/reports/01_x-report.md","summary":"real findings"}],"metadata":{}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/922_candidate --session sess_922 --phase research --task-type general \
  --agent general-research-agent --loop-guard-file specs/922_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 922

if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "fixture (F): verdict=ok for a genuine non-empty report"
else
  common_test_fail "fixture (F): expected verdict=ok, got: $LAST_STDOUT ($LAST_STDERR)"
fi
new_status_922=$(jq -r --argjson n 922 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_922" = "researched" ]; then
  common_test_pass "fixture (F): task status advanced to researched"
else
  common_test_fail "fixture (F): expected status=researched, got: $new_status_922"
fi
f_defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/922_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$f_defect_count" = "0" ]; then
  common_test_pass "fixture (F): zero defects recorded for a genuine success"
else
  common_test_fail "fixture (F): expected 0 detected_defects, got $f_defect_count"
fi
if [ "$(jqf '.report_missing')" = "false" ]; then
  common_test_pass "fixture (F): report_missing=false"
else
  common_test_fail "fixture (F): expected report_missing=false, got: $(jqf '.report_missing')"
fi
linked_report_922=$(jq -r --argjson n 922 '.active_projects[] | select(.project_number == $n) | .artifacts // [] | map(select(.type == "report")) | .[0].path // ""' "$WORKDIR/specs/state.json")
if [ "$linked_report_922" = "specs/922_candidate/reports/01_x-report.md" ]; then
  common_test_pass "fixture (F): the report was linked into state.json's artifacts"
else
  common_test_fail "fixture (F): expected the report linked, got: $linked_report_922"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Invariant: the 9999999999 sentinel is literal and shared across the two gate scripts
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Invariant: 9999999999 fail-closed sentinel is the same literal in both scripts"
sentinel_count_1=$(grep -c 9999999999 "$CORE_DIR/orchestrate-cycle-postflight.sh")
sentinel_count_2=$(grep -c 9999999999 "$CORE_DIR/orchestrate-recover-outcome.sh")
if [ "$sentinel_count_1" -ge 1 ] && [ "$sentinel_count_2" -ge 1 ]; then
  common_test_pass "invariant: 9999999999 sentinel present in both orchestrate-cycle-postflight.sh and orchestrate-recover-outcome.sh"
else
  common_test_fail "invariant: 9999999999 sentinel missing from one or both scripts (postflight=$sentinel_count_1, recover=$sentinel_count_2)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Invariant: the excursion advisory never changes exit code or verdict
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Invariant: modified_files-vs-file_scope excursion never changes exit code or verdict"
setup_sandbox
mkdir -p "$WORKDIR/specs/707_candidate/summaries"
echo x > "$WORKDIR/specs/707_candidate/summaries/01_x-summary.md"
# The excursion path is created as a REAL on-disk file and committed into the fixture's own
# baseline (v1), then modified (v2) before the SUT runs, so there is a genuine uncommitted change
# for the SUT's commit to either carry or drop. A fixture that merely NAMES a never-created path
# in modified_files cannot distinguish pre-fix from post-fix behaviour: git-commit-scoped.sh's
# own pre-existing unmatched-pathspec tolerance already drops a nonexistent path today regardless
# of any file_scope filtering, so the assertions below would pass even unfiltered.
mkdir -p "$WORKDIR/completely/unrelated"
echo v1 > "$WORKDIR/completely/unrelated/excursion.sh"
( cd "$WORKDIR" && git add completely/unrelated/excursion.sh )
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 707, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #707", "dependencies": [], "file_scope": ["specs/707_candidate/"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
echo v2 > "$WORKDIR/completely/unrelated/excursion.sh"
# The in-scope summary file is likewise given a genuine post-baseline content change (v1 -> y2),
# so the "in-scope path IS committed" assertion below is a real present/absent distinction rather
# than a tautology that would hold even with content byte-identical to the baseline commit.
echo y2 > "$WORKDIR/specs/707_candidate/summaries/01_x-summary.md"
cat > "$WORKDIR/specs/707_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/707_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/707_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/707_candidate/summaries/01_x-summary.md","completely/unrelated/excursion.sh"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/707_candidate --session sess_707 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/707_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 707

if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "invariant: an excursion outside file_scope still exits 0 with verdict=ok (detection only)"
else
  common_test_fail "invariant: excursion changed exit code or verdict — exit=$LAST_EXIT, verdict=$(jqf '.verdict')"
fi
if echo "$LAST_STDERR" | grep -q "ADVISORY.*excursion.sh"; then
  common_test_pass "invariant: the excursion is actually logged (the check is not silently inert)"
else
  common_test_fail "invariant: no ADVISORY excursion notice found in stderr: $LAST_STDERR"
fi
committed_files_707=$(cd "$WORKDIR" && git show --name-only --format= HEAD)
if echo "$committed_files_707" | grep -qx "completely/unrelated/excursion.sh"; then
  common_test_fail "invariant: excursion path was committed despite being outside declared file_scope: $committed_files_707"
else
  common_test_pass "invariant: excursion path was NOT staged into the commit (dropped, not committed)"
fi
if echo "$committed_files_707" | grep -qx "specs/707_candidate/summaries/01_x-summary.md"; then
  common_test_pass "invariant: the in-scope summary file was committed"
else
  common_test_fail "invariant: in-scope summary file missing from commit contents: $committed_files_707"
fi
dirty_707=$(cd "$WORKDIR" && git status --porcelain -- completely/unrelated/excursion.sh)
if [ -n "$dirty_707" ]; then
  common_test_pass "invariant: the dropped excursion path remains dirty on disk afterwards (left for manual review, not lost)"
else
  common_test_fail "invariant: the dropped excursion path is unexpectedly clean on disk — change may have been lost rather than merely left uncommitted"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Engine-written-state allowlist: specs/events.jsonl is neither advised as an excursion nor
# dropped by WORK (i), while a genuine excursion in the SAME run is still caught exactly as
# above -- the paired admission/non-regression proof for WORK (h)'s shared-library splice.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Engine-written-state allowlist: specs/events.jsonl admitted, genuine excursion still caught"
setup_sandbox
mkdir -p "$WORKDIR/specs/719_candidate/summaries"
echo x > "$WORKDIR/specs/719_candidate/summaries/01_x-summary.md"
mkdir -p "$WORKDIR/completely/unrelated"
echo v1 > "$WORKDIR/completely/unrelated/excursion.sh"
( cd "$WORKDIR" && git add completely/unrelated/excursion.sh )
# A tracked, committed baseline specs/events.jsonl -- the engine-written store every dispatch's
# lifecycle appends to. Declared file_scope deliberately omits it (and never could legitimately
# include it): admission must come from the shared allowlist alone.
echo '{"event":"baseline"}' > "$WORKDIR/specs/events.jsonl"
( cd "$WORKDIR" && git add specs/events.jsonl )
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 719, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #719", "dependencies": [], "file_scope": ["specs/719_candidate/"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
echo v2 > "$WORKDIR/completely/unrelated/excursion.sh"
echo y2 > "$WORKDIR/specs/719_candidate/summaries/01_x-summary.md"
# Baseline content before the dispatch's own dirtying, captured so the delta assertion below
# can tell this task's own dirtying apart from any mid-run append the harness's own collaborator
# scripts might make (skill_postflight_update's events-append.sh call), per the plan's own
# caution against asserting mere presence when the store is shared/appended-to elsewhere.
events_before_719="$(cat "$WORKDIR/specs/events.jsonl")"
echo '{"event":"dirtied-by-dispatch"}' >> "$WORKDIR/specs/events.jsonl"
events_after_dirty_719="$(cat "$WORKDIR/specs/events.jsonl")"
cat > "$WORKDIR/specs/719_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/719_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/719_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/719_candidate/summaries/01_x-summary.md","specs/events.jsonl","completely/unrelated/excursion.sh"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/719_candidate --session sess_719 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/719_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 719

if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "events.jsonl admission: exits 0 with verdict=ok, same as the unfiltered excursion-only case"
else
  common_test_fail "events.jsonl admission: expected exit 0 verdict=ok, got exit=$LAST_EXIT verdict=$(jqf '.verdict')"
fi
if echo "$LAST_STDERR" | grep -q "ADVISORY.*events\.jsonl"; then
  common_test_fail "events.jsonl admission: specs/events.jsonl was named in an ADVISORY excursion line (should be silently admitted): $LAST_STDERR"
else
  common_test_pass "events.jsonl admission: specs/events.jsonl is NOT named in any ADVISORY excursion line"
fi
if echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED.*events\.jsonl"; then
  common_test_fail "events.jsonl admission: specs/events.jsonl was named in an EXCURSION DROPPED line at WORK (i) (should be silently admitted): $LAST_STDERR"
else
  common_test_pass "events.jsonl admission: specs/events.jsonl is NOT named in any EXCURSION DROPPED line"
fi
if echo "$LAST_STDERR" | grep -q "ADVISORY.*excursion\.sh"; then
  common_test_pass "events.jsonl admission: the genuine excursion (excursion.sh) is STILL reported as an ADVISORY excursion in the same run"
else
  common_test_fail "events.jsonl admission: expected excursion.sh to still be flagged ADVISORY in stderr: $LAST_STDERR"
fi
committed_files_719=$(cd "$WORKDIR" && git show --name-only --format= HEAD)
if echo "$committed_files_719" | grep -qx "specs/events.jsonl"; then
  common_test_pass "events.jsonl admission: specs/events.jsonl IS present in the resulting commit"
else
  common_test_fail "events.jsonl admission: specs/events.jsonl missing from commit contents: $committed_files_719"
fi
events_committed_blob_719="$(cd "$WORKDIR" && git show HEAD:specs/events.jsonl 2>/dev/null)"
if [ "$events_committed_blob_719" = "$events_after_dirty_719" ]; then
  common_test_pass "events.jsonl admission: the committed blob matches exactly what this dispatch dirtied (no mid-run append from the harness's own collaborators confounding the delta)"
elif [ "$events_committed_blob_719" != "$events_before_719" ] && echo "$events_committed_blob_719" | grep -qF "dirtied-by-dispatch"; then
  common_test_pass "events.jsonl admission: the committed blob contains this dispatch's own dirtying line (interleaved with additional lines the harness's own collaborators appended mid-run -- the expected, known consequence of committing a shared append-only store, not a defect)"
else
  common_test_fail "events.jsonl admission: committed blob does not contain this dispatch's own dirtying line at all: <<<${events_committed_blob_719}>>>"
fi
if echo "$committed_files_719" | grep -qx "completely/unrelated/excursion.sh"; then
  common_test_fail "events.jsonl admission: the genuine excursion path was committed despite being outside declared file_scope: $committed_files_719"
else
  common_test_pass "events.jsonl admission: the genuine excursion path was NOT staged into the commit (dropped, not committed)"
fi
dirty_719=$(cd "$WORKDIR" && git status --porcelain -- completely/unrelated/excursion.sh)
if [ -n "$dirty_719" ]; then
  common_test_pass "events.jsonl admission: the dropped excursion path remains dirty on disk afterwards"
else
  common_test_fail "events.jsonl admission: the dropped excursion path is unexpectedly clean on disk"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fail-open: an empty declared file_scope commits every reported modified_files entry, unfiltered
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fail-open: an empty declared file_scope commits every reported modified_files entry, unfiltered"
setup_sandbox
mkdir -p "$WORKDIR/specs/712_candidate/summaries"
echo x > "$WORKDIR/specs/712_candidate/summaries/01_x-summary.md"
mkdir -p "$WORKDIR/some/source/path"
echo v1 > "$WORKDIR/some/source/path/file.sh"
( cd "$WORKDIR" && git add some/source/path/file.sh )
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 712, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #712", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
echo v2 > "$WORKDIR/some/source/path/file.sh"
cat > "$WORKDIR/specs/712_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/712_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/712_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/712_candidate/summaries/01_x-summary.md","some/source/path/file.sh"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/712_candidate --session sess_712 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/712_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 712

if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "fail-open: exit 0 and verdict=ok for an empty declared file_scope"
else
  common_test_fail "fail-open: expected exit 0 / verdict=ok, got exit=$LAST_EXIT verdict=$(jqf '.verdict')"
fi
# The reported source file is carried by the leftover-work commit, which precedes the
# completion commit.
committed_712=$(cd "$WORKDIR" && git log -1 --name-only --format= --grep='land leftover implementation work')
if echo "$committed_712" | grep -qx "some/source/path/file.sh"; then
  common_test_pass "fail-open: the reported modified_files entry was committed unfiltered (empty file_scope means no excursion filtering runs at all)"
else
  common_test_fail "fail-open: expected some/source/path/file.sh in the commit, got: $committed_712"
fi
if echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED"; then
  common_test_fail "fail-open: unexpected EXCURSION DROPPED warning for an empty declared file_scope: $LAST_STDERR"
else
  common_test_pass "fail-open: zero EXCURSION DROPPED warnings for an empty declared file_scope"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Predicate-parity pinning (site 1's compute_scope_excursions now delegates to the shared
# scripts/lib/containment-predicate-lib.sh predicate instead of a bare jq startswith filter): a
# genuine out-of-territory path is still dropped/warned/left on disk, and the malformed-scope
# guard that replaces jq's accidental type-error fallback keeps fail-open intact for every one
# of the shapes the pre-existing length>0 guard alone cannot reject on its own -- an absent
# file_scope key, an empty array (already covered above, re-pinned here against the new
# delegation specifically), a non-array JSON value, and an array holding a non-string member.
# ═══════════════════════════════════════════════════════════════════════════════════════════════

common_test_info "Predicate parity: a genuine out-of-territory path is still dropped/warned/left on disk"
setup_sandbox
mkdir -p "$WORKDIR/specs/720_candidate/summaries"
echo x > "$WORKDIR/specs/720_candidate/summaries/01_x-summary.md"
mkdir -p "$WORKDIR/completely/unrelated"
echo v1 > "$WORKDIR/completely/unrelated/excursion2.sh"
( cd "$WORKDIR" && git add completely/unrelated/excursion2.sh )
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 720, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #720", "dependencies": [], "file_scope": ["some/unrelated/declared.sh"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
echo v2 > "$WORKDIR/completely/unrelated/excursion2.sh"
cat > "$WORKDIR/specs/720_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/720_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/720_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/720_candidate/summaries/01_x-summary.md","completely/unrelated/excursion2.sh"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/720_candidate --session sess_720 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/720_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 720

if echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED.*excursion2\.sh"; then
  common_test_pass "predicate parity: genuine excursion still produces an EXCURSION DROPPED line"
else
  common_test_fail "predicate parity: expected an EXCURSION DROPPED line naming excursion2.sh: $LAST_STDERR"
fi
committed_720=$(cd "$WORKDIR" && git log -1 --name-only --format= --grep='land leftover implementation work')
if echo "$committed_720" | grep -qx "completely/unrelated/excursion2.sh"; then
  common_test_fail "predicate parity: excursion2.sh was unexpectedly committed: $committed_720"
else
  common_test_pass "predicate parity: excursion2.sh was NOT staged into the commit"
fi
dirty_720=$(cd "$WORKDIR" && git status --porcelain -- completely/unrelated/excursion2.sh)
if [ -n "$dirty_720" ]; then
  common_test_pass "predicate parity: the dropped excursion remains dirty on disk afterwards (left for review)"
else
  common_test_fail "predicate parity: the dropped excursion is unexpectedly clean on disk"
fi

# run_phase3_failopen_shape <shape_label> <state_json> <task_num> -- shared body for the four
# malformed/absent-scope shapes below. Each asserts the SAME observable: the reported
# modified_files entry commits unfiltered via the leftover-work commit, and no EXCURSION
# DROPPED line appears -- because every one of these four shapes must leave
# compute_scope_excursions's classification disabled entirely (either the pre-existing
# length>0 guard skips the branch outright, or the malformed-scope guard inside it does).
run_phase3_failopen_shape() {
  local shape_label="$1" state_json="$2" task_num="$3"
  setup_sandbox
  mkdir -p "$WORKDIR/specs/${task_num}_candidate/summaries"
  echo x > "$WORKDIR/specs/${task_num}_candidate/summaries/01_x-summary.md"
  mkdir -p "$WORKDIR/some/source/path"
  echo v1 > "$WORKDIR/some/source/path/file.sh"
  ( cd "$WORKDIR" && git add some/source/path/file.sh )
  printf '%s' "$state_json" > "$STATE_FILE"
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  commit_fixture
  echo v2 > "$WORKDIR/some/source/path/file.sh"
  cat > "$WORKDIR/specs/${task_num}_candidate/.orchestrator-loop-guard" <<EOF
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
  cat > "$WORKDIR/specs/${task_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${task_num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/${task_num}_candidate/summaries/01_x-summary.md","some/source/path/file.sh"]}
EOF
  local window_start
  window_start=$(( $(now_ts) - 5 ))
  run_sut "specs/${task_num}_candidate" --session "sess_${task_num}" --phase implement --task-type general \
    --agent general-implementation-agent --loop-guard-file "specs/${task_num}_candidate/.orchestrator-loop-guard" \
    --dispatch-seq 1 --dispatch-start-ts "$window_start" "$task_num"

  local committed
  committed="$(cd "$WORKDIR" && git log -1 --name-only --format= --grep='land leftover implementation work')"
  if echo "$committed" | grep -qx "some/source/path/file.sh" && ! echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED"; then
    common_test_pass "predicate parity fail-open (${shape_label} file_scope): the modified_files entry still commits unfiltered, no EXCURSION DROPPED"
  else
    common_test_fail "predicate parity fail-open (${shape_label} file_scope): expected file.sh committed and no EXCURSION DROPPED; got committed='${committed}' stderr='${LAST_STDERR}'"
  fi
}

run_phase3_failopen_shape "missing key" \
  '{"next_project_number": 2, "active_projects": [{"project_number": 722, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #722", "dependencies": []}]}' \
  722
run_phase3_failopen_shape "empty array" \
  '{"next_project_number": 2, "active_projects": [{"project_number": 723, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #723", "dependencies": [], "file_scope": []}]}' \
  723
run_phase3_failopen_shape "non-array value" \
  '{"next_project_number": 2, "active_projects": [{"project_number": 724, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #724", "dependencies": [], "file_scope": "not-an-array"}]}' \
  724
run_phase3_failopen_shape "array with non-string member" \
  '{"next_project_number": 2, "active_projects": [{"project_number": 725, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #725", "dependencies": [], "file_scope": ["some/declared/path.sh", 123]}]}' \
  725

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Extension-manifest widening at site 1 (Phase 4): compute_scope_excursions admits a touched
# extension's own manifest.json whenever modified_files also names a path under that same
# extension's scripts/ tree (scripts/deprecated/ excluded), mirroring git-commit-phase.sh's own
# Containment Self-Check splice of the same name (Site 2).
# ═══════════════════════════════════════════════════════════════════════════════════════════════

common_test_info "Extension-manifest widening: a touched extension's manifest.json is admitted alongside its own scripts/ path"
setup_sandbox
mkdir -p "$WORKDIR/specs/726_candidate/summaries"
echo x > "$WORKDIR/specs/726_candidate/summaries/01_x-summary.md"
mkdir -p "$WORKDIR/agent-system/extensions/foo/scripts/lib"
echo "orig z" > "$WORKDIR/agent-system/extensions/foo/scripts/lib/z.sh"
echo '{"name":"foo"}' > "$WORKDIR/agent-system/extensions/foo/manifest.json"
( cd "$WORKDIR" && git add agent-system/extensions/foo/scripts/lib/z.sh agent-system/extensions/foo/manifest.json )
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 726, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #726", "dependencies": [], "file_scope": ["agent-system/extensions/foo/scripts/lib/z.sh"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
echo "updated z" > "$WORKDIR/agent-system/extensions/foo/scripts/lib/z.sh"
echo '{"name":"foo","provides":{"scripts":["scripts/lib/z.sh"]}}' > "$WORKDIR/agent-system/extensions/foo/manifest.json"
cat > "$WORKDIR/specs/726_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/726_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/726_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/726_candidate/summaries/01_x-summary.md","agent-system/extensions/foo/scripts/lib/z.sh","agent-system/extensions/foo/manifest.json"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/726_candidate --session sess_726 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/726_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 726

committed_726=$(cd "$WORKDIR" && git log -1 --name-only --format= --grep='land leftover implementation work')
if echo "$committed_726" | grep -qx "agent-system/extensions/foo/manifest.json" \
  && ! echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED.*foo/manifest\.json"; then
  common_test_pass "extension-manifest widening: foo/manifest.json admitted alongside its own scripts/ path, no EXCURSION DROPPED"
else
  common_test_fail "extension-manifest widening: expected foo/manifest.json committed, no EXCURSION DROPPED; got committed='$committed_726' stderr='$LAST_STDERR'"
fi

common_test_info "Extension-manifest widening: a scripts/deprecated/ path does NOT admit the manifest"
setup_sandbox
mkdir -p "$WORKDIR/specs/727_candidate/summaries"
echo x > "$WORKDIR/specs/727_candidate/summaries/01_x-summary.md"
mkdir -p "$WORKDIR/agent-system/extensions/foo/scripts/deprecated"
echo "orig old" > "$WORKDIR/agent-system/extensions/foo/scripts/deprecated/old.sh"
echo '{"name":"foo"}' > "$WORKDIR/agent-system/extensions/foo/manifest.json"
( cd "$WORKDIR" && git add agent-system/extensions/foo/scripts/deprecated/old.sh agent-system/extensions/foo/manifest.json )
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 727, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #727", "dependencies": [], "file_scope": ["agent-system/extensions/foo/scripts/deprecated/old.sh"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
echo "updated old" > "$WORKDIR/agent-system/extensions/foo/scripts/deprecated/old.sh"
echo '{"name":"foo","note":"updated"}' > "$WORKDIR/agent-system/extensions/foo/manifest.json"
cat > "$WORKDIR/specs/727_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/727_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/727_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/727_candidate/summaries/01_x-summary.md","agent-system/extensions/foo/scripts/deprecated/old.sh","agent-system/extensions/foo/manifest.json"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/727_candidate --session sess_727 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/727_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 727

committed_727=$(cd "$WORKDIR" && git log -1 --name-only --format= --grep='land leftover implementation work')
if ! echo "$committed_727" | grep -qx "agent-system/extensions/foo/manifest.json" \
  && echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED.*foo/manifest\.json"; then
  common_test_pass "extension-manifest widening: a scripts/deprecated/ sibling does NOT admit the manifest -- still dropped and warned"
else
  common_test_fail "extension-manifest widening: expected foo/manifest.json dropped and warned; got committed='$committed_727' stderr='$LAST_STDERR'"
fi
if echo "$committed_727" | grep -qx "agent-system/extensions/foo/scripts/deprecated/old.sh"; then
  common_test_pass "extension-manifest widening: the declared deprecated/ path itself still commits normally"
else
  common_test_fail "extension-manifest widening: expected old.sh (declared in file_scope) to commit: $committed_727"
fi

common_test_info "Extension-manifest widening: a manifest.json with no sibling scripts/ path in modified_files is still dropped"
setup_sandbox
mkdir -p "$WORKDIR/specs/728_candidate/summaries"
echo x > "$WORKDIR/specs/728_candidate/summaries/01_x-summary.md"
mkdir -p "$WORKDIR/agent-system/extensions/foo"
echo '{"name":"foo"}' > "$WORKDIR/agent-system/extensions/foo/manifest.json"
( cd "$WORKDIR" && git add agent-system/extensions/foo/manifest.json )
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 728, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #728", "dependencies": [], "file_scope": ["some/unrelated/declared.sh"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
echo '{"name":"foo","note":"updated"}' > "$WORKDIR/agent-system/extensions/foo/manifest.json"
cat > "$WORKDIR/specs/728_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/728_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/728_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/728_candidate/summaries/01_x-summary.md","agent-system/extensions/foo/manifest.json"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/728_candidate --session sess_728 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/728_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 728

committed_728=$(cd "$WORKDIR" && git log -1 --name-only --format= --grep='land leftover implementation work')
if ! echo "$committed_728" | grep -qx "agent-system/extensions/foo/manifest.json" \
  && echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED.*foo/manifest\.json"; then
  common_test_pass "extension-manifest widening: a manifest.json with no sibling scripts/ path in modified_files is still dropped and warned"
else
  common_test_fail "extension-manifest widening: expected foo/manifest.json dropped and warned (no sibling scripts/ path); got committed='$committed_728' stderr='$LAST_STDERR'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Phase 5: Cross-Site Agreement Battery -- site 1 (compute_scope_excursions, driven end to end
# via a real dispatch fixture) and site 2 (git-commit-phase.sh's is_contained(), awk-extracted
# and evaluated in a subshell with file_scope_arr populated from the row's own declaration) must
# return the SAME verdict on every row below, including the trailing-slash directory entry, the
# boundary case (a declared entry that is a string prefix of a NON-child sibling path), a newly
# created file under a declared parent directory, the "/**" deep-glob prefix in all three of its
# admitted shapes plus one rejected sibling, the reverse ancestor-of-entry direction, and a
# genuinely unrelated path. The one documented divergence between this shared library and site
# 2 (Decision 3) -- a CANDIDATE path carrying a double trailing slash, which site 2 does not
# normalize -- is deliberately absent from this battery: it is unreachable from either site's
# real input (a modified_files/files_touched entry is always a concrete file path, never a
# directory with a trailing slash), so including it here would only pin an input neither site
# ever actually receives.
# ═══════════════════════════════════════════════════════════════════════════════════════════════

common_test_info "Cross-site agreement battery: site 1 and site 2 return the same verdict on every (declaration, candidate) pair"

CORE_GIT_COMMIT_PHASE_SRC="$CORE_DIR/git-commit-phase.sh"

# Extraction guard FIRST (Decision 6): assert the is_contained() body extracts non-empty and
# still contains its own characteristic loop, so a future rename or restructure at Site 2 fails
# this fixture loudly rather than letting every row below pass vacuously against an empty body.
SITE2_BODY="$(awk '/^      is_contained\(\) \{/{flag=1} flag{print} /^      \}$/{if(flag){exit}}' "$CORE_GIT_COMMIT_PHASE_SRC")"
if [ -n "$SITE2_BODY" ] && echo "$SITE2_BODY" | grep -qF 'for entry in "${file_scope_arr[@]}"'; then
  common_test_pass "cross-site battery: git-commit-phase.sh's is_contained() body extracted non-empty and contains its characteristic loop"
else
  common_test_fail "cross-site battery: EXTRACTION GUARD FAILED -- is_contained() body is empty or missing its characteristic loop; a future rename/restructure at Site 2 broke this fixture: <<<${SITE2_BODY}>>>"
fi

# site2_verdict <declared_entry> <candidate> -- evaluates the EXTRACTED is_contained() body
# (never a re-implementation) in a subshell with file_scope_arr populated from
# <declared_entry>. Echoes IN or OUT.
site2_verdict() {
  local declared_entry="$1" candidate="$2"
  (
    # shellcheck disable=SC2034 # consumed inside the eval'd is_contained() body below, invisible to static analysis
    file_scope_arr=("$declared_entry")
    eval "$SITE2_BODY"
    if is_contained "$candidate"; then
      echo "IN"
    else
      echo "OUT"
    fi
  )
}

# site1_verdict <declared_entry> <candidate> -- drives the REAL compute_scope_excursions path
# end to end via a full dispatch fixture (never a re-implementation): declares <declared_entry>
# as the task's sole file_scope member, reports <candidate> in modified_files alongside a
# baseline summary file, and reads back whether an EXCURSION DROPPED line named <candidate>.
# Echoes IN or OUT. Each call gets a fresh sandbox and a fresh task number so battery rows never
# collide with each other.
BATTERY_TASK_NUM=729
site1_verdict() {
  local declared_entry="$1" candidate="$2"
  BATTERY_TASK_NUM=$((BATTERY_TASK_NUM + 1))
  local task_num="$BATTERY_TASK_NUM"
  setup_sandbox
  mkdir -p "$WORKDIR/specs/${task_num}_candidate/summaries"
  echo x > "$WORKDIR/specs/${task_num}_candidate/summaries/01_x-summary.md"
  mkdir -p "$(dirname "$WORKDIR/$candidate")"
  echo "baseline" > "$WORKDIR/$candidate"
  ( cd "$WORKDIR" && git add "$candidate" )
  write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${task_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "battery candidate #${task_num}", "dependencies": [], "file_scope": ["${declared_entry}"]}]}
EOF
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  commit_fixture
  echo "modified" > "$WORKDIR/$candidate"
  cat > "$WORKDIR/specs/${task_num}_candidate/.orchestrator-loop-guard" <<EOF
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
  cat > "$WORKDIR/specs/${task_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${task_num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/${task_num}_candidate/summaries/01_x-summary.md","${candidate}"]}
EOF
  local window_start
  window_start=$(( $(now_ts) - 5 ))
  run_sut "specs/${task_num}_candidate" --session "sess_${task_num}" --phase implement --task-type general \
    --agent general-implementation-agent --loop-guard-file "specs/${task_num}_candidate/.orchestrator-loop-guard" \
    --dispatch-seq 1 --dispatch-start-ts "$window_start" "$task_num"
  if echo "$LAST_STDERR" | grep -qF "EXCURSION DROPPED: '${candidate}'"; then
    echo "OUT"
  else
    echo "IN"
  fi
}

# assert_battery_row <row_label> <declared_entry> <candidate> <expected: IN|OUT>
assert_battery_row() {
  local row_label="$1" declared_entry="$2" candidate="$3" expected="$4"
  local v1 v2
  v1="$(site1_verdict "$declared_entry" "$candidate")"
  v2="$(site2_verdict "$declared_entry" "$candidate")"
  if [ "$v1" = "$expected" ] && [ "$v2" = "$expected" ]; then
    common_test_pass "cross-site battery (${row_label}): declaration='${declared_entry}' candidate='${candidate}' -- both sites agree, verdict=${expected}"
  else
    common_test_fail "cross-site battery (${row_label}): declaration='${declared_entry}' candidate='${candidate}' expected=${expected} -- got site1=${v1} site2=${v2}"
  fi
}

assert_battery_row "exact match" "a/b/c.sh" "a/b/c.sh" "IN"
assert_battery_row "trailing-slash directory entry" "a/b/tests/" "a/b/tests/x.sh" "IN"
assert_battery_row "double-trailing-slash directory entry" "a/b//" "a/b/x.sh" "IN"
assert_battery_row "boundary: string-prefix-of-non-child-sibling" "a/b/scripts" "a/b/scripts-archive/x.sh" "OUT"
assert_battery_row "newly created file under declared parent" "a/b/" "a/b/newly-created.sh" "IN"
assert_battery_row "deep-glob base itself" "a/b/**" "a/b" "IN"
assert_battery_row "deep-glob direct child" "a/b/**" "a/b/x.sh" "IN"
assert_battery_row "deep-glob deep descendant" "a/b/**" "a/b/c/d/x.sh" "IN"
assert_battery_row "deep-glob rejected sibling" "a/b/**" "a/b-other/x.sh" "OUT"
assert_battery_row "ancestor-of-entry (reverse direction)" "a/b/c.sh" "a/b" "IN"
assert_battery_row "genuinely unrelated path" "a/b/c.sh" "x/y/z.sh" "OUT"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# specs/ carve-out: TASK_DIR/, TODO.md, state.json and the plan path are committed even when
# file_scope names none of them (the four carve-out appends sit outside the filtered loop)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "specs/ carve-out: TASK_DIR, TODO.md, state.json and the plan path are committed even when declared file_scope names none of them"
setup_sandbox
mkdir -p "$WORKDIR/specs/713_candidate/summaries" "$WORKDIR/specs/713_candidate/plans"
echo x > "$WORKDIR/specs/713_candidate/summaries/01_x-summary.md"
echo p1 > "$WORKDIR/specs/713_candidate/plans/01_plan.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 713, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #713", "dependencies": [], "file_scope": ["some/unrelated/source.sh"]}]}
EOF
# A deliberately STALE baseline TODO.md (not the usual bare "## Tasks" placeholder): this
# candidate's dispatch transitions status all the way to its terminus, at which point a
# regenerated TODO.md that no longer lists an active entry for it could coincidentally come back
# BYTE-IDENTICAL to a bare "## Tasks" baseline, making the commit-contents assertion below pass
# for the wrong reason (no real diff to detect). The stale marker line guarantees a genuine diff
# regardless of what the regenerated content turns out to be.
printf '## Tasks\n\nSTALE-PLACEHOLDER-not-regenerated-yet\n' > "$WORKDIR/specs/TODO.md"
commit_fixture
echo p2 > "$WORKDIR/specs/713_candidate/plans/01_plan.md"
cat > "$WORKDIR/specs/713_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/713_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/713_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/713_candidate/summaries/01_x-summary.md"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/713_candidate --session sess_713 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/713_candidate/.orchestrator-loop-guard \
  --plan-path specs/713_candidate/plans/01_plan.md \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 713

if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "carve-out: exit 0 and verdict=ok"
else
  common_test_fail "carve-out: expected exit 0 / verdict=ok, got exit=$LAST_EXIT verdict=$(jqf '.verdict')"
fi
committed_713=$(cd "$WORKDIR" && git show --name-only --format= HEAD)
if echo "$committed_713" | grep -qx "specs/713_candidate/.return-meta.json"; then
  common_test_pass "carve-out: the task's own directory (.return-meta.json) was committed despite file_scope naming none of it"
else
  common_test_fail "carve-out: expected specs/713_candidate/.return-meta.json in the commit, got: $committed_713"
fi
if echo "$committed_713" | grep -qx "specs/state.json"; then
  common_test_pass "carve-out: state.json was committed despite file_scope naming none of it"
else
  common_test_fail "carve-out: expected specs/state.json in the commit, got: $committed_713"
fi
if echo "$committed_713" | grep -qx "specs/TODO.md"; then
  common_test_pass "carve-out: TODO.md was committed despite file_scope naming none of it"
else
  common_test_fail "carve-out: expected specs/TODO.md in the commit, got: $committed_713"
fi
if echo "$committed_713" | grep -qx "specs/713_candidate/plans/01_plan.md"; then
  common_test_pass "carve-out: the plan path was committed despite file_scope naming none of it"
else
  common_test_fail "carve-out: expected specs/713_candidate/plans/01_plan.md in the commit, got: $committed_713"
fi
if echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED"; then
  common_test_fail "carve-out: unexpected EXCURSION DROPPED warning — the carve-out paths are never tested against file_scope: $LAST_STDERR"
else
  common_test_pass "carve-out: zero EXCURSION DROPPED warnings (the carve-out paths never entered modified_files, so none could be dropped)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# All-entries-dropped edge: every modified_files entry is an excursion, so stage_paths reduces to
# just the specs/ carve-out entries -- must still commit cleanly (no V3/V6 refusal)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "All-entries-dropped edge: every reported modified_files entry is an excursion; stage_paths reduces to the specs/ carve-out alone"
setup_sandbox
mkdir -p "$WORKDIR/specs/714_candidate/summaries"
echo x > "$WORKDIR/specs/714_candidate/summaries/01_x-summary.md"
mkdir -p "$WORKDIR/completely/unrelated2"
echo v1 > "$WORKDIR/completely/unrelated2/excursion2.sh"
( cd "$WORKDIR" && git add completely/unrelated2/excursion2.sh )
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 714, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #714", "dependencies": [], "file_scope": ["some/other/unrelated-scope.sh"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
echo v2 > "$WORKDIR/completely/unrelated2/excursion2.sh"
before_head_714=$(cd "$WORKDIR" && git rev-parse HEAD)
cat > "$WORKDIR/specs/714_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/714_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/714_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["completely/unrelated2/excursion2.sh"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/714_candidate --session sess_714 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/714_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 714

if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "all-dropped: exit 0 and verdict=ok even when every reported entry is dropped"
else
  common_test_fail "all-dropped: expected exit 0 / verdict=ok, got exit=$LAST_EXIT verdict=$(jqf '.verdict')"
fi
after_head_714=$(cd "$WORKDIR" && git rev-parse HEAD)
if [ "$before_head_714" != "$after_head_714" ]; then
  common_test_pass "all-dropped: a commit was still created from the specs/ carve-out alone (HEAD advanced, no V3/V6 refusal)"
else
  common_test_fail "all-dropped: HEAD did not advance -- the commit was refused or skipped when it should have proceeded on the carve-out alone"
fi
if echo "$LAST_STDERR" | grep -q "WARNING: commit failed"; then
  common_test_fail "all-dropped: unexpected commit-failed warning: $LAST_STDERR"
else
  common_test_pass "all-dropped: no commit-failed warning"
fi
committed_714=$(cd "$WORKDIR" && git show --name-only --format= HEAD)
if echo "$committed_714" | grep -qx "completely/unrelated2/excursion2.sh"; then
  common_test_fail "all-dropped: the excursion path was unexpectedly committed: $committed_714"
else
  common_test_pass "all-dropped: the sole reported entry was dropped, not committed"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Zero modified_files: the existing warning fires with its sanctioned wording, unchanged, and
# nothing from source is committed (confirmed, not previously covered by any existing case)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Zero modified_files: sanctioned warning wording fires unchanged, nothing from source committed"
setup_sandbox
zm_num=790
mkdir -p "$WORKDIR/specs/${zm_num}_candidate/summaries"
echo x > "$WORKDIR/specs/${zm_num}_candidate/summaries/01_x-summary.md"
cat > "$WORKDIR/specs/state.json" <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${zm_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate zero-modified-files", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/${zm_num}_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/${zm_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${zm_num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":[]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut "specs/${zm_num}_candidate" --session "sess_${zm_num}" --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file "specs/${zm_num}_candidate/.orchestrator-loop-guard" \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" "$zm_num"

expected_zm_warning="[postflight] WARNING: no modified_files reported for task #${zm_num}; source-file changes NOT committed automatically. Review and commit manually."
if echo "$LAST_STDERR" | grep -qF "$expected_zm_warning"; then
  common_test_pass "zero modified_files: sanctioned warning wording fires unchanged"
else
  common_test_fail "zero modified_files: sanctioned warning wording not found: $LAST_STDERR"
fi
if echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED"; then
  common_test_fail "zero modified_files: unexpected EXCURSION DROPPED warning with nothing reported: $LAST_STDERR"
else
  common_test_pass "zero modified_files: zero EXCURSION DROPPED warnings with nothing reported"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Engine-written state-file allowlist: specs/TODO.md and specs/state.json inside modified_files
# are never classified as excursions, while a genuine out-of-scope path in the same run still is
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Engine-written state-file allowlist: specs/TODO.md and specs/state.json in modified_files are never excursions; a genuine excursion in the same run still is"
setup_sandbox
mkdir -p "$WORKDIR/specs/718_candidate/summaries"
echo x > "$WORKDIR/specs/718_candidate/summaries/01_x-summary.md"
# Same real-on-disk-file technique as the 707 invariant above: a never-created path cannot
# distinguish pre-fix from post-fix behaviour, since git-commit-scoped.sh's own unmatched-
# pathspec tolerance already drops a nonexistent path regardless of file_scope filtering.
mkdir -p "$WORKDIR/completely/unrelated3"
echo v1 > "$WORKDIR/completely/unrelated3/excursion3.sh"
( cd "$WORKDIR" && git add completely/unrelated3/excursion3.sh )
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 718, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #718", "dependencies": [], "file_scope": ["some/unrelated/scope-for-718.sh"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
echo v2 > "$WORKDIR/completely/unrelated3/excursion3.sh"
echo y2 > "$WORKDIR/specs/718_candidate/summaries/01_x-summary.md"
cat > "$WORKDIR/specs/718_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
# modified_files explicitly names specs/TODO.md and specs/state.json alongside an in-scope
# artifact and the genuine excursion -- the exact shape production dispatches report that
# previously triggered the false ADVISORY/EXCURSION DROPPED diagnostics for both state files.
cat > "$WORKDIR/specs/718_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/718_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/718_candidate/summaries/01_x-summary.md","specs/TODO.md","specs/state.json","completely/unrelated3/excursion3.sh"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/718_candidate --session sess_718 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/718_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 718

if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "state-file allowlist: exit 0 and verdict=ok"
else
  common_test_fail "state-file allowlist: expected exit 0 / verdict=ok, got exit=$LAST_EXIT verdict=$(jqf '.verdict')"
fi
if echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED.*specs/TODO.md"; then
  common_test_fail "state-file allowlist: unexpected EXCURSION DROPPED naming specs/TODO.md: $LAST_STDERR"
else
  common_test_pass "state-file allowlist: zero EXCURSION DROPPED lines naming specs/TODO.md"
fi
if echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED.*specs/state.json"; then
  common_test_fail "state-file allowlist: unexpected EXCURSION DROPPED naming specs/state.json: $LAST_STDERR"
else
  common_test_pass "state-file allowlist: zero EXCURSION DROPPED lines naming specs/state.json"
fi
if echo "$LAST_STDERR" | grep -q "ADVISORY.*specs/TODO.md"; then
  common_test_fail "state-file allowlist: unexpected ADVISORY line naming specs/TODO.md: $LAST_STDERR"
else
  common_test_pass "state-file allowlist: zero ADVISORY lines naming specs/TODO.md"
fi
if echo "$LAST_STDERR" | grep -q "ADVISORY.*specs/state.json"; then
  common_test_fail "state-file allowlist: unexpected ADVISORY line naming specs/state.json: $LAST_STDERR"
else
  common_test_pass "state-file allowlist: zero ADVISORY lines naming specs/state.json"
fi
# Matches only the per-path "EXCURSION DROPPED: '<path>' is outside..." lines, not the trailing
# summary line's own parenthetical back-reference ("... (see EXCURSION DROPPED lines above)."),
# which also contains the bare substring "EXCURSION DROPPED" without the colon.
excursion_dropped_lines_718=$(echo "$LAST_STDERR" | grep -c "EXCURSION DROPPED:" || true)
if [ "$excursion_dropped_lines_718" -eq 1 ]; then
  common_test_pass "state-file allowlist: exactly one EXCURSION DROPPED line (the genuine excursion only)"
else
  common_test_fail "state-file allowlist: expected exactly 1 EXCURSION DROPPED line, got $excursion_dropped_lines_718: $LAST_STDERR"
fi
if echo "$LAST_STDERR" | grep -q "EXCURSION DROPPED.*completely/unrelated3/excursion3.sh"; then
  common_test_pass "state-file allowlist: the genuine excursion path is still dropped and warned"
else
  common_test_fail "state-file allowlist: expected EXCURSION DROPPED naming the genuine excursion path: $LAST_STDERR"
fi
committed_718=$(cd "$WORKDIR" && git show --name-only --format= HEAD)
if echo "$committed_718" | grep -qx "specs/TODO.md"; then
  common_test_pass "state-file allowlist: specs/TODO.md is present in the commit"
else
  common_test_fail "state-file allowlist: expected specs/TODO.md in the commit, got: $committed_718"
fi
if echo "$committed_718" | grep -qx "specs/state.json"; then
  common_test_pass "state-file allowlist: specs/state.json is present in the commit"
else
  common_test_fail "state-file allowlist: expected specs/state.json in the commit, got: $committed_718"
fi
if echo "$committed_718" | grep -qx "completely/unrelated3/excursion3.sh"; then
  common_test_fail "state-file allowlist: the genuine excursion path was unexpectedly committed: $committed_718"
else
  common_test_pass "state-file allowlist: the genuine excursion path was NOT committed"
fi
dirty_718=$(cd "$WORKDIR" && git status --porcelain -- completely/unrelated3/excursion3.sh)
if [ -n "$dirty_718" ]; then
  common_test_pass "state-file allowlist: the dropped excursion path remains dirty on disk afterwards (left for manual review, not lost)"
else
  common_test_fail "state-file allowlist: the dropped excursion path is unexpectedly clean on disk -- change may have been lost rather than merely left uncommitted"
fi
if echo "$LAST_STDERR" | grep -qF "1 of 4 reported modified_files entries were dropped"; then
  common_test_pass "state-file allowlist: excursion_dropped_count counter reports 1 of 4 (only the genuine excursion, both state files excluded from the count)"
else
  common_test_fail "state-file allowlist: expected the '1 of 4 reported modified_files entries were dropped' counter line: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Invariant: --dry-run mutates nothing (git, state.json, loop guard all byte-identical)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Invariant: --dry-run leaves git status, state.json, and the loop guard unchanged"
setup_sandbox
mkdir -p "$WORKDIR/specs/708_candidate/summaries"
echo x > "$WORKDIR/specs/708_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 708, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #708", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/708_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/708_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/708_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/708_candidate/summaries/01_x-summary.md"]}
EOF
window_start=$(( $(now_ts) - 5 ))
before_state=$(md5sum "$STATE_FILE" | cut -d' ' -f1)
before_guard=$(md5sum "$WORKDIR/specs/708_candidate/.orchestrator-loop-guard" | cut -d' ' -f1)
before_head=$(cd "$WORKDIR" && git rev-parse HEAD)
before_porcelain=$(cd "$WORKDIR" && git status --porcelain)

run_sut specs/708_candidate --session sess_708 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/708_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" --dry-run 708

after_state=$(md5sum "$STATE_FILE" | cut -d' ' -f1)
after_guard=$(md5sum "$WORKDIR/specs/708_candidate/.orchestrator-loop-guard" | cut -d' ' -f1)
after_head=$(cd "$WORKDIR" && git rev-parse HEAD)
after_porcelain=$(cd "$WORKDIR" && git status --porcelain)

if [ "$before_state" = "$after_state" ]; then
  common_test_pass "invariant: --dry-run leaves state.json byte-identical"
else
  common_test_fail "invariant: --dry-run mutated state.json"
fi
if [ "$before_guard" = "$after_guard" ]; then
  common_test_pass "invariant: --dry-run leaves the loop guard (defect store) byte-identical"
else
  common_test_fail "invariant: --dry-run mutated the loop guard"
fi
if [ "$before_head" = "$after_head" ] && [ "$before_porcelain" = "$after_porcelain" ]; then
  common_test_pass "invariant: --dry-run performs no commit and leaves git status unchanged"
else
  common_test_fail "invariant: --dry-run changed git HEAD or working-tree status"
fi
if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "invariant: --dry-run still emits the identical decision output (verdict=ok)"
else
  common_test_fail "invariant: --dry-run's decision output diverged, got verdict=$(jqf '.verdict')"
fi
# persisted_status is a read, never a mutation, so it is correct under --dry-run too: it reports
# state.json's unchanged pre-existing status ("implementing", per this fixture's write_state
# above), not a value --dry-run would have transitioned to had it actually run live.
if [ "$(jqf '.persisted_status')" = "implementing" ]; then
  common_test_pass "invariant: --dry-run's persisted_status reports the unchanged pre-existing status (implementing)"
else
  common_test_fail "invariant: expected --dry-run persisted_status=implementing (unchanged), got: $(jqf '.persisted_status')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Invariant: halt=true only for an off-schema dispatch_status; a genuine verdict=failed does not
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Motivates why `halt` and `infra_exempt_cycle` were added to the output contract during Phase 7
# of this task's own plan: verdict="failed" alone cannot tell a caller whether to EXIT the whole
# /orchestrate invocation (off-schema — the outcome cannot be trusted at all) or simply let the
# task stay in-flight for the next cycle (a genuine in-vocabulary dispatch_status="failed").
common_test_info "Invariant: halt=true only for an off-schema dispatch_status"
setup_sandbox
mkdir -p "$WORKDIR/specs/705_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 705, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #705", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/705_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(( $(now_ts) - 5 ))
cat > "$WORKDIR/specs/705_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "garbage-not-in-vocabulary", "dispatch_seq": 1}
EOF
run_sut specs/705_candidate --session sess_705 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/705_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 705

if [ "$(jqf '.verdict')" = "failed" ] && [ "$(jqf '.halt')" = "true" ]; then
  common_test_pass "invariant: an off-schema dispatch_status yields verdict=failed AND halt=true"
else
  common_test_fail "invariant: expected verdict=failed halt=true for an off-schema status, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if [ "$(jqf '.infra_exempt_cycle')" = "false" ]; then
  common_test_pass "invariant: an off-schema dispatch_status is not infra-exempt"
else
  common_test_fail "invariant: expected infra_exempt_cycle=false for an off-schema status, got: $LAST_STDOUT"
fi
# A genuinely off-schema dispatch_status (distinct from the META_SUPERSEDED_NOOP no-op fixture
# above, which has decline_reason set but no handoff at all) still falls through to the off-
# schema commit message -- the new decline_reason guard must not widen to swallow this case.
inv705_commit_subject=$(cd "$WORKDIR" && git log -1 --format=%s)
if [[ "$inv705_commit_subject" == *"orchestration dispatch off-schema"* ]]; then
  common_test_pass "invariant: a genuinely off-schema dispatch_status still yields the off-schema commit message"
else
  common_test_fail "invariant: expected the off-schema commit message, got: '$inv705_commit_subject'"
fi
# Cross-check, same sandbox: a genuine IN-VOCABULARY dispatch_status="failed" (a present, fresh,
# correctly-seq'd handoff -- the ordinary "the dispatched agent reported it failed" case) must
# NOT set halt=true, or every caller's loop-control would incorrectly stop the whole invocation
# on an ordinary in-budget failure instead of leaving the task in-flight for the next cycle.
mkdir -p "$WORKDIR/specs/707_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 707, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #707", "dependencies": [], "file_scope": []}]}
EOF
commit_fixture
cat > "$WORKDIR/specs/707_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/707_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "failed", "dispatch_seq": 1}
EOF
run_sut specs/707_candidate --session sess_707 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/707_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 707

if [ "$(jqf '.verdict')" = "failed" ] && [ "$(jqf '.halt')" = "false" ]; then
  common_test_pass "invariant: a genuine in-vocabulary dispatch_status=failed leaves halt=false (does not stop the loop)"
else
  common_test_fail "invariant: expected verdict=failed halt=false for an in-vocabulary failed status, got: $LAST_STDOUT ($LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Invariant: infra_exempt_cycle=true only for a corroborated infra failure, never for an ordinary
# defer (partial dispatch, or implemented with the completion-claim gate refused)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Invariant: infra_exempt_cycle=true when the infra-failure discrimination is corroborated"
setup_sandbox
mkdir -p "$WORKDIR/specs/706_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 706, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #706", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/706_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
# No handoff, no .return-meta.json at all -- meta_touched is structurally false (stat on a
# missing file yields mtime 0, always older than any window). Corroborated by --transport-error
# true, matching the two-signal contract WORK (a)'s header documents.
window_start=$(now_ts)
run_sut specs/706_candidate --session sess_706 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/706_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" --transport-error true 706

if [ "$(jqf '.infra_exempt_cycle')" = "true" ] && [ "$(jqf '.verdict')" = "defer" ]; then
  common_test_pass "invariant: a corroborated infra failure yields infra_exempt_cycle=true (verdict=defer)"
else
  common_test_fail "invariant: expected infra_exempt_cycle=true verdict=defer for a corroborated infra failure, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if [ "$(jqf '.halt')" = "false" ]; then
  common_test_pass "invariant: a corroborated infra failure does not halt"
else
  common_test_fail "invariant: expected halt=false for a corroborated infra failure, got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (1), candidate #998: the newly-exempt case -- a transport death after the agent's own
# early-metadata write landed. A present, in-window .return-meta.json (status=in_progress,
# matching dispatch_seq), no handoff, --transport-error true, --phase plan, no commit inside the
# dispatch window. decline_reason resolves to STATUS_IN_PROGRESS with neither stall nor strand
# corroboration, so rd_transport_recoverable=true and the widened condition exempts the cycle.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture 998: transport death after early-metadata write, no corroboration -> infra-exempt"
setup_sandbox
mkdir -p "$WORKDIR/specs/998_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 998, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #998 -- transport death after early-metadata write, no corroboration", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/998_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(now_ts)
cat > "$WORKDIR/specs/998_candidate/.return-meta.json" <<EOF
{"status": "in_progress", "dispatch_seq": 1}
EOF
run_sut specs/998_candidate --session sess_998 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/998_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" --transport-error true 998

if [ "$(jqf '.infra_exempt_cycle')" = "true" ] && [ "$(jqf '.verdict')" = "defer" ] && [ "$(jqf '.halt')" = "false" ]; then
  common_test_pass "fixture 998: transport death after early-metadata write, no corroboration -> infra_exempt_cycle=true verdict=defer halt=false"
else
  common_test_fail "fixture 998: expected infra_exempt_cycle=true verdict=defer halt=false, got: $LAST_STDOUT ($LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (2), candidate #999: Hard Constraint #2 regression pin -- byte-identical to fixture 998
# except --transport-error is omitted (defaults false). transport_error stays the outer AND term
# unweakened, so status=in_progress alone (without transport-error evidence) must stay charged.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture 999: status=in_progress without transport-error evidence stays charged (Hard Constraint #2)"
setup_sandbox
mkdir -p "$WORKDIR/specs/999_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 999, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #999 -- status=in_progress with no transport-error evidence", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/999_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(now_ts)
cat > "$WORKDIR/specs/999_candidate/.return-meta.json" <<EOF
{"status": "in_progress", "dispatch_seq": 1}
EOF
run_sut specs/999_candidate --session sess_999 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/999_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 999

if [ "$(jqf '.infra_exempt_cycle')" = "false" ] && [ "$(jqf '.verdict')" = "failed" ]; then
  common_test_pass "fixture 999: status=in_progress with no transport-error evidence stays infra_exempt_cycle=false verdict=failed"
else
  common_test_fail "fixture 999: expected infra_exempt_cycle=false verdict=failed, got: $LAST_STDOUT ($LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (3), candidate #1000: the resume-and-finish boundary pin -- fixture 998's shape plus a
# real commit touching the fixture task directory landed inside the dispatch window, so
# rd_stall_corroborated computes true. This must stay charged (verdict=failed) with
# stall_suspected=true, never routed into the new infra-exempt disjunct.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture 1000: a corroborated stall keeps verdict=failed and stall_suspected=true, never infra-exempt"
setup_sandbox
mkdir -p "$WORKDIR/specs/1000_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1000, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #1000 -- transport death after early-metadata write, corroborated stall", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/1000_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(now_ts)
cat > "$WORKDIR/specs/1000_candidate/.return-meta.json" <<EOF
{"status": "in_progress", "dispatch_seq": 1}
EOF
echo "progress" > "$WORKDIR/specs/1000_candidate/note.txt"
# task-ref-ok:begin category 6-adjacent: the commit subject below is synthetic fixture data
# asserting commit-attribution-lib.sh's own message-key convention match on a real-shaped
# subject -- never a citation of this repo's own ephemeral task tracker. 1000 is the fixture's
# arbitrary candidate number and carries no relationship to any real specs/{NNN}_{SLUG}/ task.
( cd "$WORKDIR" && git add specs/1000_candidate/note.txt >/dev/null 2>&1 && git commit -q -m "task 1000 phase 1: progress landed, wrap-up abandoned" >/dev/null 2>&1 )
# task-ref-ok:end
run_sut specs/1000_candidate --session sess_1000 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/1000_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" --transport-error true 1000

if [ "$(jqf '.infra_exempt_cycle')" = "false" ] && [ "$(jqf '.verdict')" = "failed" ] && [ "$(jqf '.stall_suspected')" = "true" ]; then
  common_test_pass "fixture 1000: corroborated stall stays infra_exempt_cycle=false verdict=failed stall_suspected=true"
else
  common_test_fail "fixture 1000: expected infra_exempt_cycle=false verdict=failed stall_suspected=true, got: $LAST_STDOUT ($LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (MEASURED SHAPE), candidate #1200: pins the stall verdict for the exact measured
# occurrence this plan's decision #3 had to settle by observation, not by restating an
# unverified premise. Shape: handoff absent, .return-meta.json ALSO absent (so
# orchestrate-recover-outcome.sh declines with reason=META_MISSING, which falls to the `*`
# catch-all case arm -- HANDOFF_STALE_OR_ABSENT, never RECOVERY_DECLINED, since there is no
# .return-meta.json for the switch's STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS|
# META_DISPATCH_SEQ_MISMATCH arm to match against), phase=implement (matching the measured
# occurrence's own implementation dispatch, not fixture 1000's phase=plan), and >=1 commit
# attributed to this task landed inside the dispatch window (the "closed seven of eight phases
# with their own phase commits" signature).
#
# RESULT (observed, not assumed): `stall_suspected` is computed completely unconditionally
# (orchestrate-cycle-postflight.sh's own stall_suspected block, gated only on phase in
# {implement, plan}, have_outcome!=true, dispatch_start_ts known, and a commit landed in-window)
# -- it does not read $decline_reason and is not nested inside the `case "$decline_reason"`
# switch at all. So BOTH fire together here: the `*` catch-all records HANDOFF_STALE_OR_ABSENT
# (attributed to skill-orchestrate/SKILL.md) AND stall_suspected=true, in the identical shape
# fixture 1000 pins for the RECOVERY_DECLINED/STATUS_IN_PROGRESS case. This CONTRADICTS the
# dispatch description's premise that `stall_suspected` was correctly false in the measured
# occurrence -- the premise does not survive contact with the code path it describes.
#
# DECISION #3 DISPOSITION: the missing-handoff path (the `*` catch-all, recording
# HANDOFF_STALE_OR_ABSENT) is what owns the DEFECT-CLASS attribution for this case, exactly as
# the dispatch description says -- but `stall_suspected` ALSO fires simultaneously, because its
# trigger is independent of which decline_reason arm matched. A future reader asking "does the
# stall conjunction fire here" should look at the stall_suspected block itself (unconditional),
# never infer non-firing from which defect class got recorded.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture 1200: the measured shape (handoff absent, return-meta absent, implement phase, in-window commit) records HANDOFF_STALE_OR_ABSENT AND stall_suspected=true simultaneously"
setup_sandbox
mkdir -p "$WORKDIR/specs/1200_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1200, "project_name": "candidate", "task_type": "meta", "status": "implementing", "description": "candidate #1200 -- measured shape: handoff absent, return-meta absent, implement phase, in-window commit", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/1200_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(now_ts)
# No .return-meta.json written at all -- this is the "missing or unparseable" premise the
# dispatch names, in its simplest (missing) form.
echo "progress" > "$WORKDIR/specs/1200_candidate/note.txt"
# task-ref-ok:begin category 6-adjacent: synthetic fixture data asserting commit-attribution-
# lib.sh's own message-key convention match on a real-shaped subject -- never a citation of this
# repo's own ephemeral task tracker. 1200 is the fixture's arbitrary candidate number.
( cd "$WORKDIR" && git add specs/1200_candidate/note.txt >/dev/null 2>&1 && git commit -q -m "task 1200 phase 7: seventh of eight phases landed" >/dev/null 2>&1 )
# task-ref-ok:end
run_sut specs/1200_candidate --session sess_1200 --phase implement --task-type meta \
  --agent general-implementation-agent --loop-guard-file specs/1200_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 1200

if [ "$(jqf '.verdict')" = "failed" ] && [ "$(jqf '.stall_suspected')" = "true" ]; then
  common_test_pass "fixture 1200: measured shape yields verdict=failed stall_suspected=true"
else
  common_test_fail "fixture 1200: expected verdict=failed stall_suspected=true, got: $LAST_STDOUT ($LAST_STDERR)"
fi
f1200_defect_classes=$(jq -c '[.detected_defects[].defect_class] | sort' "$WORKDIR/specs/1200_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$f1200_defect_classes" = '["HANDOFF_STALE_OR_ABSENT"]' ]; then
  common_test_pass "fixture 1200: exactly one HANDOFF_STALE_OR_ABSENT defect recorded (never RECOVERY_DECLINED -- no .return-meta.json existed to decline)"
else
  common_test_fail "fixture 1200: expected [\"HANDOFF_STALE_OR_ABSENT\"], got: $f1200_defect_classes"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# WORK (k): --hard invokes orchestrate-churn.sh (three consecutive zero-progress partials on one
# blocker target reach the three-strikes threshold and request a divergence audit); a base-mode
# run never invokes it at all.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "WORK (k): --hard invokes orchestrate-churn.sh; base mode does not"
setup_sandbox
mkdir -p "$WORKDIR/specs/820_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 820, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #820", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/820_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 4, "detected_defects": [], "infra_failures": 0}
EOF

run_churn_cycle() {
  # Usage: run_churn_cycle <dispatch_seq>
  local seq="$1"
  cat > "$WORKDIR/specs/820_candidate/.orchestrator-handoff.json" <<EOF
{"status": "partial", "dispatch_seq": ${seq}, "phases_completed": 2, "phases_total": 5, "blockers": [{"target": "foo", "verbatim_goal": "do foo"}]}
EOF
  run_sut specs/820_candidate --session sess_820 --phase implement --task-type general \
    --agent general-implementation-agent --loop-guard-file specs/820_candidate/.orchestrator-loop-guard \
    --dispatch-seq "$seq" --dispatch-start-ts "$(( $(now_ts) - 5 ))" --hard 820
}

run_churn_cycle 1
if [ -f "$WORKDIR/specs/820_candidate/.orchestrator-churn-state.json" ]; then
  common_test_pass "churn: --hard invokes orchestrate-churn.sh (churn-state file created)"
else
  common_test_fail "churn: --hard did not invoke orchestrate-churn.sh (no churn-state file)"
fi
if [ "$(jqf '.aux_signal')" = "null" ]; then
  common_test_pass "churn: cycle 1 (no prior phases_completed_last) records no aux_signal yet"
else
  common_test_fail "churn: cycle 1 unexpectedly recorded an aux_signal: $(jqf '.aux_signal')"
fi

run_churn_cycle 2
if [ "$(jqf '.aux_signal')" = "null" ]; then
  common_test_pass "churn: cycle 2 (churn count 1) does not yet request an audit"
else
  common_test_fail "churn: cycle 2 unexpectedly recorded an aux_signal: $(jqf '.aux_signal')"
fi

run_churn_cycle 3
if [ "$(jqf '.aux_signal')" = "null" ]; then
  common_test_pass "churn: cycle 3 (churn count 2) does not yet request an audit"
else
  common_test_fail "churn: cycle 3 unexpectedly recorded an aux_signal: $(jqf '.aux_signal')"
fi

run_churn_cycle 4
if [ "$(jqf '.aux_signal.kind')" = "divergence-audit" ] && [ "$(jqf '.aux_signal.target')" = "foo" ] \
   && [ "$(jqf '.aux_signal.verbatim_goal')" = "do foo" ]; then
  common_test_pass "churn: cycle 4 (churn count 3) requests a divergence-audit aux_signal"
else
  common_test_fail "churn: cycle 4 did not request a divergence-audit (stdout: $LAST_STDOUT)"
fi
if jq -e '.aux_pending."820".kind == "divergence-audit" and .aux_pending."820".target == "foo"' \
     "$WORKDIR/specs/820_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "churn: aux_pending[820] persisted to the resolved state store (loop-guard file)"
else
  common_test_fail "churn: aux_pending[820] not found in the loop-guard file"
fi
if [ "$(jqf '.verdict')" != "null" ] && [ "$(jqf '.halt')" = "false" ]; then
  common_test_pass "churn: recording an aux_signal never changes verdict/halt (still an ordinary defer outcome)"
else
  common_test_fail "churn: recording an aux_signal unexpectedly changed verdict/halt: $LAST_STDOUT"
fi

# Base-mode companion: the SAME churn signature, without --hard, must never invoke the script.
mkdir -p "$WORKDIR/specs/821_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 821, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #821", "dependencies": [], "file_scope": []}]}
EOF
commit_fixture
cat > "$WORKDIR/specs/821_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/821_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 2, "phases_total": 5, "blockers": [{"target": "foo", "verbatim_goal": "do foo"}]}
EOF
run_sut specs/821_candidate --session sess_821 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/821_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 821

if [ ! -f "$WORKDIR/specs/821_candidate/.orchestrator-churn-state.json" ]; then
  common_test_pass "churn: a base-mode run (no --hard) never invokes orchestrate-churn.sh"
else
  common_test_fail "churn: a base-mode run unexpectedly created a churn-state file"
fi
# NOTE: this handoff (2/5 phases, 40%) also happens to be below the drift threshold, so a
# drift-inspection aux_signal IS correctly expected here (base mode's own trigger) -- the
# invariant under test is narrower: never a divergence-audit signal outside --hard.
if [ "$(jqf '.aux_signal.kind')" != "divergence-audit" ]; then
  common_test_pass "churn: a base-mode run with a churn-shaped handoff never records a divergence-audit aux_signal"
else
  common_test_fail "churn: a base-mode run unexpectedly recorded a divergence-audit aux_signal: $(jqf '.aux_signal')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# WORK (k): base-mode drift-inspection aux signal (phases_completed/phases_total < 70%)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "WORK (k): base-mode drift-inspection aux signal fires below the 70% threshold, not above it"
mkdir -p "$WORKDIR/specs/822_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 822, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #822", "dependencies": [], "file_scope": []}]}
EOF
commit_fixture
cat > "$WORKDIR/specs/822_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/822_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 1, "phases_total": 5}
EOF
run_sut specs/822_candidate --session sess_822 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/822_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 822

if [ "$(jqf '.aux_signal.kind')" = "drift-inspection" ]; then
  common_test_pass "drift: 1/5 phases (20%, below 70%) records a drift-inspection aux_signal"
else
  common_test_fail "drift: expected a drift-inspection aux_signal at 1/5 phases, got: $LAST_STDOUT"
fi
if jq -e '.aux_pending."822".kind == "drift-inspection"' \
     "$WORKDIR/specs/822_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "drift: aux_pending[822] persisted to the loop-guard file"
else
  common_test_fail "drift: aux_pending[822] not found in the loop-guard file"
fi

# Negative case: 4/5 phases (80%, at/above 70%) must NOT record a drift signal.
mkdir -p "$WORKDIR/specs/823_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 823, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #823", "dependencies": [], "file_scope": []}]}
EOF
commit_fixture
cat > "$WORKDIR/specs/823_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/823_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 4, "phases_total": 5}
EOF
run_sut specs/823_candidate --session sess_823 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/823_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 823

if [ "$(jqf '.aux_signal')" = "null" ]; then
  common_test_pass "drift: 4/5 phases (80%, at/above 70%) records no drift-inspection aux_signal"
else
  common_test_fail "drift: unexpected aux_signal at 4/5 phases: $(jqf '.aux_signal')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# WORK (k): blocker-research aux signal fires unconditionally on verdict=blocked (either mode)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "WORK (k): blocker-research aux signal fires on verdict=blocked"
mkdir -p "$WORKDIR/specs/824_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 824, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #824", "dependencies": [], "file_scope": [], "blockers": "Missing API key"}]}
EOF
commit_fixture
cat > "$WORKDIR/specs/824_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/824_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "blocked", "dispatch_seq": 1}
EOF
run_sut specs/824_candidate --session sess_824 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/824_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 824

if [ "$(jqf '.verdict')" = "blocked" ] && [ "$(jqf '.aux_signal.kind')" = "blocker-research" ] \
   && [ "$(jqf '.aux_signal.blocker_desc')" = "Missing API key" ]; then
  common_test_pass "blocker-research: verdict=blocked records a blocker-research aux_signal with the state.json blocker description"
else
  common_test_fail "blocker-research: expected a blocker-research aux_signal, got: $LAST_STDOUT"
fi
if jq -e '.aux_pending."824".kind == "blocker-research"' \
     "$WORKDIR/specs/824_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "blocker-research: aux_pending[824] persisted to the loop-guard file"
else
  common_test_fail "blocker-research: aux_pending[824] not found in the loop-guard file"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Regression (base mode, non-hard-mode task): a `partial` outcome carrying a non-empty handoff
# `blockers[]`, no continuation pointer, now writes status="partial" to state.json (making
# orchestrate-triage-classify.sh's "partial + blockers, no continuation -> needs_human" row
# reachable) AND raises the widened blocker-research aux signal, with its description derived
# from the handoff (not the never-written state.json .active_projects[].blockers string).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Regression: partial + non-empty blockers[] writes status=partial and records a handoff-derived blocker-research aux signal"
setup_sandbox
mkdir -p "$WORKDIR/specs/830_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 830, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #830", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/830_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/830_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 3, "phases_total": 4, "blockers": [{"phase": "implement", "target": "aeneas-macos-aarch64 asset", "verbatim_goal": "download the release asset", "what_was_tried": "built from source", "why_it_failed": "upstream release lacks this asset"}, {"target": "second-blocker probe", "why_it_failed": "network timeout"}]}
EOF
run_sut specs/830_candidate --session sess_830 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/830_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 830

new_status_830=$(jq -r --argjson n 830 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_830" = "partial" ]; then
  common_test_pass "regression (830): state.json status -> partial (blocker-bearing partial)"
else
  common_test_fail "regression (830): expected state.json status=partial, got: $new_status_830"
fi
if [ "$(jqf '.verdict')" = "defer" ]; then
  common_test_pass "regression (830): verdict=defer (unchanged)"
else
  common_test_fail "regression (830): expected verdict=defer, got: $(jqf '.verdict')"
fi
if [ "$(jqf '.halt')" = "false" ]; then
  common_test_pass "regression (830): halt=false"
else
  common_test_fail "regression (830): expected halt=false, got: $(jqf '.halt')"
fi
if [ "$(jqf '.aux_signal.kind')" = "blocker-research" ]; then
  common_test_pass "regression (830): aux_signal.kind=blocker-research"
else
  common_test_fail "regression (830): expected aux_signal.kind=blocker-research, got: $LAST_STDOUT"
fi
blocker_desc_830=$(jqf '.aux_signal.blocker_desc')
if [ "$blocker_desc_830" != "Unspecified blocker" ] \
   && echo "$blocker_desc_830" | grep -q "aeneas-macos-aarch64 asset" \
   && echo "$blocker_desc_830" | grep -q "upstream release lacks this asset"; then
  common_test_pass "regression (830): blocker_desc derived from the handoff (target + why_it_failed), not the fallback"
else
  common_test_fail "regression (830): expected a handoff-derived blocker_desc, got: $blocker_desc_830"
fi
if jq -e '.aux_pending."830".kind == "blocker-research"' \
     "$WORKDIR/specs/830_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "regression (830): aux_pending[830] persisted to the loop-guard file"
else
  common_test_fail "regression (830): aux_pending[830] not found in the loop-guard file"
fi
# issues.jsonl MIRROR obligation: the handoff's blockers[] detail must also reach the task's own
# issues.jsonl log, since the handoff file is overwritten on the next dispatch. what_happened
# must carry every subfield the first blocker object (all five subfields present) actually
# carries; the second blocker object (missing phase/verbatim_goal/what_was_tried) is present to
# pin the omitted-segment behavior below, without disturbing blocker_desc_830 above (which reads
# only blockers[0], unchanged here).
issues_file_830="$WORKDIR/specs/830_candidate/issues.jsonl"
what_happened_830=$(tail -n 1 "$issues_file_830" 2>/dev/null | jq -r '.what_happened // ""' 2>/dev/null)
if echo "$what_happened_830" | grep -q "aeneas-macos-aarch64 asset" \
   && echo "$what_happened_830" | grep -q "download the release asset" \
   && echo "$what_happened_830" | grep -q "built from source" \
   && echo "$what_happened_830" | grep -q "upstream release lacks this asset"; then
  common_test_pass "regression (830): issues.jsonl what_happened carries target, verbatim_goal, what_was_tried, and why_it_failed"
else
  common_test_fail "regression (830): expected issues.jsonl what_happened to carry all four blocker subfields, got: $what_happened_830"
fi
expected_clause2_830="phase : second-blocker probe | failed: network timeout"
if echo "$what_happened_830" | grep -qF "$expected_clause2_830"; then
  common_test_pass "regression (830): second blocker (missing goal:/tried: subfields) renders with those segments omitted entirely, separator included, no stray label"
else
  common_test_fail "regression (830): expected the second blocker's clause to be exactly '$expected_clause2_830' with goal:/tried: omitted, got: $what_happened_830"
fi
class_830=$(tail -n 1 "$issues_file_830" 2>/dev/null | jq -r '.class // ""' 2>/dev/null)
if [ "$class_830" = "unresolved task-domain blocker" ]; then
  common_test_pass "regression (830): issues.jsonl entry carries the honest class (not 'environment')"
else
  common_test_fail "regression (830): expected .class == 'unresolved task-domain blocker', got: $class_830"
fi
severity_830=$(tail -n 1 "$issues_file_830" 2>/dev/null | jq -r '.severity // ""' 2>/dev/null)
if [ "$severity_830" = "blocking" ]; then
  common_test_pass "regression (830): issues.jsonl entry carries severity=blocking (unchanged)"
else
  common_test_fail "regression (830): expected .severity == 'blocking', got: $severity_830"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Regression (distinct fixture, not an overload of 830): identity-keyed dedup collapses repeat
# partial dispatches against the same unresolved blocker into one open issues.jsonl entry, while
# a genuinely different blocker identity on a later dispatch still produces its own entry -- the
# guard discriminates, it does not suppress unconditionally.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Regression: repeat partial dispatches against the same blocker identity collapse to one issues.jsonl entry; a different identity still gets its own"
setup_sandbox
mkdir -p "$WORKDIR/specs/833_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 833, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #833", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/833_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF

run_dedup_cycle() {
  # Usage: run_dedup_cycle <dispatch_seq> <target>
  local seq="$1" target="$2"
  cat > "$WORKDIR/specs/833_candidate/.orchestrator-handoff.json" <<EOF
{"status": "partial", "dispatch_seq": ${seq}, "phases_completed": 1, "phases_total": 3, "blockers": [{"phase": "implement", "target": "${target}", "verbatim_goal": "resolve ${target}", "why_it_failed": "still unresolved"}]}
EOF
  run_sut specs/833_candidate --session sess_833 --phase implement --task-type general \
    --agent general-implementation-agent --loop-guard-file specs/833_candidate/.orchestrator-loop-guard \
    --dispatch-seq "$seq" --dispatch-start-ts "$(( $(now_ts) - 5 ))" 833
}

issues_file_833="$WORKDIR/specs/833_candidate/issues.jsonl"

run_dedup_cycle 1 "identity-A blocker"
entry_count_after_1=$(wc -l < "$issues_file_833" 2>/dev/null | tr -d ' ')
if [ "$entry_count_after_1" = "1" ]; then
  common_test_pass "dedup (833): first partial dispatch against a blocker writes exactly one issues.jsonl entry"
else
  common_test_fail "dedup (833): expected exactly 1 issues.jsonl entry after the first dispatch, got: $entry_count_after_1"
fi

run_dedup_cycle 2 "identity-A blocker"
entry_count_after_2=$(wc -l < "$issues_file_833" 2>/dev/null | tr -d ' ')
if [ "$entry_count_after_2" = "1" ]; then
  common_test_pass "dedup (833): a second partial dispatch against the SAME blocker identity does not re-record (still exactly 1 entry)"
else
  common_test_fail "dedup (833): expected the second dispatch (same identity) to skip the write, got $entry_count_after_2 issues.jsonl entries"
fi

run_dedup_cycle 3 "identity-B blocker"
entry_count_after_3=$(wc -l < "$issues_file_833" 2>/dev/null | tr -d ' ')
if [ "$entry_count_after_3" = "2" ]; then
  common_test_pass "dedup (833): a third partial dispatch against a DIFFERENT blocker identity does produce a second entry (the guard discriminates, it does not suppress unconditionally)"
else
  common_test_fail "dedup (833): expected a different blocker identity to produce a second issues.jsonl entry (total 2), got $entry_count_after_3"
fi

identity_1_833=$(sed -n '1p' "$issues_file_833" | jq -r '.tags.blocker_identity // ""')
identity_2_833=$(sed -n '2p' "$issues_file_833" | jq -r '.tags.blocker_identity // ""')
if [ -n "$identity_1_833" ] && [ -n "$identity_2_833" ] && [ "$identity_1_833" != "$identity_2_833" ]; then
  common_test_pass "dedup (833): the two recorded entries carry distinct, non-empty tags.blocker_identity values"
else
  common_test_fail "dedup (833): expected two distinct non-empty blocker_identity tags, got '$identity_1_833' and '$identity_2_833'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Regression negative case: a `partial` outcome with EMPTY blockers[] must leave state.json
# status UNCHANGED (still "implementing") -- the explicit "current defer behaviour must be
# preserved" requirement -- and must record no blocker-research aux signal.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Regression: partial + empty blockers[] leaves state.json status unchanged and records no blocker-research aux signal"
setup_sandbox
mkdir -p "$WORKDIR/specs/831_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 831, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #831", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/831_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/831_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 3, "phases_total": 4}
EOF
run_sut specs/831_candidate --session sess_831 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/831_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 831

new_status_831=$(jq -r --argjson n 831 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_831" = "implementing" ]; then
  common_test_pass "regression (831): state.json status unchanged (still implementing) for an empty-blockers partial"
else
  common_test_fail "regression (831): expected state.json status to remain implementing, got: $new_status_831"
fi
if [ "$(jqf '.verdict')" = "defer" ]; then
  common_test_pass "regression (831): verdict=defer"
else
  common_test_fail "regression (831): expected verdict=defer, got: $(jqf '.verdict')"
fi
if [ "$(jqf '.aux_signal.kind')" != "blocker-research" ]; then
  common_test_pass "regression (831): no blocker-research aux signal recorded (75% progress is also above the drift threshold)"
else
  common_test_fail "regression (831): unexpected blocker-research aux signal for an empty-blockers partial: $(jqf '.aux_signal')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Regression: partial + non-empty blockers[] + a user_decision payload -- the status write and
# the ask_user verdict resolution are independent and both apply (Risk table interaction case).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Regression: partial + blockers[] + user_decision -- status write still happens, ask_user verdict still resolves"
setup_sandbox
mkdir -p "$WORKDIR/specs/832_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 832, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #832", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/832_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/832_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "phases_completed": 3, "phases_total": 4, "blockers": [{"target": "aeneas-macos-aarch64 asset", "verbatim_goal": "download the release asset", "why_it_failed": "upstream release lacks this asset"}], "user_decision": {"question": "Skip the macOS build or wait for upstream?", "options": ["skip", "wait"]}}
EOF
run_sut specs/832_candidate --session sess_832 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/832_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 832

new_status_832=$(jq -r --argjson n 832 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_832" = "partial" ]; then
  common_test_pass "regression (832): state.json status -> partial even alongside a user_decision payload"
else
  common_test_fail "regression (832): expected state.json status=partial, got: $new_status_832"
fi
if [ "$(jqf '.verdict')" = "ask_user" ]; then
  common_test_pass "regression (832): verdict=ask_user (user_decision relay still resolves its own verdict)"
else
  common_test_fail "regression (832): expected verdict=ask_user, got: $(jqf '.verdict')"
fi
expected_ud_832='{"question":"Skip the macOS build or wait for upstream?","options":["skip","wait"]}'
actual_ud_832=$(jqf '.user_decision')
if [ "$(jq -c -n --argjson a "$expected_ud_832" '$a')" = "$(jq -c -n --argjson b "$actual_ud_832" '$b' 2>/dev/null)" ]; then
  common_test_pass "regression (832): user_decision payload relayed verbatim alongside the status write"
else
  common_test_fail "regression (832): user_decision payload not relayed intact: got $actual_ud_832, expected $expected_ud_832"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Regression: a PENDING USER QUESTION must not be charged into the multi-state failed_tasks array.
#
# The charge site reads dispatch_status only. A `blocked` dispatch that produced an answerable
# user_decision resolves verdict=ask_user, the loop relays the question and records the answer --
# and nothing on that path ever retracts a failed_tasks entry. So the entry outlives the question,
# the next cycle filters the task out as failed, and every dependent is declared unreachable:
# answering a blocking question is what kills the task that asked it.
#
# Three cases, because the exemption must be exactly as wide as the defect and no wider:
#   (a) blocked + user_decision -> EXEMPT (the defect)
#   (b) blocked, no question    -> CHARGED (the exemption must not swallow a real failure)
#   (c) off-schema + user_decision -> CHARGED (off-schema IS `halt`; a user_decision riding along
#       must not suppress it, since the outcome cannot be trusted at all)
# Multi-task path throughout (no --loop-guard-file) -- failed_tasks exists only on that engine.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Regression: a pending user_decision is not charged into failed_tasks (and off-schema still is)"

# ─── (a) blocked + user_decision -> must NOT be charged ───────────────────────────────────────
setup_sandbox
mkdir -p "$WORKDIR/specs/720_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 720, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #720", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_720.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "failed_tasks": [], "dispatch_seq": {"720": 1}, "dispatch_start_ts": {}}
EOF
cat > "$WORKDIR/specs/720_candidate/.return-meta.json" <<'EOF'
{"status":"blocked","dispatch_seq":1,"blockers":[{"target":"a choice only the operator can make","verbatim_goal":"pick a disposition","why_it_failed":"two defensible routes, no local tie-breaker"}],"user_decision":{"question":"Route A or route B?","options":["A","B"]}}
EOF
run_sut specs/720_candidate --session sess_720 --phase implement --task-type general   --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 720

ask_mt_720="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_720.json"
if [ "$(jqf '.verdict')" = "ask_user" ]; then
  common_test_pass "regression (ask_user charge): verdict=ask_user on a blocked dispatch carrying a user_decision"
else
  common_test_fail "regression (ask_user charge): expected verdict=ask_user, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if jq -e '(.failed_tasks // []) | index(720) | not' "$ask_mt_720" >/dev/null 2>&1; then
  common_test_pass "regression (ask_user charge): a pending user question is NOT charged into failed_tasks"
else
  common_test_fail "regression (ask_user charge): candidate #720 was charged into failed_tasks despite a pending user_decision: $(jq -c '.failed_tasks' "$ask_mt_720")"
fi

# ─── (b) blocked, NO user_decision -> must still be charged ──────────────────────────────────
setup_sandbox
mkdir -p "$WORKDIR/specs/721_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 721, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #721", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_721.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "failed_tasks": [], "dispatch_seq": {"721": 1}, "dispatch_start_ts": {}}
EOF
cat > "$WORKDIR/specs/721_candidate/.return-meta.json" <<'EOF'
{"status":"blocked","dispatch_seq":1,"blockers":[{"target":"an upstream asset","verbatim_goal":"download it","why_it_failed":"upstream does not publish it"}]}
EOF
run_sut specs/721_candidate --session sess_721 --phase implement --task-type general   --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 721

ask_mt_721="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_721.json"
if jq -e '(.failed_tasks // []) | index(721)' "$ask_mt_721" >/dev/null 2>&1; then
  common_test_pass "regression (ask_user charge): a blocked dispatch with NO pending question is still charged"
else
  common_test_fail "regression (ask_user charge): the exemption swallowed a real blocked failure: $(jq -c '.failed_tasks' "$ask_mt_721")"
fi
# Durable charge-site write (docs/architecture/task-status-model.md): an off-schema/failed/
# blocked dispatch verdict additionally writes status=blocked + a structured cause
# (kind=offschema_failed_blocked) to specs/state.json, through the sanctioned writer.
if jq -e '.active_projects[] | select(.project_number == 721) | .status == "blocked" and .blocked_cause.kind == "offschema_failed_blocked" and (.blocked_cause.detail | length > 0)' \
    "$WORKDIR/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "regression (ask_user charge): the blocked dispatch verdict durably writes status=blocked with blocked_cause.kind=offschema_failed_blocked"
else
  common_test_fail "regression (ask_user charge): expected a durable blocked_cause.kind=offschema_failed_blocked write, got: $(jq -c '.active_projects[] | select(.project_number == 721)' "$WORKDIR/specs/state.json")"
fi

# ─── (c) off-schema + user_decision -> must still be charged (halt is not suppressible) ──────
setup_sandbox
mkdir -p "$WORKDIR/specs/722_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 722, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #722", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_722.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "failed_tasks": [], "dispatch_seq": {"722": 1}, "dispatch_start_ts": {}}
EOF
# A HANDOFF, not a .return-meta.json: the off-schema catch-all lives INSIDE the have_outcome=true
# branch, and only a present/fresh/correctly-seq'd handoff gets there. An unrecognized status in
# .return-meta.json is rejected by orchestrate-recover-outcome.sh's own vocabulary check, leaving
# have_outcome=false -- a different path that never sets offschema_dispatch_status at all, so a
# .return-meta.json fixture would silently NOT exercise this case. Shape mirrors the halt
# invariant above, minus its --loop-guard-file (failed_tasks exists only on the multi-task engine).
cat > "$WORKDIR/specs/722_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "garbage-not-in-vocabulary", "dispatch_seq": 1, "user_decision": {"question": "Route A or route B?", "options": ["A", "B"]}}
EOF
run_sut specs/722_candidate --session sess_722 --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 722

ask_mt_722="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_722.json"
# Guard the fixture itself: if this stops reaching the off-schema arm, the charge assertion below
# would pass vacuously for the wrong reason.
if [ "$(jqf '.halt')" = "true" ]; then
  common_test_pass "regression (ask_user charge): a user_decision does not suppress halt on an off-schema dispatch"
else
  common_test_fail "regression (ask_user charge): fixture no longer reaches the off-schema arm (expected halt=true), got: $LAST_STDOUT ($LAST_STDERR)"
fi
if jq -e '(.failed_tasks // []) | index(722)' "$ask_mt_722" >/dev/null 2>&1; then
  common_test_pass "regression (ask_user charge): an OFF-SCHEMA dispatch is charged even with a user_decision riding along"
else
  common_test_fail "regression (ask_user charge): a user_decision suppressed an off-schema charge: $(jq -c '.failed_tasks' "$ask_mt_722")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Invariant: the stray-handoff sweep (Phase 7 addition, absorbed from the single-task-only
# orchestrate-stage5-gates.sh) fires for BOTH engines -- exercised here via the multi-task path
# (no --loop-guard-file), since the single-task path already had this coverage historically.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Invariant: stray-handoff sweep fires and records HANDOFF_MISLOCATED (multi-task path)"
setup_sandbox
mkdir -p "$WORKDIR/specs/708_candidate/summaries"
echo x > "$WORKDIR/specs/708_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 708, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #708", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_708.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"708": 1}, "dispatch_start_ts": {}}
EOF
cat > "$WORKDIR/specs/708_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/708_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1}}
EOF
# The stray file itself, at repo root -- a writer that mis-resolved its own task_dir.
echo '{"status":"implemented"}' > "$WORKDIR/.orchestrator-handoff.json"
run_sut specs/708_candidate --session sess_708 --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 708

if echo "$LAST_STDERR" | grep -q "STRAY HANDOFF"; then
  common_test_pass "invariant: stray handoff at repo root is detected"
else
  common_test_fail "invariant: no STRAY HANDOFF notice in stderr: $LAST_STDERR"
fi
if [ ! -e "$WORKDIR/.orchestrator-handoff.json" ]; then
  common_test_pass "invariant: stray handoff was moved aside (not left at repo root)"
else
  common_test_fail "invariant: stray handoff was NOT moved aside"
fi
if jq -e '.detected_defects | map(select(.defect_class == "HANDOFF_MISLOCATED")) | length >= 1' \
     "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_708.json" >/dev/null 2>&1; then
  common_test_pass "invariant: HANDOFF_MISLOCATED recorded in the multi-state file (not just the loop guard)"
else
  common_test_fail "invariant: no HANDOFF_MISLOCATED recorded in the multi-state file"
fi
# The task's own outcome (recovered via .return-meta.json, since no handoff sits at the correct
# path) must still resolve normally -- the sweep is a side observation, never a gate.
if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "invariant: the stray-handoff sweep never blocks this dispatch's own outcome resolution"
else
  common_test_fail "invariant: expected verdict=ok despite the stray handoff, got: $LAST_STDOUT ($LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Invariant: entry-point fd-3 emit discipline (mirrors orchestrate-cycle-plan.sh's own Group 16).
#
# update-task-status.sh's own final confirmation lines (`OK: ... status -> ...` /
# `OK: ... state.json already at ... (no-op)`) are written unconditionally to STDOUT for every
# live, non-dry-run call -- including postflight calls, since it is one shared script used by
# both preflight and postflight. skill_postflight_update invokes it directly, NOT through any
# capture-and-parse wrapper, and after this phase's `exec 3>&1 1>&2` entry-point redirect it
# carries no per-call-site `>&2` guard of its own any more (the prior stopgap was removed as
# redundant). This uses the REAL, unmodified update-task-status.sh (already copied into the
# sandbox by setup_sandbox) rather than a stub, since the real script's own final lines already
# reproduce the exact shape this phase fixes structurally.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Invariant: entry-point fd-3 redirect keeps the postflight verdict JSON pure against update-task-status.sh's own stdout confirmation"
setup_sandbox
candidate_num=1601
mkdir -p "$WORKDIR/specs/${candidate_num}_candidate"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${candidate_num}, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #${candidate_num} -- fd-3 emit discipline invariant", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/${candidate_num}_candidate/.orchestrator-loop-guard" <<EOF
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/${candidate_num}_candidate/.return-meta.json" <<EOF
{"status":"planned","dispatch_seq":1,"artifacts":[],"metadata":{"phase_count":0,"estimated_hours":1}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut "specs/${candidate_num}_candidate" --session sess_fd3 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file "specs/${candidate_num}_candidate/.orchestrator-loop-guard" \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" "$candidate_num"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "invariant (fd-3): SUT exits 0 with the real update-task-status.sh confirmation on its own stdout"
else
  common_test_fail "invariant (fd-3): SUT exited $LAST_EXIT ($LAST_STDERR)"
fi

if echo "$LAST_STDOUT" | jq -e . >/dev/null 2>&1; then
  common_test_pass "invariant (fd-3): stdout parses as a single JSON object"
else
  common_test_fail "invariant (fd-3): stdout is not parseable JSON -- '$LAST_STDOUT'"
fi

g_fd3_lines=$(printf '%s\n' "$LAST_STDOUT" | grep -c . || true)
if [ "$g_fd3_lines" -eq 1 ]; then
  common_test_pass "invariant (fd-3): stdout is exactly one line (no confirmation preamble)"
else
  common_test_fail "invariant (fd-3): expected exactly 1 stdout line, got $g_fd3_lines: '$LAST_STDOUT'"
fi

if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "invariant (fd-3): verdict=ok, the underlying postflight write still succeeded"
else
  common_test_fail "invariant (fd-3): expected verdict=ok, got: $LAST_STDOUT"
fi

g_fd3_marker="OK: task ${candidate_num}"
if echo "$LAST_STDERR" | grep -qF "$g_fd3_marker"; then
  common_test_pass "invariant (fd-3): update-task-status.sh's own stdout confirmation landed on stderr, not the data channel"
else
  common_test_fail "invariant (fd-3): expected update-task-status.sh's confirmation on stderr; got: '$LAST_STDERR'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Invariant: pending_dispatch ledger clearing (Item (b)'s durable cross-invocation half). Any
# postflight outcome is proof the composition that recorded pending_dispatch was consumed, so
# this script clears it unconditionally as one of its first writes -- engine-agnostic (targets
# the durable per-task .orchestrator-loop-guard file directly, not the ephemeral mt_state_file).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Invariant: pending_dispatch is cleared from the durable loop-guard file on any postflight outcome"
setup_sandbox
pd_candidate_num=1602
mkdir -p "$WORKDIR/specs/${pd_candidate_num}_candidate/summaries"
echo x > "$WORKDIR/specs/${pd_candidate_num}_candidate/summaries/01_x-summary.md"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${pd_candidate_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #${pd_candidate_num} -- pending_dispatch clearing invariant", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/${pd_candidate_num}_candidate/.orchestrator-loop-guard" <<EOF
{"dispatch_seq_counter": 5, "detected_defects": [], "infra_failures": 0, "cycle_count": 3, "pending_dispatch": {"seq": 5, "phase": "implement", "forced": false, "dispatch_file": "/fake/path.md", "recorded_at": "2026-01-01T00:00:00Z"}}
EOF
future_window=$(( $(now_ts) + 500 ))
cat > "$WORKDIR/specs/${pd_candidate_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":5,"artifacts":[{"type":"summary","path":"specs/${pd_candidate_num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1}}
EOF
touch -d "@${future_window}" "$WORKDIR/specs/${pd_candidate_num}_candidate/.return-meta.json" 2>/dev/null || true
run_sut "specs/${pd_candidate_num}_candidate" --session sess_pd --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file "specs/${pd_candidate_num}_candidate/.orchestrator-loop-guard" \
  --dispatch-seq 5 --dispatch-start-ts "$future_window" "$pd_candidate_num"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "invariant (pending-dispatch): SUT exits 0"
else
  common_test_fail "invariant (pending-dispatch): SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
pd_guard_file="$WORKDIR/specs/${pd_candidate_num}_candidate/.orchestrator-loop-guard"
if jq -e '.pending_dispatch == null or has("pending_dispatch") == false' "$pd_guard_file" >/dev/null 2>&1; then
  common_test_pass "invariant (pending-dispatch): pending_dispatch was cleared from the durable loop-guard file"
else
  common_test_fail "invariant (pending-dispatch): pending_dispatch still present: $(cat "$pd_guard_file")"
fi
if [ "$(jq -r '.cycle_count' "$pd_guard_file" 2>/dev/null)" = "3" ]; then
  common_test_pass "invariant (pending-dispatch): every other loop-guard field (cycle_count) is preserved"
else
  common_test_fail "invariant (pending-dispatch): cycle_count was not preserved: $(cat "$pd_guard_file")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Characterization (Part 2 of this task's own dispatch): does the WORK (j) multi-state
# `cycle_modified_files` accumulation block survive a REAL exit-6 deploy-pending postflight
# refusal, within a single invocation? Drives the actual completion-deploy gate (not a stub) via
# build_deploy_stale_fixture, exactly as test-postflight-deploy-gate.sh's Case 1 does. This is
# the regression anchor named at the WORK (j) block's guard comment in
# orchestrate-cycle-postflight.sh -- do not re-gate that block on dispatch_status/verdict/the
# postflight rc without updating this case.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Characterization: cycle_modified_files accumulates across a real exit-6 deploy-pending postflight refusal"
setup_sandbox
dp_candidate_num=709
mkdir -p "$WORKDIR/specs/${dp_candidate_num}_candidate"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${dp_candidate_num}, "project_name": "candidate", "task_type": "meta", "status": "implementing", "description": "candidate #${dp_candidate_num} -- deploy-pending refusal characterization", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
build_deploy_stale_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_709.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"709": 1}, "dispatch_start_ts": {}, "cycle_modified_files": []}
EOF
cat > "$WORKDIR/specs/${dp_candidate_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["agent-system/extensions/core/scripts/foo.sh"]}
EOF
run_sut "specs/${dp_candidate_num}_candidate" --session sess_709 --phase implement --task-type meta \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$dp_candidate_num"

if echo "$LAST_STDERR" | grep -q "extension 'core' is stale"; then
  common_test_pass "characterization: the completion-deploy gate refused (exit-6 refusal message present on stderr)"
else
  common_test_fail "characterization: expected the deploy-check refusal message on stderr, got: $LAST_STDERR"
fi
dp_status_after="$(jq -r --argjson n "$dp_candidate_num" '.active_projects[] | select(.project_number==$n) | .status' "$STATE_FILE" 2>/dev/null)"
if [ "$dp_status_after" = "implementing" ]; then
  common_test_pass "characterization: state.json status unchanged (still implementing) after the refusal -- the refusal is real, not a false one"
else
  common_test_fail "characterization: expected status still 'implementing' after refusal, got: $dp_status_after"
fi
dp_mt_file="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_709.json"
if jq -e '.cycle_modified_files == ["agent-system/extensions/core/scripts/foo.sh"]' "$dp_mt_file" >/dev/null 2>&1; then
  common_test_pass "characterization: cycle_modified_files accumulated the refused task's modified_files despite the exit-6 refusal"
else
  common_test_fail "characterization: cycle_modified_files did not accumulate after the refusal: $(cat "$dp_mt_file" 2>/dev/null)"
fi
if jq -e '.deploy_pending == true' "$WORKDIR/specs/${dp_candidate_num}_candidate/.return-meta.json" >/dev/null 2>&1; then
  common_test_pass "characterization: deploy_pending marker recorded on .return-meta.json (the durable cross-invocation signal the checkpoint widening consumes)"
else
  common_test_fail "characterization: deploy_pending marker missing from .return-meta.json: $(cat "$WORKDIR/specs/${dp_candidate_num}_candidate/.return-meta.json" 2>/dev/null)"
fi

# ─── Regression-anchor check: temporarily re-gate the WORK (j) accumulation block on a
# deliberately-false condition, confirm the same fixture goes RED, then rely on the next
# setup_sandbox call to discard it -- proves this case actually exercises the block rather than
# passing vacuously. The mutation is applied to $SUT, the sandbox copy setup_sandbox produces,
# after setup_sandbox has already populated it: setup_sandbox always re-copies $SUT from
# $CORE_DIR, so a mutation applied before setup_sandbox runs would be erased by it. Because the
# real source-store file is never written, there is no window in which a concurrent reader can
# observe a broken collaborator script, and no backup/restore step or EXIT trap is needed. ──────
common_test_info "Characterization: regression-anchor self-check (temporarily re-gating WORK (j) must flip this case red)"
anchor_marker='# Accumulate modified_files into cycle_modified_files HERE (not re-read later)'
ANCHOR_SRC="$CORE_DIR/orchestrate-cycle-postflight.sh"
setup_sandbox
if grep -qF "$anchor_marker" "$ANCHOR_SRC"; then
  # Wrap the accumulation loop's own `while` line in a deliberately-false condition, applied to
  # the sandbox copy under test ($SUT) rather than to $ANCHOR_SRC.
  sed -i "s/^    while IFS= read -r f; do\$/    while false \&\& IFS= read -r f; do/" "$SUT"
  if grep -qE '^[[:space:]]*while false[[:space:]]*&&' "$SUT"; then
    common_test_pass "characterization: the deliberate-false re-gate applied to the sandbox copy under test (sed was not a silent no-op)"
  else
    common_test_fail "characterization: the deliberate-false re-gate sed matched nothing in $SUT -- the anchor would pass vacuously"
  fi

  mkdir -p "$WORKDIR/specs/${dp_candidate_num}_candidate"
  write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${dp_candidate_num}, "project_name": "candidate", "task_type": "meta", "status": "implementing", "description": "candidate #${dp_candidate_num} -- deploy-pending refusal characterization (anchor check)", "dependencies": [], "file_scope": []}]}
EOF
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  commit_fixture
  build_deploy_stale_fixture
  cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_709.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"709": 1}, "dispatch_start_ts": {}, "cycle_modified_files": []}
EOF
  cat > "$WORKDIR/specs/${dp_candidate_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["agent-system/extensions/core/scripts/foo.sh"]}
EOF
  run_sut "specs/${dp_candidate_num}_candidate" --session sess_709 --phase implement --task-type meta \
    --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$dp_candidate_num"

  if jq -e '.cycle_modified_files == []' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_709.json" >/dev/null 2>&1; then
    common_test_pass "characterization: artificially re-gating the WORK (j) block flips this case red (anchor confirmed live)"
  else
    common_test_fail "characterization: artificially re-gating the WORK (j) block did NOT flip this case red -- the case is not exercising the block"
  fi
else
  common_test_fail "characterization: WORK (j) accumulation block's anchor comment not found in $ANCHOR_SRC -- regression-anchor self-check cannot run"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Phase 2: a deploy-pending refusal (postflight_rc==6) makes the outcome HONEST -- verdict=defer
# and the paused commit message, not verdict=ok / "complete implementation" -- even though the
# phase-accounting gate (skill_gate_completion_claim) itself passed.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Phase 2: a deploy-pending-refused implemented postflight yields verdict=defer and the paused commit message"
setup_sandbox
dp2_candidate_num=710
mkdir -p "$WORKDIR/specs/${dp2_candidate_num}_candidate"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${dp2_candidate_num}, "project_name": "candidate", "task_type": "meta", "status": "implementing", "description": "candidate #${dp2_candidate_num} -- deploy-pending verdict/commit-message honesty", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
build_deploy_stale_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_710.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"710": 1}, "dispatch_start_ts": {}, "cycle_modified_files": []}
EOF
cat > "$WORKDIR/specs/${dp2_candidate_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["agent-system/extensions/core/scripts/foo.sh"]}
EOF
before_head_710=$(cd "$WORKDIR" && git rev-parse HEAD)
run_sut "specs/${dp2_candidate_num}_candidate" --session sess_710 --phase implement --task-type meta \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$dp2_candidate_num"
after_head_710=$(cd "$WORKDIR" && git rev-parse HEAD)
after_subject_710=$(cd "$WORKDIR" && git log -1 --format=%s)

if [ "$(jqf '.verdict')" = "defer" ]; then
  common_test_pass "phase 2: verdict=defer on a deploy-pending-refused implemented postflight"
else
  common_test_fail "phase 2: expected verdict=defer, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -q "DEPLOY-PENDING: task ${dp2_candidate_num}"; then
  common_test_pass "phase 2: the operator-facing deferred-convergence notice is printed on stderr"
else
  common_test_fail "phase 2: expected a DEPLOY-PENDING notice on stderr, got: $LAST_STDERR"
fi
# Corrected-message assertion: the trailing clause now describes the delivered two-outcome
# structure (checkpoint deploys and then automatically reconciles this candidate's status) rather
# than the old, unconditional "no manual action needed" assurance that did not hold in either
# observed incident. A distinctive substring of the NEW wording, leaving the pre-existing prefix
# assertion immediately above untouched.
if echo "$LAST_STDERR" | grep -q "automatically reconciles this task's status"; then
  common_test_pass "phase 2: the DEPLOY-PENDING notice carries the corrected trailing clause (automatic reconcile, not an unconditional 'no manual action needed')"
else
  common_test_fail "phase 2: expected the corrected trailing clause on the DEPLOY-PENDING notice, got: $LAST_STDERR"
fi
if [ "$before_head_710" != "$after_head_710" ] && [ "$after_subject_710" = "task ${dp2_candidate_num}: orchestration paused (cycle 0)" ]; then
  common_test_pass "phase 2: the commit message is the paused message, not 'complete implementation'"
else
  common_test_fail "phase 2: expected commit subject 'task ${dp2_candidate_num}: orchestration paused (cycle 0)', got: '$after_subject_710' (head moved: $([ "$before_head_710" != "$after_head_710" ] && echo yes || echo no))"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Phase 2 (contrast case): the UNREFUSED implemented path still yields verdict=ok and the
# ordinary completion commit message -- the honesty fix must not touch the non-refused path.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Phase 2 (contrast): an unrefused implemented postflight still yields verdict=ok and the completion commit message"
setup_sandbox
ur_candidate_num=711
mkdir -p "$WORKDIR/specs/${ur_candidate_num}_candidate/summaries"
echo x > "$WORKDIR/specs/${ur_candidate_num}_candidate/summaries/01_x-summary.md"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${ur_candidate_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #${ur_candidate_num} -- unrefused contrast case", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/${ur_candidate_num}_candidate/.orchestrator-loop-guard" <<EOF
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/${ur_candidate_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${ur_candidate_num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/${ur_candidate_num}_candidate/summaries/01_x-summary.md"]}
EOF
run_sut "specs/${ur_candidate_num}_candidate" --session sess_711 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file "specs/${ur_candidate_num}_candidate/.orchestrator-loop-guard" \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$ur_candidate_num"
after_subject_711=$(cd "$WORKDIR" && git log -1 --format=%s)

if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "phase 2 (contrast): verdict=ok on an unrefused implemented postflight"
else
  common_test_fail "phase 2 (contrast): expected verdict=ok, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if [ "$after_subject_711" = "task ${ur_candidate_num}: complete implementation" ]; then
  common_test_pass "phase 2 (contrast): the commit message is still 'complete implementation' when unrefused"
else
  common_test_fail "phase 2 (contrast): expected commit subject 'task ${ur_candidate_num}: complete implementation', got: '$after_subject_711'"
fi
if echo "$LAST_STDERR" | grep -q "DEPLOY-PENDING:"; then
  common_test_fail "phase 2 (contrast): unexpected DEPLOY-PENDING notice on an unrefused path"
else
  common_test_pass "phase 2 (contrast): no DEPLOY-PENDING notice on the unrefused path"
fi
# task-ref-ok:begin category 6-adjacent: "task #999" below is synthetic fixture data (the
# holder identity a manually-acquired task-lock.sh claim reports back) exercising
# git-commit-scoped.sh's own V5 refusal message shape -- never a citation of this repo's own
# ephemeral task tracker. 999 is arbitrary and carries no relationship to any real
# specs/{NNN}_{SLUG}/ task directory.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Phase 9: WORK (i)'s scoped commit now passes --task through to git-commit-scoped.sh's V5
# contended-path refusal. A foreign live claim on the task's own self-reported modified_files
# entry (a RELATIVE path, exactly as it appears in stage_paths -- unlike specs/state.json, which
# WORK (i) always resolves to an ABSOLUTE path and so can never exact-match a manifest's own
# relative declared paths) makes the per-task commit fall through to the per-code exit-branch
# below, verified here against the REAL git-commit-scoped.sh and task-lock.sh copies this suite
# already stages. Exit 3 (V5) falls into the loud `2|3|4|5|6` bucket, NOT the old bare
# non-blocking WARNING -- it was folded into that bucket specifically so a caller branches on it;
# see this script's own exit-code commentary.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Phase 9: WORK (i)'s commit call passes --task through to git-commit-scoped.sh's V5 refusal"
setup_sandbox
p9_num=750
p9_summary="specs/${p9_num}_candidate/summaries/01_x-summary.md"
mkdir -p "$WORKDIR/specs/${p9_num}_candidate/summaries"
echo x > "$WORKDIR/$p9_summary"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${p9_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #${p9_num} -- V5 wiring smoke test", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/${p9_num}_candidate/.orchestrator-loop-guard" <<EOF
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/${p9_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"${p9_summary}","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["${p9_summary}"]}
EOF
mkdir -p "$WORKDIR/specs/.contention-manifest"
cat > "$WORKDIR/specs/.contention-manifest/sess_p9.json" <<EOF
{"session_id":"sess_p9","cycle":1,"generated_at":"2026-01-01T00:00:00Z","contended":[{"path":"${p9_summary}","tasks":[${p9_num},999],"granularity":"file"}]}
EOF
( cd "$WORKDIR" && bash .claude/scripts/task-lock.sh claim-acquire "$p9_summary" 999 sess_p9_other >/dev/null )
before_p9=$(cd "$WORKDIR" && git rev-list --count HEAD)
run_sut "specs/${p9_num}_candidate" --session "sess_p9" --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file "specs/${p9_num}_candidate/.orchestrator-loop-guard" \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$p9_num"
after_p9=$(cd "$WORKDIR" && git rev-list --count HEAD)

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "phase 9: postflight still exits 0 despite the commit being refused (non-blocking)"
else
  common_test_fail "phase 9: postflight exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -q "Verified Finding V5" && echo "$LAST_STDERR" | grep -q "task #999"; then
  common_test_pass "phase 9: the V5 contended-path refusal notice reached postflight's own diagnostic stream, naming the holding task"
else
  common_test_fail "phase 9: expected a V5 refusal notice naming task #999 on stderr, got: $LAST_STDERR"
fi
if grep -q "ERROR: git-commit-scoped.sh exited 3 for task ${p9_num}" <<< "$LAST_STDERR"; then
  common_test_pass "phase 9: the V5 refusal (exit 3) takes the loud, attributable ERROR branch, not the old bare non-blocking WARNING"
else
  common_test_fail "phase 9: expected a loud ERROR naming exit 3 for task ${p9_num}; got: $LAST_STDERR"
fi
if [ "$after_p9" -eq "$before_p9" ]; then
  common_test_pass "phase 9: no commit landed while the claim was held (HEAD unchanged)"
else
  common_test_fail "phase 9: expected HEAD unchanged, before=$before_p9 after=$after_p9"
fi
( cd "$WORKDIR" && bash .claude/scripts/task-lock.sh claim-release "$p9_summary" 999 >/dev/null 2>&1 )
# task-ref-ok:end

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 950: WORK (l) positive -- a researched outcome with a bare-string partial_progress WARNs
# on stderr naming the dispatched agent, still completes (verdict=ok, status->researched), and
# records RETURN_META_SCHEMA_VIOLATION attributed to the dispatched agent -- the exact opposite
# of the observed harm this task's dispatch names (a discarded, validated research report).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 950: return-meta schema probe WARNs and records on a bare-string partial_progress, dispatch still completes"
setup_sandbox
stub_agent_file general-research-agent
mkdir -p "$WORKDIR/specs/950_candidate/reports"
echo "real findings" > "$WORKDIR/specs/950_candidate/reports/01_x-report.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 950, "project_name": "candidate", "task_type": "general", "status": "researching", "description": "candidate #950 -- return-meta schema probe positive case", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/950_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/950_candidate/.return-meta.json" <<'EOF'
{"status":"researched","dispatch_seq":1,"partial_progress":"Research complete; report written; metadata finalized","artifacts":[{"type":"report","path":"specs/950_candidate/reports/01_x-report.md","summary":"real findings"}],"metadata":{}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/950_candidate --session sess_950 --phase research --task-type general \
  --agent general-research-agent --loop-guard-file specs/950_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 950

if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "case 950: dispatch still completes (verdict=ok) despite the schema violation"
else
  common_test_fail "case 950: expected verdict=ok, got: $LAST_STDOUT ($LAST_STDERR)"
fi
new_status_950=$(jq -r --argjson n 950 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_950" = "researched" ]; then
  common_test_pass "case 950: task status is still persisted (advanced to researched)"
else
  common_test_fail "case 950: expected status=researched, got: $new_status_950"
fi
if echo "$LAST_STDERR" | grep -q "WARN:" && echo "$LAST_STDERR" | grep -q "general-research-agent" && echo "$LAST_STDERR" | grep -q "partial_progress"; then
  common_test_pass "case 950: a WARN notice naming the dispatched agent and partial_progress appears on stderr"
else
  common_test_fail "case 950: expected a WARN notice naming the agent and partial_progress, got: $LAST_STDERR"
fi
case_950_defect_count=$(jq '.detected_defects | map(select(.defect_class == "RETURN_META_SCHEMA_VIOLATION")) | length' \
  "$WORKDIR/specs/950_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_950_defect_count" = "1" ]; then
  common_test_pass "case 950: exactly one RETURN_META_SCHEMA_VIOLATION defect row recorded"
else
  common_test_fail "case 950: expected exactly 1 RETURN_META_SCHEMA_VIOLATION defect, got $case_950_defect_count"
fi
if jq -e '.detected_defects[] | select(.defect_class == "RETURN_META_SCHEMA_VIOLATION") | .attributed_source_path == "agent-system/extensions/core/agents/general-research-agent.md"' \
     "$WORKDIR/specs/950_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "case 950: RETURN_META_SCHEMA_VIOLATION attributed to the dispatched agent's own file"
else
  common_test_fail "case 950: RETURN_META_SCHEMA_VIOLATION attribution did not resolve to the dispatched agent's file"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 951: the --dry-run variant of Case 950 -- asserts the [dry-run] would record line and
# performs no recorder call / no detected_defects write (the recorder path cannot run live from
# the source store under deploy-root-guard, so the --dry-run line is this suite's way of
# exercising the recorder-adjacent branch without needing the recorder to run, matching the
# sibling fixtures' idiom for recorder-adjacent assertions elsewhere in this file).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 951: --dry-run variant asserts the [dry-run] would record line, no recorder call"
setup_sandbox
mkdir -p "$WORKDIR/specs/951_candidate/reports"
echo "real findings" > "$WORKDIR/specs/951_candidate/reports/01_x-report.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 951, "project_name": "candidate", "task_type": "general", "status": "researching", "description": "candidate #951 -- return-meta schema probe dry-run variant", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/951_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/951_candidate/.return-meta.json" <<'EOF'
{"status":"researched","dispatch_seq":1,"partial_progress":"Research complete; report written; metadata finalized","artifacts":[{"type":"report","path":"specs/951_candidate/reports/01_x-report.md","summary":"real findings"}],"metadata":{}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/951_candidate --session sess_951 --phase research --task-type general \
  --agent general-research-agent --loop-guard-file specs/951_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" --dry-run 951

if echo "$LAST_STDERR" | grep -q '\[dry-run\] would record RETURN_META_SCHEMA_VIOLATION'; then
  common_test_pass "case 951: --dry-run prints the would-record line for RETURN_META_SCHEMA_VIOLATION"
else
  common_test_fail "case 951: expected the [dry-run] would record RETURN_META_SCHEMA_VIOLATION line, got: $LAST_STDERR"
fi
case_951_defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/951_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_951_defect_count" = "0" ]; then
  common_test_pass "case 951: --dry-run performs no detected_defects write"
else
  common_test_fail "case 951: expected 0 detected_defects under --dry-run, got $case_951_defect_count"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 952: the noise guard -- a non-canonical but intentional status value (e.g. an
# extension-local success vocabulary) with NO partial_progress field produces NO WARN notice and
# NO RETURN_META_SCHEMA_VIOLATION record/dry-run line. This is the test that would catch a future
# regression where the probe is switched to branch on the validator's aggregate exit code instead
# of its partial_progress-specific output (which would re-fire on every status-vocabulary
# [FAIL], exactly the deferred blocker this task's dispatch names).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 952: noise guard -- a non-canonical status with no partial_progress produces no probe output"
setup_sandbox
stub_agent_file general-research-agent
mkdir -p "$WORKDIR/specs/952_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 952, "project_name": "candidate", "task_type": "general", "status": "researching", "description": "candidate #952 -- noise guard fixture (non-canonical status, no partial_progress)", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/952_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/952_candidate/.return-meta.json" <<'EOF'
{"status":"consulted","dispatch_seq":1,"artifacts":[],"metadata":{"session_id":"sess_1","agent_type":"general-research-agent","delegation_depth":1,"delegation_path":["a","b"]}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/952_candidate --session sess_952 --phase research --task-type general \
  --agent general-research-agent --loop-guard-file specs/952_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 952

if echo "$LAST_STDERR" | grep -q "RETURN_META_SCHEMA_VIOLATION"; then
  common_test_fail "case 952: unexpected RETURN_META_SCHEMA_VIOLATION mention on stderr for a status-only violation, got: $LAST_STDERR"
else
  common_test_pass "case 952: no RETURN_META_SCHEMA_VIOLATION mention on stderr -- the probe does not fire on the validator's aggregate exit code"
fi
case_952_defect_count=$(jq '.detected_defects | map(select(.defect_class == "RETURN_META_SCHEMA_VIOLATION")) | length' \
  "$WORKDIR/specs/952_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_952_defect_count" = "0" ]; then
  common_test_pass "case 952: zero RETURN_META_SCHEMA_VIOLATION defects recorded -- the noise-regression guard holds"
else
  common_test_fail "case 952: expected 0 RETURN_META_SCHEMA_VIOLATION defects, got $case_952_defect_count"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 850: Item 2 durable-ledger proof -- an unresolvable --dispatched-agent (no stub_agent_file
# call, no .claude-extensions.json: both of system-defect-record.sh's agent-resolution routes
# fail inside this sandbox) must still land a durable system_defect row for
# RETURN_META_SCHEMA_VIOLATION, via the new --attributed-path-fallback. Trigger shape is the
# cited incident's own: partial_progress present alongside status='blocked' (validate-return-
# meta.sh Check 6's "must be absent unless status is in_progress or partial" failure). BEFORE
# this phase's fix, this exact fixture produced only the non-fatal note on stderr and no row at
# all (the recorder refused with exit 3, masked by 2>/dev/null) -- this is the direct proof the
# recording path is now repaired, not merely argued about.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 850: RETURN_META_SCHEMA_VIOLATION lands a durable row even when --dispatched-agent cannot resolve by either route"
setup_sandbox
mkdir -p "$WORKDIR/specs/850_candidate/summaries"
echo x > "$WORKDIR/specs/850_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 850, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #850 -- Item 2 durable-ledger proof, unresolvable agent", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/850_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
# Deliberately NO stub_agent_file call and NO .claude-extensions.json -- --dispatched-agent
# "general-implementation-agent" cannot resolve by either of system-defect-record.sh's routes.
cat > "$WORKDIR/specs/850_candidate/.return-meta.json" <<'EOF'
{"status":"blocked","dispatch_seq":1,"partial_progress":{"stage":"needs_input","details":"blocked on a choice"},"artifacts":[{"type":"summary","path":"specs/850_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/850_candidate --session sess_850 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/850_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 850

if echo "$LAST_STDERR" | grep -q "system-defect recording failed"; then
  common_test_fail "case 850: recorder still refuses (non-fatal note present) -- the fallback did not rescue this call, got: $LAST_STDERR"
else
  common_test_pass "case 850: no 'system-defect recording failed' note -- the recorder no longer refuses this call"
fi
case_850_defect_count=$(jq '.detected_defects | map(select(.defect_class == "RETURN_META_SCHEMA_VIOLATION")) | length' \
  "$WORKDIR/specs/850_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_850_defect_count" = "1" ]; then
  common_test_pass "case 850: exactly one RETURN_META_SCHEMA_VIOLATION defect row recorded in the loop guard"
else
  common_test_fail "case 850: expected exactly 1 RETURN_META_SCHEMA_VIOLATION defect, got $case_850_defect_count"
fi
# The direct proof at the durable-ledger level, not just the loop-guard mirror: a system_defect
# row with defect_class=RETURN_META_SCHEMA_VIOLATION must land in the sandbox's specs/events.jsonl.
if [ -f "$WORKDIR/specs/events.jsonl" ] && \
   jq -e 'select(.event_type == "system_defect" and (.detail.defect_class // "") == "RETURN_META_SCHEMA_VIOLATION")' \
     "$WORKDIR/specs/events.jsonl" >/dev/null 2>&1; then
  common_test_pass "case 850: a durable system_defect row for RETURN_META_SCHEMA_VIOLATION landed in specs/events.jsonl"
else
  common_test_fail "case 850: expected a durable system_defect/RETURN_META_SCHEMA_VIOLATION row in specs/events.jsonl, found none"
fi
case_850_attributed_path=$(jq -r '.detected_defects[] | select(.defect_class == "RETURN_META_SCHEMA_VIOLATION") | .attributed_source_path' \
  "$WORKDIR/specs/850_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_850_attributed_path" = "agent-system/extensions/core/skills/skill-orchestrate/SKILL.md" ]; then
  common_test_pass "case 850: attributed to the fallback path (skill-orchestrate/SKILL.md), since neither agent-resolution route could resolve"
else
  common_test_fail "case 850: expected fallback attribution to skill-orchestrate/SKILL.md, got $case_850_attributed_path"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 851: companion negative control for Case 850 -- same trigger shape, but stub_agent_file IS
# called, so the glob route resolves. Pins that the fallback never displaces per-agent attribution
# when a real resolution route succeeds (no fidelity loss, per Decision D1).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 851: negative control -- a resolvable agent still attributes to the agent file, never to the fallback"
setup_sandbox
stub_agent_file general-implementation-agent
mkdir -p "$WORKDIR/specs/851_candidate/summaries"
echo x > "$WORKDIR/specs/851_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 851, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #851 -- Item 2 attribution negative control, resolvable agent", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/851_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/851_candidate/.return-meta.json" <<'EOF'
{"status":"blocked","dispatch_seq":1,"partial_progress":{"stage":"needs_input","details":"blocked on a choice"},"artifacts":[{"type":"summary","path":"specs/851_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/851_candidate --session sess_851 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/851_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 851

case_851_attributed_path=$(jq -r '.detected_defects[] | select(.defect_class == "RETURN_META_SCHEMA_VIOLATION") | .attributed_source_path' \
  "$WORKDIR/specs/851_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_851_attributed_path" = "agent-system/extensions/core/agents/general-implementation-agent.md" ]; then
  common_test_pass "case 851: attributed to the resolved agent file, not the fallback (no fidelity loss)"
else
  common_test_fail "case 851: expected attribution to the agent file, got $case_851_attributed_path"
fi
if [ -f "$WORKDIR/specs/events.jsonl" ] && \
   jq -e 'select(.event_type == "system_defect" and (.detail.defect_class // "") == "RETURN_META_SCHEMA_VIOLATION" and (.detail.attributed_source_path // "") == "agent-system/extensions/core/agents/general-implementation-agent.md")' \
     "$WORKDIR/specs/events.jsonl" >/dev/null 2>&1; then
  common_test_pass "case 851: the durable events.jsonl row also carries the agent-file attribution"
else
  common_test_fail "case 851: expected the durable row's attributed_source_path to name the agent file"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 953: a fully well-formed .return-meta.json (no partial_progress field, everything else
# valid) produces no probe output at all.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 953: a fully well-formed .return-meta.json produces no probe output at all"
setup_sandbox
stub_agent_file general-implementation-agent
mkdir -p "$WORKDIR/specs/953_candidate/summaries"
echo x > "$WORKDIR/specs/953_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 953, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #953 -- fully well-formed return-meta, no probe output", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/953_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/953_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/953_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"session_id":"sess_1","agent_type":"general-implementation-agent","delegation_depth":1,"delegation_path":["a","b"],"phases_completed":1,"phases_total":1}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/953_candidate --session sess_953 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/953_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 953

if echo "$LAST_STDERR" | grep -q "RETURN_META_SCHEMA_VIOLATION" || echo "$LAST_STDERR" | grep -qi "partial_progress"; then
  common_test_fail "case 953: unexpected return-meta schema probe output for a fully well-formed file, got: $LAST_STDERR"
else
  common_test_pass "case 953: a fully well-formed .return-meta.json produces no probe output at all"
fi
case_953_defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/953_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_953_defect_count" = "0" ]; then
  common_test_pass "case 953: zero defects of any kind recorded for a clean success"
else
  common_test_fail "case 953: expected 0 detected_defects, got $case_953_defect_count"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# ADDITIVE: push-consent relay cases (context/standards/push-consent-relay.md). Every case above
# this point is unchanged -- these only ADD coverage for the push-consent specialization of the
# user_decision relay (Acceptance 5 above already covers the general case).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Push-consent (1): a blocking:true push-class user_decision relays as verdict=ask_user, and this script writes no .decisions.json entry itself"
setup_sandbox
mkdir -p "$WORKDIR/specs/960_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 960, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #960 -- push-consent relay", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/960_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/960_candidate/.return-meta.json" <<'EOF'
{"status":"partial","dispatch_seq":1,"partial_progress":{"stage":"needs_push_authorization","details":"sanctioned endpoint is a push"},"user_decision":{"question":"This task's sanctioned endpoint is pushing feature-x to origin (a1b2c3d, 3 commits ahead, no force). May I request authorization?","options":["Grant via /please push origin feature-x (a1b2c3d, 3 commits ahead, no force)","Do not authorize; the task stops at its current commit"],"recommended":"Grant via /please push origin feature-x (a1b2c3d, 3 commits ahead, no force)","blocking":true}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/960_candidate --session sess_960 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/960_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 960

if [ "$(jqf '.verdict')" = "ask_user" ]; then
  common_test_pass "push-consent (1): verdict=ask_user for a push-class user_decision"
else
  common_test_fail "push-consent (1): expected verdict=ask_user, got: $LAST_STDOUT"
fi
if [ "$(jqf '.user_decision.blocking')" = "true" ]; then
  common_test_pass "push-consent (1): blocking=true is relayed intact"
else
  common_test_fail "push-consent (1): expected blocking=true in the relayed payload, got: $(jqf '.user_decision')"
fi
if [ -f "$WORKDIR/specs/960_candidate/.decisions.json" ]; then
  common_test_fail "push-consent (1): postflight must never write .decisions.json itself, but the file exists"
else
  common_test_pass "push-consent (1): no .decisions.json written by postflight (relay only, never resolved)"
fi

common_test_info "Push-consent (2): a blocking:false push-class user_decision is a contract violation the agent-facing docs name explicitly -- this script still relays it as ask_user rather than silently treating it as non-blocking, since the relay layer itself has no way to detect the violation"
setup_sandbox
mkdir -p "$WORKDIR/specs/961_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 961, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #961 -- push-consent blocking:false", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/961_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/961_candidate/.return-meta.json" <<'EOF'
{"status":"partial","dispatch_seq":1,"partial_progress":{"stage":"needs_push_authorization","details":"push request, mis-set to non-blocking"},"user_decision":{"question":"May I push?","options":["Grant via /please push origin feature-x","Do not authorize"],"recommended":"Grant via /please push origin feature-x","blocking":false}}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/961_candidate --session sess_961 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/961_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 961

if [ "$(jqf '.verdict')" = "ask_user" ]; then
  common_test_pass "push-consent (2): relay still resolves verdict=ask_user regardless of the payload's own blocking value (the relay layer surfaces what the agent set; context/standards/push-consent-relay.md's contract that this class MUST be blocking:true is an agent/doc-authoring-time rule, not something this relay script enforces)"
else
  common_test_fail "push-consent (2): expected verdict=ask_user, got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Skeleton follow-up reporting (context/standards/status-markers.md's [COMPLETED] subsection):
# a skeleton=true final implement handoff with a two-entry sorry_inventory (one strategic, one
# not) surfaces its strategic sorry in all three channels -- stderr, completion_summary, and the
# append-only skeleton_follow_ups state.json field -- while still reaching the ordinary
# [COMPLETED] transition through skill_gate_completion_claim's unconditional Case 2 allow
# (phases_completed >= phases_total > 0, read straight off the handoff). This is the
# handoff-present (trusted, matching dispatch_seq, fresh mtime) path -- distinct from every
# Acceptance (1)-(4) case above, which deliberately stales/mismatches the handoff to exercise
# the recovery fallback instead.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Skeleton follow-up (1): a skeleton=true handoff with a two-entry sorry_inventory reports only the strategic entry"
setup_sandbox
sk_candidate_num=970
mkdir -p "$WORKDIR/specs/${sk_candidate_num}_candidate/summaries"
echo x > "$WORKDIR/specs/${sk_candidate_num}_candidate/summaries/01_x-summary.md"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${sk_candidate_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #${sk_candidate_num} -- skeleton follow-up reporting", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/${sk_candidate_num}_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/${sk_candidate_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${sk_candidate_num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":2,"phases_total":2},"completion_data":{"completion_summary":"Completed the skeleton plan; one strategic sorry remains, tracked below."}}
EOF
cat > "$WORKDIR/specs/${sk_candidate_num}_candidate/.orchestrator-handoff.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"phases_completed":2,"phases_total":2,"skeleton":true,"sorry_inventory":[{"file":"Proof/Foo.lean","line":42,"statement":"theorem foo_bar : P -> Q","strategic":true,"assumption":"assume decidability of X","why_deferred":"requires a separate decidability lemma not yet proven","follow_up_task":"Prove decidability of X for foo_bar"},{"file":"Proof/Baz.lean","line":17,"statement":"lemma baz_qux : R","strategic":false,"assumption":"routine arithmetic","why_deferred":"will be discharged by norm_num once imports settle","follow_up_task":null}]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut "specs/${sk_candidate_num}_candidate" --session "sess_${sk_candidate_num}" --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file "specs/${sk_candidate_num}_candidate/.orchestrator-loop-guard" \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" --cycle-count 3 "$sk_candidate_num"

sk_follow_up_lines=$(echo "$LAST_STDERR" | grep -c "SKELETON FOLLOW-UP" || true)
if [ "$sk_follow_up_lines" = "1" ]; then
  common_test_pass "skeleton follow-up (1a): exactly one SKELETON FOLLOW-UP line on stderr (the non-strategic entry is filtered out)"
else
  common_test_fail "skeleton follow-up (1a): expected exactly 1 SKELETON FOLLOW-UP line, got $sk_follow_up_lines: $LAST_STDERR"
fi
if echo "$LAST_STDERR" | grep -q "SKELETON FOLLOW-UP: Proof/Foo.lean:42"; then
  common_test_pass "skeleton follow-up (1a): the stderr line names the strategic entry's file:line"
else
  common_test_fail "skeleton follow-up (1a): expected a SKELETON FOLLOW-UP line naming Proof/Foo.lean:42, got: $LAST_STDERR"
fi

sk_state_entry=$(jq -c --argjson n "$sk_candidate_num" '.active_projects[] | select(.project_number == $n)' "$STATE_FILE" 2>/dev/null)
if [ "$(echo "$sk_state_entry" | jq -r '.skeleton_follow_ups | length' 2>/dev/null)" = "1" ]; then
  common_test_pass "skeleton follow-up (1b): state.json records exactly one skeleton_follow_ups entry (the strategic one)"
else
  common_test_fail "skeleton follow-up (1b): expected skeleton_follow_ups length 1, got: $sk_state_entry"
fi
if [ "$(echo "$sk_state_entry" | jq -r '.skeleton_follow_ups[0].follow_up_task' 2>/dev/null)" = "Prove decidability of X for foo_bar" ] \
   && [ "$(echo "$sk_state_entry" | jq -r '.skeleton_follow_ups[0].recorded_cycle' 2>/dev/null)" = "3" ] \
   && [ "$(echo "$sk_state_entry" | jq -r '.skeleton_follow_ups[0].session_id' 2>/dev/null)" = "sess_${sk_candidate_num}" ]; then
  common_test_pass "skeleton follow-up (1b): the recorded entry carries follow_up_task, recorded_cycle, and session_id"
else
  common_test_fail "skeleton follow-up (1b): missing/wrong follow_up_task, recorded_cycle, or session_id, got: $sk_state_entry"
fi
if echo "$sk_state_entry" | jq -r '.completion_summary' 2>/dev/null | grep -q "Skeleton follow-ups" \
   && echo "$sk_state_entry" | jq -r '.completion_summary' 2>/dev/null | grep -q "Prove decidability of X for foo_bar"; then
  common_test_pass "skeleton follow-up (1c): completion_summary carries the Skeleton follow-ups block and the strategic entry's follow_up_task"
else
  common_test_fail "skeleton follow-up (1c): completion_summary missing the skeleton follow-up block, got: $(echo "$sk_state_entry" | jq -r '.completion_summary' 2>/dev/null)"
fi
if [ "$(jqf '.verdict')" = "ok" ] && [ "$(echo "$sk_state_entry" | jq -r '.status' 2>/dev/null)" = "completed" ]; then
  common_test_pass "skeleton follow-up (1d): the completion outcome is unchanged -- verdict=ok and task status=completed"
else
  common_test_fail "skeleton follow-up (1d): expected verdict=ok and status=completed, got verdict=$(jqf '.verdict') status=$(echo "$sk_state_entry" | jq -r '.status' 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Skeleton follow-up (2) (contrast): an ordinary (non-skeleton) implemented handoff on the same
# handoff-present path emits zero SKELETON FOLLOW-UP lines and writes no skeleton_follow_ups
# field -- the reporting is gated on handoff.skeleton, not fired unconditionally for every
# implemented completion.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Skeleton follow-up (2) (contrast): a non-skeleton implemented handoff produces no skeleton follow-up output"
setup_sandbox
ns_candidate_num=971
mkdir -p "$WORKDIR/specs/${ns_candidate_num}_candidate/summaries"
echo x > "$WORKDIR/specs/${ns_candidate_num}_candidate/summaries/01_x-summary.md"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${ns_candidate_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #${ns_candidate_num} -- skeleton follow-up contrast (non-skeleton)", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/${ns_candidate_num}_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/${ns_candidate_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${ns_candidate_num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"completion_data":{"completion_summary":"Completed the ordinary (non-skeleton) plan."}}
EOF
cat > "$WORKDIR/specs/${ns_candidate_num}_candidate/.orchestrator-handoff.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"phases_completed":1,"phases_total":1}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut "specs/${ns_candidate_num}_candidate" --session "sess_${ns_candidate_num}" --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file "specs/${ns_candidate_num}_candidate/.orchestrator-loop-guard" \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" "$ns_candidate_num"

if echo "$LAST_STDERR" | grep -q "SKELETON FOLLOW-UP"; then
  common_test_fail "skeleton follow-up (2) (contrast): unexpected SKELETON FOLLOW-UP line for a non-skeleton handoff, got: $LAST_STDERR"
else
  common_test_pass "skeleton follow-up (2) (contrast): no SKELETON FOLLOW-UP line for a non-skeleton handoff"
fi
ns_state_entry=$(jq -c --argjson n "$ns_candidate_num" '.active_projects[] | select(.project_number == $n)' "$STATE_FILE" 2>/dev/null)
if echo "$ns_state_entry" | jq -e 'has("skeleton_follow_ups")' >/dev/null 2>&1; then
  common_test_fail "skeleton follow-up (2) (contrast): unexpected skeleton_follow_ups field on a non-skeleton task entry, got: $ns_state_entry"
else
  common_test_pass "skeleton follow-up (2) (contrast): no skeleton_follow_ups field written for a non-skeleton handoff"
fi
if [ "$(jqf '.verdict')" = "ok" ] && [ "$(echo "$ns_state_entry" | jq -r '.status' 2>/dev/null)" = "completed" ]; then
  common_test_pass "skeleton follow-up (2) (contrast): the ordinary completion outcome is unchanged -- verdict=ok and task status=completed"
else
  common_test_fail "skeleton follow-up (2) (contrast): expected verdict=ok and status=completed, got verdict=$(jqf '.verdict') status=$(echo "$ns_state_entry" | jq -r '.status' 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Post-task observer invocation (WORK (n)): a test extension declaring an observer on topic
# "X" fires for a candidate whose topic is "X" and for one whose topic is "X:sub" (prefix-aware),
# does not fire for topic "Y", sees the per-dispatch issue-log/metrics records already present
# in its task directory, and -- for a crashing observer -- leaves the SUT's own verdict and the
# task's persisted status completely unaffected.
# ═══════════════════════════════════════════════════════════════════════════════════════════════

# declare_observer_fixture <ext_name> <observer_key> <script_basename> <topic> <script_body>:
# writes $WORKDIR/.claude/extensions/<ext_name>/manifest.json declaring one observer, and the
# observer script itself at $WORKDIR/.claude/scripts/<script_basename> (executable).
declare_observer_fixture() {
  local ext="$1" key="$2" script="$3" topic="$4" body="$5"
  mkdir -p "$WORKDIR/.claude/extensions/$ext"
  cat > "$WORKDIR/.claude/extensions/$ext/manifest.json" <<EOF
{"name": "$ext", "observers": {"$key": {"script": "$script", "topic": "$topic"}}}
EOF
  printf '#!/usr/bin/env bash\n%s\n' "$body" > "$WORKDIR/.claude/scripts/$script"
  chmod +x "$WORKDIR/.claude/scripts/$script"
}

# make_observer_candidate <num> <topic>: writes a minimal implementing-status candidate with
# summaries/, a pre-written metrics.jsonl and issues.jsonl (simulating WORK (m)/WORK (f) having
# already run earlier in this same postflight cycle), a loop guard, a fresh-mtime return-meta,
# and a matching handoff. Returns nothing; caller runs run_sut next.
make_observer_candidate() {
  local num="$1" topic="$2"
  mkdir -p "$WORKDIR/specs/${num}_candidate/summaries"
  echo x > "$WORKDIR/specs/${num}_candidate/summaries/01_x-summary.md"
  echo '{"probe": "pre-existing-issue-line"}' > "$WORKDIR/specs/${num}_candidate/issues.jsonl"
  echo '{"probe": "pre-existing-metrics-line"}' > "$WORKDIR/specs/${num}_candidate/metrics.jsonl"
  write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${num}, "project_name": "candidate", "task_type": "general", "topic": "${topic}", "status": "implementing", "description": "candidate #${num} -- observer fixture", "dependencies": [], "file_scope": []}]}
EOF
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  commit_fixture
  cat > "$WORKDIR/specs/${num}_candidate/.orchestrator-loop-guard" <<'INNEREOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
INNEREOF
  cat > "$WORKDIR/specs/${num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1}}
EOF
  cat > "$WORKDIR/specs/${num}_candidate/.orchestrator-handoff.json" <<'INNEREOF'
{"status":"implemented","dispatch_seq":1,"phases_completed":1,"phases_total":1}
INNEREOF
}

common_test_info "Observer acceptance (A): topic X fires, sees pre-existing metrics/issues records"
setup_sandbox
declare_observer_fixture testobs probe-observer probe-observer.sh X \
  'probe="$4/obs_probe.txt"; { [ -f "$4/metrics.jsonl" ] && echo metrics_present || echo metrics_absent; [ -f "$4/issues.jsonl" ] && echo issues_present || echo issues_absent; } > "$probe"; exit 0'
make_observer_candidate 981 X
window_start=$(( $(now_ts) - 5 ))
run_sut "specs/981_candidate" --session sess_981 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/981_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 981
if [ -f "$WORKDIR/specs/981_candidate/obs_probe.txt" ] \
  && grep -q "metrics_present" "$WORKDIR/specs/981_candidate/obs_probe.txt" \
  && grep -q "issues_present" "$WORKDIR/specs/981_candidate/obs_probe.txt"; then
  common_test_pass "observer acceptance (A): topic X observer fired and saw metrics.jsonl/issues.jsonl already present"
else
  common_test_fail "observer acceptance (A): probe file missing or did not report both records present"
fi
if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "observer acceptance (A): SUT verdict unaffected by a successful observer (verdict=ok)"
else
  common_test_fail "observer acceptance (A): expected verdict=ok, got $(jqf '.verdict')"
fi

common_test_info "Observer acceptance (B): topic X:sub (prefix match) fires"
setup_sandbox
declare_observer_fixture testobs probe-observer probe-observer.sh X \
  'probe="$4/obs_probe.txt"; echo fired > "$probe"; exit 0'
make_observer_candidate 982 "X:sub"
window_start=$(( $(now_ts) - 5 ))
run_sut "specs/982_candidate" --session sess_982 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/982_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 982
if [ -f "$WORKDIR/specs/982_candidate/obs_probe.txt" ]; then
  common_test_pass "observer acceptance (B): topic X:sub prefix-matches declared topic X and fires"
else
  common_test_fail "observer acceptance (B): observer did not fire for topic X:sub"
fi

common_test_info "Observer acceptance (C): non-matching topic Y does not fire"
setup_sandbox
declare_observer_fixture testobs probe-observer probe-observer.sh X \
  'probe="$4/obs_probe.txt"; echo fired > "$probe"; exit 0'
make_observer_candidate 983 Y
window_start=$(( $(now_ts) - 5 ))
run_sut "specs/983_candidate" --session sess_983 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/983_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 983
if [ ! -f "$WORKDIR/specs/983_candidate/obs_probe.txt" ]; then
  common_test_pass "observer acceptance (C): non-matching topic Y does not fire the topic-X observer"
else
  common_test_fail "observer acceptance (C): observer unexpectedly fired for non-matching topic Y"
fi

common_test_info "Observer acceptance (D): a crashing observer leaves the SUT verdict and persisted status unaffected"
setup_sandbox
declare_observer_fixture testobs crash-observer crash-observer.sh Z \
  'echo "deliberate crash noise" >&2; exit 1'
make_observer_candidate 984 Z
window_start=$(( $(now_ts) - 5 ))
run_sut "specs/984_candidate" --session sess_984 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/984_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 984
obs_state_entry=$(jq -c --argjson n 984 '.active_projects[] | select(.project_number == $n)' "$STATE_FILE" 2>/dev/null)
if [ "$(jqf '.verdict')" = "ok" ] && [ "$(echo "$obs_state_entry" | jq -r '.status' 2>/dev/null)" = "completed" ]; then
  common_test_pass "observer acceptance (D): a crashing observer leaves verdict=ok and status=completed unaffected"
else
  common_test_fail "observer acceptance (D): expected verdict=ok and status=completed, got verdict=$(jqf '.verdict') status=$(echo "$obs_state_entry" | jq -r '.status' 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# stall_suspected: the abandoned-wrap-up signal
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Regression for a live failure mode: two implement dispatches in one batch each detached a
# verification sweep, ended the turn waiting for a harness notification, and returned with their
# committed phase work on disk but no summary / .return-meta.json / .orchestrator-handoff.json.
# "No outcome" alone cannot tell that apart from a dispatch that never did anything, so the loop
# had no mechanical way to know the correct response was a single foreground re-prompt rather than
# charging a failure. stall_suspected supplies exactly that discrimination, advisorily.

setup_sandbox
mkdir -p "$WORKDIR/specs/700_stall_probe/plans"
write_state <<'EOF'
{"active_projects":[{"project_number":700,"title":"stall probe","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_0000000000_stall.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"700": 1}, "dispatch_start_ts": {}}
EOF

# Case S1 (positive): no outcome artifacts at all, but one commit touching the task directory
# lands inside the dispatch window -> stall_suspected must be true.
stall_ts="$(now_ts)"
sleep 1
echo "phase 1 work" > "$WORKDIR/specs/700_stall_probe/plans/01_p.md"
# task-ref-ok:begin category 6-adjacent: the commit subject below is synthetic fixture data
# asserting commit-attribution-lib.sh's own message-key convention match on a real-shaped
# subject -- never a citation of this repo's own ephemeral task tracker. 700 is the fixture's
# arbitrary candidate number and carries no relationship to any real specs/{NNN}_{SLUG}/ task.
( cd "$WORKDIR" && git add specs/700_stall_probe >/dev/null 2>&1 \
    && git commit -q -m "task 700 phase 1: work landed, wrap-up abandoned" >/dev/null 2>&1 )
# task-ref-ok:end
run_sut "specs/700_stall_probe" 700 --session sess_0000000000_stall --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --transport-error false --force-invoked false --dispatch-start-ts "$stall_ts" --dry-run
s1="$(jqf '.stall_suspected')"
if [ "$s1" = "true" ]; then
  common_test_pass "stall_suspected (S1): no outcome + a commit inside the dispatch window flags the abandoned wrap-up"
else
  common_test_fail "stall_suspected (S1): expected true, got '$s1' (verdict=$(jqf '.verdict'))"
fi

# Case S1b: the emitted notice must tell the re-prompted dispatch that an inherited error count
# is unverified and non-exhaustive, not merely that a notice was emitted at all. This is the
# content assertion -- a check that the notice is merely non-empty would not exercise this.
if echo "$LAST_STDERR" | grep -q "unverified and non-exhaustive"; then
  common_test_pass "stall_suspected (S1b): the re-prompt notice distrusts an inherited error count"
else
  common_test_fail "stall_suspected (S1b): expected the inherited-count-distrust clause on stderr, got: $LAST_STDERR"
fi

# Case S2 (advisory only): the flag must not change verdict/status bookkeeping. Whatever verdict
# the no-outcome path already produced, stall_suspected must not have rewritten it into something
# else -- it is a parallel signal, exactly like report_missing.
if [ -n "$(jqf '.verdict')" ] && [ "$(jqf '.verdict')" != "null" ]; then
  common_test_pass "stall_suspected (S2): the no-outcome verdict is still emitted alongside the flag (verdict=$(jqf '.verdict'))"
else
  common_test_fail "stall_suspected (S2): verdict missing or null when stall_suspected fired"
fi

# Case S3 (negative, the discriminating half): same no-outcome dispatch, but NO commit inside the
# window -> a genuinely dead dispatch, which must NOT be flagged as re-promptable.
setup_sandbox
mkdir -p "$WORKDIR/specs/701_stall_probe/plans"
write_state <<'EOF'
{"active_projects":[{"project_number":701,"title":"dead dispatch probe","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_0000000000_dead.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"701": 1}, "dispatch_start_ts": {}}
EOF
sleep 1
dead_ts="$(now_ts)"
run_sut "specs/701_stall_probe" 701 --session sess_0000000000_dead --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --transport-error false --force-invoked false --dispatch-start-ts "$dead_ts" --dry-run
s3="$(jqf '.stall_suspected')"
if [ "$s3" = "false" ]; then
  common_test_pass "stall_suspected (S3): no outcome and no commit in the window is NOT flagged (genuine failure, not a stall)"
else
  common_test_fail "stall_suspected (S3): expected false, got '$s3'"
fi

# Case S4 (research is out of scope): the research phase has its own report_missing/D4 recovery
# channel, so it must never set this flag even with a commit in the window.
setup_sandbox
mkdir -p "$WORKDIR/specs/702_stall_probe/reports"
write_state <<'EOF'
{"active_projects":[{"project_number":702,"title":"research scope probe","status":"researching","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_0000000000_res.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"702": 1}, "dispatch_start_ts": {}}
EOF
r_ts="$(now_ts)"
sleep 1
echo "x" > "$WORKDIR/specs/702_stall_probe/reports/scratch.md"
# task-ref-ok:begin category 6-adjacent: the commit subject below is synthetic fixture data
# using the real commit-message convention commit-attribution-lib.sh keys on -- never a
# citation of this repo's own ephemeral task tracker. 702 is the fixture's arbitrary candidate
# number and carries no relationship to any real specs/{NNN}_{SLUG}/ task.
( cd "$WORKDIR" && git add specs/702_stall_probe >/dev/null 2>&1 \
    && git commit -q -m "task 702 phase 1: partial research output" >/dev/null 2>&1 )
# task-ref-ok:end
run_sut "specs/702_stall_probe" 702 --session sess_0000000000_res --phase research \
  --task-type meta --agent general-research-agent --cycle-count 1 \
  --transport-error false --force-invoked false --dispatch-start-ts "$r_ts" --dry-run
s4="$(jqf '.stall_suspected')"
if [ "$s4" = "false" ]; then
  common_test_pass "stall_suspected (S4): the research phase never sets the flag (report_missing owns that path)"
else
  common_test_fail "stall_suspected (S4): expected false for research phase, got '$s4'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture P1 (Provenance 1 regression pin): an earlier dispatch's own phase-closing commit landed
# inside THIS dispatch's window must not corroborate stall_suspected for THIS dispatch -- the
# measured incident (a plan dispatch died of an API transport error having authored nothing,
# while a prior phase's own closing commit happened to land inside the window).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture P1: an earlier phase's closing subject inside the window does not corroborate stall_suspected"
setup_sandbox
mkdir -p "$WORKDIR/specs/1001_stall_probe/plans"
write_state <<'EOF'
{"active_projects":[{"project_number":1001,"title":"provenance 1 probe","status":"planning","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_0000000000_p1.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"1001": 1}, "dispatch_start_ts": {}}
EOF
p1_ts="$(now_ts)"
sleep 1
# task-ref-ok:begin category 6-adjacent: the commit subject below is synthetic fixture data,
# the real "task {N}: complete {phase}" closing convention, modelling an EARLIER dispatch's own
# phase-closing commit landing inside THIS (plan-phase) dispatch's window -- never a citation of
# this repo's own ephemeral task tracker. 1001 is the fixture's arbitrary candidate number.
echo "x" > "$WORKDIR/specs/1001_stall_probe/plans/.marker"
( cd "$WORKDIR" && git add specs/1001_stall_probe >/dev/null 2>&1 \
    && git commit -q -m "task 1001: complete research" >/dev/null 2>&1 )
# task-ref-ok:end
run_sut "specs/1001_stall_probe" 1001 --session sess_0000000000_p1 --phase plan \
  --task-type meta --agent planner-agent --cycle-count 1 \
  --transport-error false --force-invoked false --dispatch-start-ts "$p1_ts" --dry-run
p1="$(jqf '.stall_suspected')"
if [ "$p1" = "false" ]; then
  common_test_pass "stall_suspected (P1): an earlier phase's closing subject inside the window is denied, not corroborated"
else
  common_test_fail "stall_suspected (P1): expected false (denied subject), got '$p1'"
fi

# Adjacent positive case, same shape, different candidate: a genuine agent sub-step subject in
# the window still fires -- the hard constraint that denying Provenance 1's shape must not widen
# into under-counting a real abandoned wrap-up.
setup_sandbox
mkdir -p "$WORKDIR/specs/1002_stall_probe/plans"
write_state <<'EOF'
{"active_projects":[{"project_number":1002,"title":"provenance 1 contrast probe","status":"planning","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_0000000000_p1b.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"1002": 1}, "dispatch_start_ts": {}}
EOF
p1b_ts="$(now_ts)"
sleep 1
# task-ref-ok:begin category 6-adjacent: synthetic fixture data, the real agent sub-step
# convention -- never a citation of this repo's own ephemeral task tracker. 1002 is arbitrary.
echo "x" > "$WORKDIR/specs/1002_stall_probe/plans/01_p.md"
( cd "$WORKDIR" && git add specs/1002_stall_probe >/dev/null 2>&1 \
    && git commit -q -m "task 1002 phase 1: plan draft landed, wrap-up abandoned" >/dev/null 2>&1 )
# task-ref-ok:end
run_sut "specs/1002_stall_probe" 1002 --session sess_0000000000_p1b --phase plan \
  --task-type meta --agent planner-agent --cycle-count 1 \
  --transport-error false --force-invoked false --dispatch-start-ts "$p1b_ts" --dry-run
p1b="$(jqf '.stall_suspected')"
if [ "$p1b" = "true" ]; then
  common_test_pass "stall_suspected (P1b, contrast): a genuine agent sub-step subject in the window still fires"
else
  common_test_fail "stall_suspected (P1b, contrast): expected true (genuine subject must still count), got '$p1b'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture P2 (Provenance 2 regression pin, the measured DOMINANT leak): a no-outcome LIVE
# (non-dry-run) dispatch whose only in-window commit is this script's OWN per-task scoped commit
# (WORK (i)) must not corroborate stall_suspected for that dispatch. Unlike every S/P1 fixture
# above (which all run --dry-run and so never reach WORK (i) at all), this fixture omits
# --dry-run specifically so WORK (i) actually executes, landing postflight's own
# "task {N}: orchestration dispatch failed" bookkeeping commit -- the direct regression pin for
# the leak this task's EARLY-capture ordering device exists to close.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture P2: a live dispatch with no outcome and no agent commit -- only postflight's own commit in-window -- does not corroborate stall_suspected"
setup_sandbox
mkdir -p "$WORKDIR/specs/1003_stall_probe"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1003, "project_name": "stall_probe", "task_type": "meta", "status": "implementing", "description": "candidate #1003 -- Provenance 2 (postflight-own-commit) regression pin", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/1003_stall_probe/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
p2_window_start=$(now_ts)
cat > "$WORKDIR/specs/1003_stall_probe/.return-meta.json" <<EOF
{"status": "in_progress", "dispatch_seq": 1}
EOF
# Deliberately NO commit under specs/1003_stall_probe by any agent -- the only commit that can
# land inside this window is WORK (i)'s own, below.
run_sut specs/1003_stall_probe --session sess_1003 --phase implement --task-type meta \
  --agent general-implementation-agent --loop-guard-file specs/1003_stall_probe/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$p2_window_start" 1003

p2="$(jqf '.stall_suspected')"
if [ "$p2" = "false" ]; then
  common_test_pass "stall_suspected (P2): a live dispatch with only postflight's own commit in-window does not corroborate (Provenance 2 closed)"
else
  common_test_fail "stall_suspected (P2): expected false (postflight's own commit must not self-corroborate), got '$p2'"
fi
# Direct check that WORK (i) actually ran and produced the bookkeeping commit this fixture
# depends on -- otherwise a false pass (the assertion above would also pass if WORK (i) silently
# did nothing, which would prove nothing about the EARLY-capture ordering device).
if ( cd "$WORKDIR" && git log --oneline --since="@${p2_window_start}" -- specs/1003_stall_probe 2>/dev/null | grep -q . ); then
  common_test_pass "stall_suspected (P2): WORK (i) did land a commit under the task directory in-window (the fixture's own precondition holds)"
else
  common_test_fail "stall_suspected (P2): expected WORK (i) to have committed something under the task directory in-window -- the fixture's precondition does not hold, so the P2 assertion above proves nothing"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# stranded_suspected: the heartbeat-based strand signal (distinct from stall_suspected)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# dispatch-strand-probe.sh's EARLY-captured verdict (before WORK (j) releases this task's lock)
# feeds this field. Four producer cases: present and false on an ordinary successful dispatch;
# true on a no-outcome dispatch whose fixture lock is stranded (live holder pid, stale heartbeat,
# quiescent task directory, no commit ever touching it); false on a no-outcome dispatch whose
# fixture lock is healthy-but-slow (identical stale-lock shape, but an artifact touched inside the
# window -- the measured false-positive regression); and present in both JSON emission arms
# (the user_decision-populated arm and the plain arm).

# Case T0 (field present, false, on an ordinary dispatch with no lock fixture at all): reuse
# S4's own $LAST_STDOUT -- its task directory carries no .lock/holder.json, so the probe's
# lock_state resolves `free` (heartbeat not stale), and stranded_suspected is false trivially.
if echo "$LAST_STDOUT" | jq -e 'has("stranded_suspected")' >/dev/null 2>&1 \
   && [ "$(jqf '.stranded_suspected')" = "false" ]; then
  common_test_pass "stranded_suspected (T0): field present and false on a dispatch with no lock fixture (free lock state)"
else
  common_test_fail "stranded_suspected (T0): expected field present and false, got: $LAST_STDOUT"
fi

# Case T1 (positive): a no-outcome dispatch whose fixture lock is stranded -- live holder pid
# (this test process's own $$), heartbeat well past TASK_LOCK_STALE_MIN's 30-minute default,
# session registry entry resolving pid-alive, and the task directory NEVER committed (so
# `git log --since=... -- <task_dir>` returns empty regardless of wall-clock commit timing in
# this very test run) -- must flag stranded_suspected=true.
common_test_info "=== stranded_suspected (T1): stranded lock fixture -> true ==="
setup_sandbox
write_state <<'EOF'
{"active_projects":[{"project_number":710,"title":"strand probe","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
# Deliberately AFTER commit_fixture: this task directory is never staged/committed, so it has
# no git history at all -- the commit-quiescence term is trivially satisfied regardless of when
# this test process itself runs.
mkdir -p "$WORKDIR/specs/710_strand_probe"
write_lock_fixture "$WORKDIR/specs/710_strand_probe" 710 "sess_strand_t1" 120
write_session_registry_fixture "sess_strand_t1" "$$" "[710]" 120
echo "old, never touched since" > "$WORKDIR/specs/710_strand_probe/old.md"
touch -d "$(minutes_ago_iso 120)" "$WORKDIR/specs/710_strand_probe/old.md"
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_0000000000_t1.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"710": 1}, "dispatch_start_ts": {}}
EOF
t1_ts="$(now_ts)"
run_sut "specs/710_strand_probe" 710 --session sess_0000000000_t1 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --transport-error false --force-invoked false --dispatch-start-ts "$t1_ts" --dry-run
t1="$(jqf '.stranded_suspected')"
if [ "$t1" = "true" ]; then
  common_test_pass "stranded_suspected (T1): a stranded lock fixture (live pid, stale heartbeat, quiescent dir) flags true"
else
  common_test_fail "stranded_suspected (T1): expected true, got '$t1' (stderr: $LAST_STDERR)"
fi
# stall_suspected must stay false here (no commit landed at all) -- proves the two fields are
# genuinely independent, not the same signal under two names.
if [ "$(jqf '.stall_suspected')" = "false" ]; then
  common_test_pass "stranded_suspected (T1b): stall_suspected stays false alongside stranded_suspected=true (independent fields)"
else
  common_test_fail "stranded_suspected (T1b): expected stall_suspected=false, got '$(jqf ".stall_suspected")'"
fi

# Case T1-research (phase-aware suppression, negative): the EXACT SAME stranded lock/session/
# quiescent-directory fixture shape as T1 above, but run with --phase research instead of
# --phase implement. dispatch-strand-probe.sh now declines the stranded conjunction for
# research/plan (both quiescence terms are structurally vacuous for those phases), so
# stranded_suspected must stay false here even though every signal T1 relies on is identical --
# proving the EARLY-capture probe call site threads --phase "$phase" through, not just the
# probe script itself.
common_test_info "=== stranded_suspected (T1-research): same stranded fixture, --phase research -> false ==="
setup_sandbox
write_state <<'EOF'
{"active_projects":[{"project_number":712,"title":"strand probe research","status":"researching","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
mkdir -p "$WORKDIR/specs/712_strand_probe_research"
write_lock_fixture "$WORKDIR/specs/712_strand_probe_research" 712 "sess_strand_t1r" 120
write_session_registry_fixture "sess_strand_t1r" "$$" "[712]" 120
echo "old, never touched since" > "$WORKDIR/specs/712_strand_probe_research/old.md"
touch -d "$(minutes_ago_iso 120)" "$WORKDIR/specs/712_strand_probe_research/old.md"
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_0000000000_t1r.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"712": 1}, "dispatch_start_ts": {}}
EOF
t1r_ts="$(now_ts)"
run_sut "specs/712_strand_probe_research" 712 --session sess_0000000000_t1r --phase research \
  --task-type meta --agent general-research-agent --cycle-count 1 \
  --transport-error false --force-invoked false --dispatch-start-ts "$t1r_ts" --dry-run
t1r="$(jqf '.stranded_suspected')"
if [ "$t1r" = "false" ]; then
  common_test_pass "stranded_suspected (T1-research): same fixture that flags true under --phase implement stays false under --phase research"
else
  common_test_fail "stranded_suspected (T1-research): expected false, got '$t1r' (stderr: $LAST_STDERR)"
fi

# Case T2 (the false-positive regression, negative): identical stale-lock/session fixture, but
# one artifact touched INSIDE the window -- must classify live, stranded_suspected=false. This
# is the measured shape (two healthy tasks held-live at 32/41 minutes past a 30-minute
# threshold, both completing normally minutes later).
common_test_info "=== stranded_suspected (T2): healthy-but-slow lock fixture -> false ==="
setup_sandbox
write_state <<'EOF'
{"active_projects":[{"project_number":711,"title":"healthy slow probe","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
mkdir -p "$WORKDIR/specs/711_strand_probe"
write_lock_fixture "$WORKDIR/specs/711_strand_probe" 711 "sess_strand_t2" 41
write_session_registry_fixture "sess_strand_t2" "$$" "[711]" 41
echo "actively being rewritten" > "$WORKDIR/specs/711_strand_probe/report.md"
# Deliberately NOT backdated: this file's mtime is "now", inside the stale window.
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_0000000000_t2.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"711": 1}, "dispatch_start_ts": {}}
EOF
t2_ts="$(now_ts)"
run_sut "specs/711_strand_probe" 711 --session sess_0000000000_t2 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --transport-error false --force-invoked false --dispatch-start-ts "$t2_ts" --dry-run
t2="$(jqf '.stranded_suspected')"
if [ "$t2" = "false" ]; then
  common_test_pass "stranded_suspected (T2): healthy-but-slow (heartbeat 41 min past threshold, artifact moved) does NOT flag -- the false-positive regression stays closed"
else
  common_test_fail "stranded_suspected (T2): expected false, got '$t2' (stderr: $LAST_STDERR)"
fi

# Case T3 (both emission arms carry the field): Acceptance (5)'s run (user_decision-populated
# arm) and T1's run (plain arm) both already asserted `has("stranded_suspected")`-equivalent
# truth above via explicit value checks; this case re-confirms presence explicitly on a fresh
# ask_user run so neither arm can silently omit the key.
common_test_info "=== stranded_suspected (T3): present in both JSON emission arms ==="
setup_sandbox
mkdir -p "$WORKDIR/specs/712_ask_probe"
write_state <<'EOF'
{"active_projects":[{"project_number":712,"title":"ask user probe","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
mkdir -p "$WORKDIR/agent-system/extensions/core/agents"
cat > "$WORKDIR/specs/712_ask_probe/.return-meta.json" <<'EOF'
{"status":"partial","dispatch_seq":1,"partial_progress":{"stage":"needs_input","details":"blocked on a choice"},"user_decision":{"question":"A or B?","options":["A","B"]}}
EOF
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_0000000000_t3.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"712": 1}, "dispatch_start_ts": {}}
EOF
run_sut "specs/712_ask_probe" 712 --session sess_0000000000_t3 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --transport-error false --force-invoked false --dispatch-seq 1 --dry-run
if [ "$(jqf '.verdict')" = "ask_user" ] && echo "$LAST_STDOUT" | jq -e 'has("stranded_suspected")' >/dev/null 2>&1; then
  common_test_pass "stranded_suspected (T3): present alongside an ask_user verdict (the user_decision-populated emission arm)"
else
  common_test_fail "stranded_suspected (T3): expected verdict=ask_user with stranded_suspected present, got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 970: an implemented handoff missing `blockers` records exactly one HANDOFF_VALIDATION_FAILED
# defect, attributed to the dispatched agent's own source-store file -- the exact shape measured
# live in the production incidents that motivated this check.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 970: implemented handoff missing blockers records one HANDOFF_VALIDATION_FAILED defect"
setup_sandbox
stub_agent_file general-implementation-agent
mkdir -p "$WORKDIR/specs/970_candidate/summaries"
echo x > "$WORKDIR/specs/970_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 970, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #970 -- handoff validation probe, missing blockers", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/970_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/970_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "implemented", "dispatch_seq": 1, "summary": "Implemented everything.", "artifacts": [{"type": "summary", "path": "specs/970_candidate/summaries/01_x-summary.md"}], "phases_completed": 2, "phases_total": 2}
EOF
run_sut specs/970_candidate --session sess_970 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/970_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 970

if echo "$LAST_STDERR" | grep -q "ERROR: HANDOFF VALIDATION FAILED"; then
  common_test_pass "case 970: ERROR: HANDOFF VALIDATION FAILED notice appears on stderr"
else
  common_test_fail "case 970: expected an ERROR: HANDOFF VALIDATION FAILED notice, got: $LAST_STDERR"
fi
case_970_defect_count=$(jq '.detected_defects | map(select(.defect_class == "HANDOFF_VALIDATION_FAILED")) | length' \
  "$WORKDIR/specs/970_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_970_defect_count" = "1" ]; then
  common_test_pass "case 970: exactly one HANDOFF_VALIDATION_FAILED defect row recorded"
else
  common_test_fail "case 970: expected exactly 1 HANDOFF_VALIDATION_FAILED defect, got $case_970_defect_count"
fi
if jq -e '.detected_defects[] | select(.defect_class == "HANDOFF_VALIDATION_FAILED") | .attributed_source_path == "agent-system/extensions/core/agents/general-implementation-agent.md"' \
     "$WORKDIR/specs/970_candidate/.orchestrator-loop-guard" >/dev/null 2>&1; then
  common_test_pass "case 970: HANDOFF_VALIDATION_FAILED attributed to the dispatched agent's own file"
else
  common_test_fail "case 970: HANDOFF_VALIDATION_FAILED attribution did not resolve to the dispatched agent's file"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 971: the --dry-run variant of Case 970 -- asserts the [dry-run] would record line and
# performs no recorder call / no detected_defects write.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 971: --dry-run variant asserts the [dry-run] would record line, no recorder call"
setup_sandbox
stub_agent_file general-implementation-agent
mkdir -p "$WORKDIR/specs/971_candidate/summaries"
echo x > "$WORKDIR/specs/971_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 971, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #971 -- handoff validation probe, dry-run variant", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/971_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/971_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "implemented", "dispatch_seq": 1, "summary": "Implemented everything.", "artifacts": [{"type": "summary", "path": "specs/971_candidate/summaries/01_x-summary.md"}], "phases_completed": 2, "phases_total": 2}
EOF
run_sut specs/971_candidate --session sess_971 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/971_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" --dry-run 971

if echo "$LAST_STDERR" | grep -q '\[dry-run\] would record HANDOFF_VALIDATION_FAILED'; then
  common_test_pass "case 971: --dry-run prints the would-record line for HANDOFF_VALIDATION_FAILED"
else
  common_test_fail "case 971: expected the [dry-run] would record HANDOFF_VALIDATION_FAILED line, got: $LAST_STDERR"
fi
case_971_defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/971_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_971_defect_count" = "0" ]; then
  common_test_pass "case 971: --dry-run performs no detected_defects write"
else
  common_test_fail "case 971: expected 0 detected_defects under --dry-run, got $case_971_defect_count"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 972: a clean, fully-conforming handoff produces no HANDOFF_VALIDATION_FAILED mention on
# stderr at all -- the regression guard proving this check does not fire on an ordinary dispatch.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 972: a clean handoff produces no HANDOFF_VALIDATION_FAILED mention on stderr"
setup_sandbox
stub_agent_file general-implementation-agent
mkdir -p "$WORKDIR/specs/972_candidate/summaries"
echo x > "$WORKDIR/specs/972_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 972, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #972 -- handoff validation probe, clean handoff", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/972_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/972_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "implemented", "dispatch_seq": 1, "summary": "Implemented everything.", "artifacts": [{"type": "summary", "path": "specs/972_candidate/summaries/01_x-summary.md"}], "phases_completed": 2, "phases_total": 2, "blockers": []}
EOF
run_sut specs/972_candidate --session sess_972 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/972_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 972

if echo "$LAST_STDERR" | grep -q "HANDOFF_VALIDATION_FAILED"; then
  common_test_fail "case 972: unexpected HANDOFF_VALIDATION_FAILED mention on stderr for a clean handoff, got: $LAST_STDERR"
else
  common_test_pass "case 972: no HANDOFF_VALIDATION_FAILED mention on stderr for a clean handoff"
fi
case_972_defect_count=$(jq '.detected_defects | map(select(.defect_class == "HANDOFF_VALIDATION_FAILED")) | length' \
  "$WORKDIR/specs/972_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_972_defect_count" = "0" ]; then
  common_test_pass "case 972: zero HANDOFF_VALIDATION_FAILED defects recorded for a clean handoff"
else
  common_test_fail "case 972: expected 0 HANDOFF_VALIDATION_FAILED defects, got $case_972_defect_count"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 973: a planned-status handoff missing `summary` also records -- the coverage this phase's
# refinement exists to add (validation is no longer gated on dispatch_status == "implemented").
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 973: a planned-status handoff missing summary also records HANDOFF_VALIDATION_FAILED"
setup_sandbox
stub_agent_file planner-agent
mkdir -p "$WORKDIR/specs/973_candidate/plans"
echo x > "$WORKDIR/specs/973_candidate/plans/01_x-plan.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 973, "project_name": "candidate", "task_type": "general", "status": "planning", "description": "candidate #973 -- handoff validation probe, planned status missing summary", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/973_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/973_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "planned", "dispatch_seq": 1, "artifacts": [{"type": "plan", "path": "specs/973_candidate/plans/01_x-plan.md"}], "phases_completed": 0, "phases_total": 0, "blockers": []}
EOF
run_sut specs/973_candidate --session sess_973 --phase plan --task-type general \
  --agent planner-agent --loop-guard-file specs/973_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 973

if echo "$LAST_STDERR" | grep -q "ERROR: HANDOFF VALIDATION FAILED"; then
  common_test_pass "case 973: ERROR: HANDOFF VALIDATION FAILED notice appears on stderr for a planned-status handoff"
else
  common_test_fail "case 973: expected an ERROR: HANDOFF VALIDATION FAILED notice, got: $LAST_STDERR"
fi
case_973_defect_count=$(jq '.detected_defects | map(select(.defect_class == "HANDOFF_VALIDATION_FAILED")) | length' \
  "$WORKDIR/specs/973_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_973_defect_count" = "1" ]; then
  common_test_pass "case 973: exactly one HANDOFF_VALIDATION_FAILED defect row recorded for a planned-status handoff"
else
  common_test_fail "case 973: expected exactly 1 HANDOFF_VALIDATION_FAILED defect, got $case_973_defect_count"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 974: Case 970's own trigger (an implemented handoff missing `blockers`) composed with
# Case 850's setup (deliberately NO stub_agent_file call and NO .claude-extensions.json) --
# proving the consumer-repo durable-recording path for HANDOFF_VALIDATION_FAILED specifically, on
# its own defect class, rather than inferring it from Case 850's RETURN_META_SCHEMA_VIOLATION
# proof. Inside this sandbox neither of system-defect-record.sh's agent-resolution routes (the
# recorder's own --dispatched-agent glob, nor the SUT's local agent-path glob) can resolve, so
# this exercises exactly the structural gap a consumer repository hits on every firing.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 974: HANDOFF_VALIDATION_FAILED lands a durable row even when --dispatched-agent cannot resolve by either route"
setup_sandbox
mkdir -p "$WORKDIR/specs/974_candidate/summaries"
echo x > "$WORKDIR/specs/974_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 974, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #974 -- HANDOFF_VALIDATION_FAILED consumer-repo durable-recording proof, unresolvable agent", "dependencies": [], "file_scope": [], "next_artifact_number": 1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/974_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
# Deliberately NO stub_agent_file call and NO .claude-extensions.json -- --dispatched-agent
# "general-implementation-agent" cannot resolve by either of system-defect-record.sh's routes.
cat > "$WORKDIR/specs/974_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "implemented", "dispatch_seq": 1, "summary": "Implemented everything.", "artifacts": [{"type": "summary", "path": "specs/974_candidate/summaries/01_x-summary.md"}], "phases_completed": 2, "phases_total": 2}
EOF
run_sut specs/974_candidate --session sess_974 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/974_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 974

if echo "$LAST_STDERR" | grep -q "system-defect recording failed"; then
  common_test_fail "case 974: recorder still refuses (non-fatal note present) -- the fallback did not rescue this call, got: $LAST_STDERR"
else
  common_test_pass "case 974: no 'system-defect recording failed' note -- the recorder resolves attribution via the fallback path and records the defect"
fi
case_974_defect_count=$(jq '.detected_defects | map(select(.defect_class == "HANDOFF_VALIDATION_FAILED")) | length' \
  "$WORKDIR/specs/974_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_974_defect_count" = "1" ]; then
  common_test_pass "case 974: exactly one HANDOFF_VALIDATION_FAILED defect row recorded in the loop guard"
else
  common_test_fail "case 974: expected exactly 1 HANDOFF_VALIDATION_FAILED defect, got $case_974_defect_count"
fi
# The direct proof at the durable-ledger level, not just the loop-guard mirror: a system_defect
# row with defect_class=HANDOFF_VALIDATION_FAILED must land in the sandbox's specs/events.jsonl.
if [ -f "$WORKDIR/specs/events.jsonl" ] && \
   jq -e 'select(.event_type == "system_defect" and (.detail.defect_class // "") == "HANDOFF_VALIDATION_FAILED")' \
     "$WORKDIR/specs/events.jsonl" >/dev/null 2>&1; then
  common_test_pass "case 974: a durable system_defect row for HANDOFF_VALIDATION_FAILED landed in specs/events.jsonl"
else
  common_test_fail "case 974: expected a durable system_defect/HANDOFF_VALIDATION_FAILED row in specs/events.jsonl, found none"
fi
case_974_attributed_path=$(jq -r '.detected_defects[] | select(.defect_class == "HANDOFF_VALIDATION_FAILED") | .attributed_source_path' \
  "$WORKDIR/specs/974_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$case_974_attributed_path" = "agent-system/extensions/core/skills/skill-orchestrate/SKILL.md" ]; then
  common_test_pass "case 974: attributed to the fallback path (skill-orchestrate/SKILL.md), since neither agent-resolution route could resolve -- distinguishes this case from Case 970, which stubs the agent file and attributes to it directly"
else
  common_test_fail "case 974: expected fallback attribution to skill-orchestrate/SKILL.md, got $case_974_attributed_path"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Own-task-directory excursion exemption: regression for the own-directory false positive, plus
# the surviving aggregator signal and the archived-task-directory resolution path. The pre-
# existing invariant above (candidate #707, whose declared file_scope ALREADY includes its own
# directory) is left untouched -- these three cases instead exercise the implicit member for a
# task that does NOT declare its own directory in file_scope, which is the shape the defect
# actually fired on.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case (a): writing only inside the task's own (undeclared) directory produces ZERO excursion advisories"
setup_sandbox
mkdir -p "$WORKDIR/specs/715_candidate/summaries"
echo x > "$WORKDIR/specs/715_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 715, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #715", "dependencies": [], "file_scope": ["some/unrelated/path.sh"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/715_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/715_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/715_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/715_candidate/summaries/01_x-summary.md"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/715_candidate --session sess_715 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/715_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 715

if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "case (a): exit 0 and verdict=ok for an own-directory-only write (file_scope does not declare the task's own directory)"
else
  common_test_fail "case (a): expected exit 0 / verdict=ok, got exit=$LAST_EXIT verdict=$(jqf '.verdict')"
fi
if echo "$LAST_STDERR" | grep -q "ADVISORY"; then
  common_test_fail "case (a): unexpected ADVISORY line for a write confined to the task's own directory: $LAST_STDERR"
else
  common_test_pass "case (a): zero ADVISORY lines for a write confined to the task's own directory"
fi

common_test_info "Case (b): a genuinely undeclared file outside both scope and own directory still produces exactly one advisory"
setup_sandbox
mkdir -p "$WORKDIR/specs/716_candidate/summaries"
echo x > "$WORKDIR/specs/716_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 716, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #716", "dependencies": [], "file_scope": ["some/unrelated/path.sh"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/716_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/716_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/716_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/716_candidate/summaries/01_x-summary.md","completely/unrelated/excursion.sh"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/716_candidate --session sess_716 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/716_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 716

if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "case (b): exit 0 and verdict=ok unchanged despite a genuine excursion (detection only)"
else
  common_test_fail "case (b): expected exit 0 / verdict=ok, got exit=$LAST_EXIT verdict=$(jqf '.verdict')"
fi
advisory_lines=$(echo "$LAST_STDERR" | grep -c "ADVISORY")
if [ "$advisory_lines" -eq 1 ] 2>/dev/null; then
  common_test_pass "case (b): exactly one ADVISORY line emitted"
else
  common_test_fail "case (b): expected exactly one ADVISORY line, got $advisory_lines: $LAST_STDERR"
fi
if echo "$LAST_STDERR" | grep -q "ADVISORY.*excursion.sh"; then
  common_test_pass "case (b): the advisory names the genuinely undeclared path (completely/unrelated/excursion.sh)"
else
  common_test_fail "case (b): advisory did not name completely/unrelated/excursion.sh: $LAST_STDERR"
fi
if echo "$LAST_STDERR" | grep "ADVISORY" | grep -q "01_x-summary.md"; then
  common_test_fail "case (b): the own-directory summary file must not also be named in the advisory: $LAST_STDERR"
else
  common_test_pass "case (b): the own-directory summary file is not named in the advisory (the exemption still applies alongside the genuine excursion)"
fi

common_test_info "Case (c): an archived task directory (specs/archive/{N}_{name}/) is resolved and exempted the same way"
setup_sandbox
mkdir -p "$WORKDIR/specs/archive/717_candidate/summaries"
echo x > "$WORKDIR/specs/archive/717_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 717, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #717", "dependencies": [], "file_scope": ["some/unrelated/path.sh"]}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/archive/717_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/archive/717_candidate/.return-meta.json" <<'EOF'
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/archive/717_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/archive/717_candidate/summaries/01_x-summary.md"]}
EOF
window_start=$(( $(now_ts) - 5 ))
run_sut specs/archive/717_candidate --session sess_717 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/archive/717_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 717

if [ "$LAST_EXIT" -eq 0 ] && [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "case (c): exit 0 and verdict=ok for an archived task directory's own-directory write"
else
  common_test_fail "case (c): expected exit 0 / verdict=ok, got exit=$LAST_EXIT verdict=$(jqf '.verdict')"
fi
if echo "$LAST_STDERR" | grep -q "ADVISORY"; then
  common_test_fail "case (c): unexpected ADVISORY line for a write confined to the archived task's own directory: $LAST_STDERR"
else
  common_test_pass "case (c): zero ADVISORY lines -- the implicit member resolved from the ARCHIVED --task-dir actually used, not an assumed active path"
fi

# task-ref-ok:begin category 6-adjacent: the "980"/"981"/"982" fixture numbers below, and the
# literal "task 980"/"task 981"/"task 982" substrings asserted against stderr, are synthetic
# fixture data (candidate numbers) exercising orchestrate-cycle-postflight.sh's own ERROR message
# shape, which literally embeds "for task ${task_number}" -- never a citation of this repo's own
# ephemeral task tracker. 980, 981, and 982 are arbitrary and carry no relationship to any real
# specs/{NNN}_{SLUG}/ directory.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 980/981: WORK (i)'s new exit-code branch, verified with a STUBBED git-commit-scoped.sh so
# every exit code is reachable deterministically rather than depending on a real git-add failure.
# The SUT is run LIVE (not --dry-run): the commit branch is `is_live`-gated and never runs under
# --dry-run at all.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
write_case98x_fixture() {
  local num="$1"
  mkdir -p "$WORKDIR/specs/${num}_candidate/summaries"
  echo x > "$WORKDIR/specs/${num}_candidate/summaries/01_x-summary.md"
  write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate ${num} -- exit-code branch probe", "dependencies": [], "file_scope": []}]}
EOF
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  commit_fixture
  cat > "$WORKDIR/specs/${num}_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
  cat > "$WORKDIR/specs/${num}_candidate/.orchestrator-handoff.json" <<EOF
{"status": "implemented", "dispatch_seq": 1, "artifacts": [{"type": "summary", "path": "specs/${num}_candidate/summaries/01_x-summary.md", "summary": "y"}], "phases_completed": 1, "phases_total": 1, "blockers": []}
EOF
  cat > "$WORKDIR/specs/${num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":[]}
EOF
}

stub_git_commit_scoped() {
  local rc="$1"
  cat > "$WORKDIR/.claude/scripts/git-commit-scoped.sh" <<EOF
#!/usr/bin/env bash
exit ${rc}
EOF
  chmod +x "$WORKDIR/.claude/scripts/git-commit-scoped.sh"
}

common_test_info "Case 980: a stubbed exit 6 (V9 out-of-repository drop alongside a landed commit) takes the loud ERROR branch, with verdict unchanged from a clean exit 0"

# Baseline run: stub exits 0.
setup_sandbox
write_case98x_fixture 980
stub_git_commit_scoped 0
window_980=$(( $(now_ts) - 5 ))
run_sut specs/980_candidate --session sess_980 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/980_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_980" 980
verdict_980_baseline="$(jqf '.verdict')"
note_980_baseline="$(jqf '.note')"

# Probe run: identical fixture, stub exits 6.
setup_sandbox
write_case98x_fixture 980
stub_git_commit_scoped 6
run_sut specs/980_candidate --session sess_980 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/980_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_980" 980
verdict_980_probe="$(jqf '.verdict')"
note_980_probe="$(jqf '.note')"

if grep -q "ERROR: git-commit-scoped.sh exited 6 for task 980" <<< "$LAST_STDERR"; then
  common_test_pass "case 980: the named ERROR appears on stderr with the exit code in it"
else
  common_test_fail "case 980: expected a named ERROR naming exit 6 for task 980 on stderr; got: $LAST_STDERR"
fi
if [ -n "$note_980_probe" ] && [ "$note_980_probe" != "null" ]; then
  common_test_pass "case 980: the emitted verdict JSON's .note field is non-empty"
else
  common_test_fail "case 980: expected a non-empty .note field; got '$note_980_probe'"
fi
if [ -z "$note_980_baseline" ] || [ "$note_980_baseline" = "null" ]; then
  common_test_pass "case 980: the baseline (stub exit 0) run's .note field is empty, confirming the probe's non-empty .note is caused by the stubbed failure"
else
  common_test_fail "case 980: expected the baseline run's .note to be empty; got '$note_980_baseline'"
fi
if [ "$verdict_980_probe" = "$verdict_980_baseline" ]; then
  common_test_pass "case 980: .verdict is UNCHANGED between the exit-6 probe and the clean exit-0 baseline -- this branch is observability, not a control-flow change (discriminates: a verdict demotion would fail this)"
else
  common_test_fail "case 980: expected .verdict unchanged between probe and baseline; got probe='$verdict_980_probe' baseline='$verdict_980_baseline'"
fi
# The following three assertions COMPLEMENT, and must not replace, the .verdict-unchanged
# assertion immediately above: a landed-commit code (exit 6, V9) must not trigger the new
# commit-landing status-correction demotion added alongside this exit-code branch.
if [ "$(jqf '.persisted_status')" = "completed" ]; then
  common_test_pass "case 980: a landed-commit code (exit 6) does not demote -- persisted_status stays completed"
else
  common_test_fail "case 980: expected persisted_status=completed (no demotion) for exit 6, got: $(jqf '.persisted_status')"
fi
if jq -e '(.blockers // []) | length == 0' "$WORKDIR/specs/980_candidate/.orchestrator-handoff.json" >/dev/null 2>&1; then
  common_test_pass "case 980: exit 6 does not append a handoff blocker -- blockers[] stays empty"
else
  common_test_fail "case 980: expected handoff blockers[] to stay empty for exit 6; got: $(cat "$WORKDIR/specs/980_candidate/.orchestrator-handoff.json" 2>/dev/null)"
fi
if grep -q "STATUS DEMOTED" <<< "$LAST_STDERR"; then
  common_test_fail "case 980: unexpected STATUS DEMOTED line for a landed-commit exit code (6): $LAST_STDERR"
else
  common_test_pass "case 980: no STATUS DEMOTED line for exit 6"
fi

common_test_info "Case 981: a stubbed exit 1 (benign nothing-to-commit, git-commit-scoped.sh's exit 1 is reserved exclusively for this shape) is now fully silent -- no WARNING, no ERROR, empty .note"

setup_sandbox
write_case98x_fixture 981
stub_git_commit_scoped 1
run_sut specs/981_candidate --session sess_981 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/981_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 981
note_981="$(jqf '.note')"

if grep -q "WARNING: commit failed for task 981" <<< "$LAST_STDERR"; then
  common_test_fail "case 981: unexpected WARNING for the benign, silent exit-1 no-op: $LAST_STDERR"
else
  common_test_pass "case 981: no WARNING for the benign exit-1 no-op (exit 1 is now fully silent)"
fi
if grep -q "ERROR: git-commit-scoped.sh exited" <<< "$LAST_STDERR"; then
  common_test_fail "case 981: unexpected attribution ERROR for the benign exit-1 case: $LAST_STDERR"
else
  common_test_pass "case 981: no attribution ERROR for the benign exit-1 case"
fi
if [ -z "$note_981" ] || [ "$note_981" = "null" ]; then
  common_test_pass "case 981: .note is empty for the benign exit-1 case"
else
  common_test_fail "case 981: expected .note empty for exit 1; got '$note_981'"
fi
if [ "$(jqf '.persisted_status')" = "completed" ]; then
  common_test_pass "case 981: the benign exit-1 no-op does not demote -- persisted_status stays completed"
else
  common_test_fail "case 981: expected persisted_status=completed (no demotion) for exit 1, got: $(jqf '.persisted_status')"
fi
if grep -q "STATUS DEMOTED" <<< "$LAST_STDERR"; then
  common_test_fail "case 981: unexpected STATUS DEMOTED line for the benign exit-1 no-op: $LAST_STDERR"
else
  common_test_pass "case 981: no STATUS DEMOTED line for exit 1"
fi

common_test_info "Case 982: a stubbed exit 10 (genuine commit failure) takes the non-blocking WARNING path -- the shape exit 1 took before this task's fix, now exclusive to exit 10"

setup_sandbox
write_case98x_fixture 982
stub_git_commit_scoped 10
run_sut specs/982_candidate --session sess_982 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/982_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 982
note_982="$(jqf '.note')"

if grep -q "WARNING: commit failed for task 982 (non-blocking)" <<< "$LAST_STDERR"; then
  common_test_pass "case 982: the genuine exit-10 commit failure prints the non-blocking WARNING"
else
  common_test_fail "case 982: expected the non-blocking WARNING for exit 10; got: $LAST_STDERR"
fi
if grep -q "ERROR: git-commit-scoped.sh exited" <<< "$LAST_STDERR"; then
  common_test_fail "case 982: unexpected attribution ERROR for exit 10 (that arm is reserved for 2-6, never 10): $LAST_STDERR"
else
  common_test_pass "case 982: no attribution ERROR for exit 10 (it takes the WARNING arm, not the ERROR arm)"
fi
if [ -z "$note_982" ] || [ "$note_982" = "null" ]; then
  common_test_pass "case 982: .note is empty for exit 10 (the WARNING arm never populates commit_attribution_note)"
else
  common_test_fail "case 982: expected .note empty for exit 10; got '$note_982'"
fi
if [ "$(jqf '.persisted_status')" = "completed" ]; then
  common_test_pass "case 982: exit 10 does not demote -- persisted_status stays completed (exit 10 is a deliberate Reasoned Exclusion from the second case statement's 2|3|4|5 demotion arm)"
else
  common_test_fail "case 982: expected persisted_status=completed (no demotion) for exit 10, got: $(jqf '.persisted_status')"
fi
if grep -q "STATUS DEMOTED" <<< "$LAST_STDERR"; then
  common_test_fail "case 982: unexpected STATUS DEMOTED line for exit 10: $LAST_STDERR"
else
  common_test_pass "case 982: no STATUS DEMOTED line for exit 10"
fi
# task-ref-ok:end

# task-ref-ok:begin category 6-adjacent: the "985"/"986" fixture numbers below, and the literal
# "task 985"/"task 986" substrings asserted against stderr, are synthetic fixture data
# (candidate numbers) exercising orchestrate-cycle-postflight.sh's own STATUS DEMOTED message
# shape, which literally embeds "task ${task_number}" -- never a citation of this repo's own
# ephemeral task tracker. 985 and 986 are arbitrary and carry no relationship to any real
# specs/{NNN}_{SLUG}/ directory.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 985: a genuinely non-landing per-cycle commit (stub exit 3) for a just-completed implement
# dispatch demotes state.json from completed to partial, amends the handoff with a blocker and no
# continuation pointer, and flips verdict to defer -- the sanctioned terminal-state exception this
# gate implements. A clean exit-0 baseline on the identical fixture discriminates: it must stay
# at completed/ok, confirming the demotion is caused by the stubbed failure, not the fixture.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 985: a stubbed exit 3 (V5 contended-path refusal) for a just-completed implement dispatch demotes completed -> partial, amends the handoff, and flips verdict to defer"

# Baseline run: stub exits 0 -- stays at completed/ok.
setup_sandbox
write_case98x_fixture 985
stub_git_commit_scoped 0
window_985=$(( $(now_ts) - 5 ))
run_sut specs/985_candidate --session sess_985 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/985_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_985" 985
verdict_985_baseline="$(jqf '.verdict')"
status_985_baseline="$(jqf '.persisted_status')"

if [ "$status_985_baseline" = "completed" ] && [ "$verdict_985_baseline" = "ok" ]; then
  common_test_pass "case 985 (baseline): a clean commit (exit 0) leaves the task at completed/ok"
else
  common_test_fail "case 985 (baseline): expected persisted_status=completed and verdict=ok, got persisted_status='$status_985_baseline' verdict='$verdict_985_baseline'"
fi

# Probe run: identical fixture, stub exits 3.
setup_sandbox
write_case98x_fixture 985
stub_git_commit_scoped 3
run_sut specs/985_candidate --session sess_985 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/985_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_985" 985
verdict_985_probe="$(jqf '.verdict')"
status_985_probe="$(jqf '.persisted_status')"
halt_985_probe="$(jqf '.halt')"
infra_exempt_985_probe="$(jqf '.infra_exempt_cycle')"

if [ "$status_985_probe" = "partial" ]; then
  common_test_pass "case 985: a genuinely non-landing commit (exit 3) demotes persisted_status from completed to partial"
else
  common_test_fail "case 985: expected persisted_status=partial after the exit-3 demotion, got: '$status_985_probe'"
fi
if [ "$verdict_985_probe" = "defer" ]; then
  common_test_pass "case 985: verdict flips to defer (the established in-flight/retry-same-phase meaning)"
else
  common_test_fail "case 985: expected verdict=defer, got: '$verdict_985_probe'"
fi
if [ "$halt_985_probe" = "false" ]; then
  common_test_pass "case 985: halt stays false (HARD CONSTRAINT: never touched by the demotion)"
else
  common_test_fail "case 985: expected halt=false, got: '$halt_985_probe'"
fi
if [ "$infra_exempt_985_probe" = "false" ]; then
  common_test_pass "case 985: infra_exempt_cycle stays false (HARD CONSTRAINT: never touched by the demotion)"
else
  common_test_fail "case 985: expected infra_exempt_cycle=false, got: '$infra_exempt_985_probe'"
fi
if grep -q "STATUS DEMOTED: task 985 completed -> partial" <<< "$LAST_STDERR"; then
  common_test_pass "case 985: a named STATUS DEMOTED line appears on stderr naming the task and the completed -> partial transition"
else
  common_test_fail "case 985: expected a STATUS DEMOTED line naming task 985 on stderr; got: $LAST_STDERR"
fi

handoff_985="$WORKDIR/specs/985_candidate/.orchestrator-handoff.json"
if jq -e '(.blockers // []) | length > 0' "$handoff_985" >/dev/null 2>&1; then
  common_test_pass "case 985: the handoff's blockers[] gained at least one entry"
else
  common_test_fail "case 985: expected a non-empty handoff blockers[] after the demotion; got: $(cat "$handoff_985" 2>/dev/null)"
fi
if [ "$(jq -r '.blockers[-1].phase // ""' "$handoff_985" 2>/dev/null)" = "implement" ] \
   && [ -n "$(jq -r '.blockers[-1].target // ""' "$handoff_985" 2>/dev/null)" ]; then
  common_test_pass "case 985: the new blocker carries phase and target (the schema's required fields)"
else
  common_test_fail "case 985: expected the new blocker to carry phase=implement and a non-empty target; got: $(jq -c '.blockers[-1]' "$handoff_985" 2>/dev/null)"
fi
if [ "$(jq -r '.continuation_path // "null"' "$handoff_985" 2>/dev/null)" = "null" ]; then
  common_test_pass "case 985: continuation_path is null after the demotion -- the next cycle's triage routes to needs_human, not a redundant implement re-dispatch"
else
  common_test_fail "case 985: expected continuation_path=null after the demotion; got: $(jq -r '.continuation_path' "$handoff_985" 2>/dev/null)"
fi
if [ "$(jq -r '.continuation_context.handoff_path // "null"' "$handoff_985" 2>/dev/null)" = "null" ]; then
  common_test_pass "case 985: continuation_context.handoff_path is null (the deprecated nested form, also cleared)"
else
  common_test_fail "case 985: expected continuation_context.handoff_path=null; got: $(jq -r '.continuation_context.handoff_path' "$handoff_985" 2>/dev/null)"
fi
if [ "$(jq -r '.status' "$handoff_985" 2>/dev/null)" = "partial" ]; then
  common_test_pass "case 985: the handoff's own .status field is amended to partial"
else
  common_test_fail "case 985: expected handoff .status=partial, got: $(jq -r '.status' "$handoff_985" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 986: a stubbed exit 3 on a `planned` (not `implemented`) dispatch takes the existing loud
# ERROR branch, but the new demotion gate never fires -- implement-only, by construction.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 986: a stubbed exit 3 on a planned dispatch is NOT demoted -- the gate is implement-only"

setup_sandbox
mkdir -p "$WORKDIR/specs/986_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 986, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #986 -- commit-failure demotion gate is implement-only", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/986_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
cat > "$WORKDIR/specs/986_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "planned", "dispatch_seq": 1, "artifacts": [], "phases_completed": 0, "phases_total": 0, "blockers": []}
EOF
cat > "$WORKDIR/specs/986_candidate/.return-meta.json" <<'EOF'
{"status":"planned","dispatch_seq":1,"artifacts":[],"metadata":{"phase_count":0,"estimated_hours":1}}
EOF
stub_git_commit_scoped 3
run_sut specs/986_candidate --session sess_986 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/986_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 986

if grep -q "STATUS DEMOTED" <<< "$LAST_STDERR"; then
  common_test_fail "case 986: unexpected STATUS DEMOTED line for a non-implement (planned) dispatch: $LAST_STDERR"
else
  common_test_pass "case 986: no STATUS DEMOTED line for a planned dispatch -- the gate is implement-only"
fi
status_986="$(jq -r --argjson n 986 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")"
if [ "$status_986" = "planned" ]; then
  common_test_pass "case 986: state.json status still planned -- the ordinary planned transition is untouched"
else
  common_test_fail "case 986: expected state.json status=planned, got: $status_986"
fi
if jq -e '(.blockers // []) | length == 0' "$WORKDIR/specs/986_candidate/.orchestrator-handoff.json" >/dev/null 2>&1; then
  common_test_pass "case 986: handoff blockers[] stays empty for a non-implement dispatch"
else
  common_test_fail "case 986: expected handoff blockers[] to stay empty for a planned dispatch"
fi
# task-ref-ok:end

# task-ref-ok:begin category 6-adjacent: the "987"/"987b"/"988"/"989" fixture numbers below, and
# the literal "task 987"/"task 988"/"task 989" substrings asserted against stderr, are synthetic
# fixture data (candidate numbers) exercising the V13 non-demotion exception's required
# negative-control pair (an authentic ignored-specs skip never demotes; a genuinely failing
# commit still demotes even in an ignored-specs repository) and the new per-invocation-deduped
# issues.jsonl recording this task adds alongside it. Never a citation of this repo's own
# ephemeral task tracker.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# make_specs_ignored: writes $WORKDIR/.gitignore (specs/) and commits it ALONE. The existing
# commit_fixture helper (invoked internally by write_case98x_fixture) stages `specs/ .claude/`
# together via `&&`; once specs/ is ignored, that `git add` exits 1 on the ignored positive
# pathspec and the `&&` short-circuits the commit -- harmless here (the candidate's own specs/
# files are SUPPOSED to stay untracked+ignored, which is exactly the V13 shape under test), but
# .gitignore itself must be committed on its own, before any specs/ content exists, or git would
# refuse to track it for the same reason.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
make_specs_ignored() {
  echo "specs/" > "$WORKDIR/.gitignore"
  ( cd "$WORKDIR" && git add -- .gitignore >/dev/null 2>&1 && git commit -q -m "ignore specs" >/dev/null 2>&1 )
}

common_test_info "Case 987: an authentic all-ignored specs/ tree hits the REAL git-commit-scoped.sh (no stub), exits 8, stays completed, and records exactly one deduped issues.jsonl entry"

setup_sandbox
make_specs_ignored
write_case98x_fixture 987
window_987=$(( $(now_ts) - 5 ))
run_sut specs/987_candidate --session sess_987 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/987_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_987" 987
note_987="$(jqf '.note')"
issues_987="$WORKDIR/specs/987_candidate/issues.jsonl"

if [ "$(jqf '.persisted_status')" = "completed" ]; then
  common_test_pass "case 987: persisted_status stays completed for an authentic V13 all-ignored skip"
else
  common_test_fail "case 987: expected persisted_status=completed, got: $(jqf '.persisted_status')"
fi
if grep -q "STATUS DEMOTED" <<< "$LAST_STDERR"; then
  common_test_fail "case 987: unexpected STATUS DEMOTED line for an authentic V13 skip: $LAST_STDERR"
else
  common_test_pass "case 987: no STATUS DEMOTED line for an authentic V13 skip"
fi
if jq -e '(.blockers // []) | length == 0' "$WORKDIR/specs/987_candidate/.orchestrator-handoff.json" >/dev/null 2>&1; then
  common_test_pass "case 987: handoff blockers[] stays empty"
else
  common_test_fail "case 987: expected handoff blockers[] to stay empty; got: $(cat "$WORKDIR/specs/987_candidate/.orchestrator-handoff.json" 2>/dev/null)"
fi
if [ -z "$note_987" ] || [ "$note_987" = "null" ]; then
  common_test_pass "case 987: the emitted verdict JSON's .note field stays empty"
else
  common_test_fail "case 987: expected .note empty, got '$note_987'"
fi
if grep -q "NOTE: git-commit-scoped.sh exited 8 for task 987" <<< "$LAST_STDERR"; then
  common_test_pass "case 987: a NOTE line naming exit 8 for task 987 appears on stderr"
else
  common_test_fail "case 987: expected a NOTE line naming exit 8 for task 987 on stderr; got: $LAST_STDERR"
fi
if [ -f "$issues_987" ] && [ "$(jq -s 'map(select((.tags.v13_skip_identity // "") != "")) | length' "$issues_987" 2>/dev/null)" = "1" ]; then
  common_test_pass "case 987: issues.jsonl carries exactly one entry with tags.v13_skip_identity set"
else
  common_test_fail "case 987: expected exactly one issues.jsonl entry with tags.v13_skip_identity set; got: $(cat "$issues_987" 2>/dev/null)"
fi

common_test_info "Case 987b: re-running the SUT on the same fixture with the same session_id does not duplicate the issues.jsonl entry"

run_sut specs/987_candidate --session sess_987 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/987_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_987" 987

if [ "$(jq -s 'map(select((.tags.v13_skip_identity // "") != "")) | length' "$issues_987" 2>/dev/null)" = "1" ]; then
  common_test_pass "case 987b: issues.jsonl still carries exactly one v13_skip_identity entry after a second invocation with the same session_id"
else
  common_test_fail "case 987b: expected exactly one entry after dedup; got: $(cat "$issues_987" 2>/dev/null)"
fi
if grep -q "V13 skip: skipping a duplicate issues.jsonl write" <<< "$LAST_STDERR"; then
  common_test_pass "case 987b: the duplicate-skip diagnostic line appears on stderr"
else
  common_test_fail "case 987b: expected the duplicate-skip diagnostic line on stderr; got: $LAST_STDERR"
fi

common_test_info "Case 988: a stubbed exit 9 (V13 partial-ignore) stays non-demoting and records exactly one deduped issues.jsonl entry"

setup_sandbox
write_case98x_fixture 988
stub_git_commit_scoped 9
window_988=$(( $(now_ts) - 5 ))
run_sut specs/988_candidate --session sess_988 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/988_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_988" 988
note_988="$(jqf '.note')"
issues_988="$WORKDIR/specs/988_candidate/issues.jsonl"

if [ "$(jqf '.persisted_status')" = "completed" ]; then
  common_test_pass "case 988: persisted_status stays completed for a stubbed V13 partial-ignore skip"
else
  common_test_fail "case 988: expected persisted_status=completed, got: $(jqf '.persisted_status')"
fi
if grep -q "STATUS DEMOTED" <<< "$LAST_STDERR"; then
  common_test_fail "case 988: unexpected STATUS DEMOTED line for a V13 partial-ignore skip: $LAST_STDERR"
else
  common_test_pass "case 988: no STATUS DEMOTED line"
fi
if jq -e '(.blockers // []) | length == 0' "$WORKDIR/specs/988_candidate/.orchestrator-handoff.json" >/dev/null 2>&1; then
  common_test_pass "case 988: handoff blockers[] stays empty"
else
  common_test_fail "case 988: expected handoff blockers[] to stay empty"
fi
if [ -z "$note_988" ] || [ "$note_988" = "null" ]; then
  common_test_pass "case 988: .note stays empty"
else
  common_test_fail "case 988: expected .note empty, got '$note_988'"
fi
if grep -q "NOTE: git-commit-scoped.sh exited 9 for task 988" <<< "$LAST_STDERR"; then
  common_test_pass "case 988: a NOTE line naming exit 9 for task 988 appears on stderr"
else
  common_test_fail "case 988: expected a NOTE line naming exit 9 for task 988; got: $LAST_STDERR"
fi
if [ -f "$issues_988" ] && [ "$(jq -s 'map(select((.tags.v13_skip_identity // "") != "")) | length' "$issues_988" 2>/dev/null)" = "1" ]; then
  common_test_pass "case 988: issues.jsonl carries exactly one entry with tags.v13_skip_identity set"
else
  common_test_fail "case 988: expected exactly one tagged entry; got: $(cat "$issues_988" 2>/dev/null)"
fi

common_test_info "Case 989: the SAME authentic ignored-specs fixture, with a stubbed genuine commit failure (exit 3), still demotes -- the negative control's other half, proving the exception was narrowed and not removed"

setup_sandbox
make_specs_ignored
write_case98x_fixture 989
stub_git_commit_scoped 3
window_989=$(( $(now_ts) - 5 ))
run_sut specs/989_candidate --session sess_989 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/989_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_989" 989
handoff_989="$WORKDIR/specs/989_candidate/.orchestrator-handoff.json"

if [ "$(jqf '.persisted_status')" = "partial" ]; then
  common_test_pass "case 989: an authentic ignored-specs repository with a genuinely failing commit still demotes to partial"
else
  common_test_fail "case 989: expected persisted_status=partial, got: $(jqf '.persisted_status')"
fi
if [ "$(jqf '.verdict')" = "defer" ]; then
  common_test_pass "case 989: verdict flips to defer"
else
  common_test_fail "case 989: expected verdict=defer, got: $(jqf '.verdict')"
fi
if grep -q "STATUS DEMOTED: task 989 completed -> partial" <<< "$LAST_STDERR"; then
  common_test_pass "case 989: a named STATUS DEMOTED line naming candidate 989 appears on stderr"
else
  common_test_fail "case 989: expected a STATUS DEMOTED line naming task 989; got: $LAST_STDERR"
fi
if jq -e '(.blockers // []) | length > 0' "$handoff_989" >/dev/null 2>&1; then
  common_test_pass "case 989: the handoff gained a blocker"
else
  common_test_fail "case 989: expected a non-empty handoff blockers[]; got: $(cat "$handoff_989" 2>/dev/null)"
fi
if [ "$(jq -r '.continuation_path // "null"' "$handoff_989" 2>/dev/null)" = "null" ]; then
  common_test_pass "case 989: continuation_path is null after the demotion"
else
  common_test_fail "case 989: expected continuation_path=null; got: $(jq -r '.continuation_path' "$handoff_989" 2>/dev/null)"
fi
# task-ref-ok:end

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture P3 (the gitignored-specs/ blind-spot regression pin): the OLD path-scoped probe
# (`git log ... -- "$TASK_DIR"`) was structurally zero in a repository whose specs/ tree is
# wholly gitignored -- no commit ever touches TASK_DIR there, by construction. The message-keyed
# commit_attribution_count has no such blind spot: a conventional subject touching a TRACKED
# path OUTSIDE specs/ still carries this task's own marker and is still counted. Reuses
# make_specs_ignored()'s own .gitignore-first-then-commit technique (defined above), rather than
# inventing a second gitignore setup.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture P3: a conventional subject touching a tracked path outside a gitignored specs/ tree still corroborates stall_suspected (the old path-scoped probe's blind spot)"
setup_sandbox
make_specs_ignored
mkdir -p "$WORKDIR/specs/1004_stall_probe/plans"
write_state <<'EOF'
{"active_projects":[{"project_number":1004,"title":"gitignored-specs blind-spot probe","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_0000000000_p3.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"1004": 1}, "dispatch_start_ts": {}}
EOF
p3_ts="$(now_ts)"
sleep 1
# task-ref-ok:begin category 6-adjacent: the commit subject below is synthetic fixture data, the
# real "task {N} phase {P}: ..." convention, touching a TRACKED path OUTSIDE the gitignored
# specs/ tree -- never a citation of this repo's own ephemeral task tracker. 1004 is the
# fixture's arbitrary candidate number.
echo "tracked outside specs" > "$WORKDIR/tracked_marker_1004.txt"
( cd "$WORKDIR" && git add -- tracked_marker_1004.txt >/dev/null 2>&1 \
    && git commit -q -m "task 1004 phase 1: touched a tracked path outside specs" >/dev/null 2>&1 )
# task-ref-ok:end
run_sut "specs/1004_stall_probe" 1004 --session sess_0000000000_p3 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --transport-error false --force-invoked false --dispatch-start-ts "$p3_ts" --dry-run
p3="$(jqf '.stall_suspected')"
if [ "$p3" = "true" ]; then
  common_test_pass "stall_suspected (P3): a gitignored-specs/ repo's conventional-subject commit touching a tracked path outside specs/ still corroborates (the old path-scoped probe's blind spot is closed)"
else
  common_test_fail "stall_suspected (P3): expected true under a gitignored specs/ tree, got '$p3'"
fi
# Direct check that specs/ really is gitignored in this fixture -- otherwise this proves nothing
# about the blind spot the old `-- "$TASK_DIR"` pathspec had.
if ( cd "$WORKDIR" && git check-ignore -q -- specs ); then
  common_test_pass "stall_suspected (P3): specs/ is confirmed gitignored in this fixture (the precondition the blind-spot pin depends on)"
else
  common_test_fail "stall_suspected (P3): specs/ is NOT gitignored in this fixture -- the blind-spot precondition does not hold, so the P3 assertion above proves nothing about the blind spot"
fi

# task-ref-ok:begin category 6-adjacent: the "990"/"991"/"992" fixture numbers below, and the
# literal "task 990"/"task 991"/"task 992" substrings asserted against stderr, are synthetic
# fixture data (candidate numbers) exercising orchestrate-cycle-postflight.sh's own
# DERIVED-STALENESS/DERIVED-OUTPUT EXEMPTION message shapes, which literally embed "task
# ${task_number}" -- never a citation of this repo's own ephemeral task tracker. 990/991/992 are
# arbitrary and carry no relationship to any real specs/{NNN}_{SLUG}/ directory.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Cases 990/991/992: the derived-artifact staleness mechanism (scripts/lib/derived-artifact-
# probe-lib.sh), exercised end to end through the real SUT. Two synthetic components
# ("compA"/"compB") live under $WORKDIR/components/, each with a check.sh (an identity input)
# and a certs/digest.txt (its derived output). A fixture-specific
# $WORKDIR/.claude-extensions.json declares `derived_artifact_probes` for cases 990/991 only;
# case 992 omits the file entirely (the regression case).
# ═══════════════════════════════════════════════════════════════════════════════════════════════

# write_derived_components_fixture <num>: both components' check.sh + certs/digest.txt, committed
# at their initial ("v1") content. Call sites then mutate specific files before run_sut to shape
# each case's modified_files.
write_derived_components_fixture() {
  local num="$1"
  mkdir -p "$WORKDIR/specs/${num}_candidate/summaries" \
    "$WORKDIR/components/compA/certs" "$WORKDIR/components/compB/certs"
  echo x > "$WORKDIR/specs/${num}_candidate/summaries/01_x-summary.md"
  echo "compA check v1" > "$WORKDIR/components/compA/check.sh"
  echo "compA cert v1" > "$WORKDIR/components/compA/certs/digest.txt"
  echo "compB check v1" > "$WORKDIR/components/compB/check.sh"
  echo "compB cert v1" > "$WORKDIR/components/compB/certs/digest.txt"
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  cat > "$WORKDIR/specs/${num}_candidate/.orchestrator-loop-guard" <<EOF
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
  cat > "$WORKDIR/specs/${num}_candidate/.orchestrator-handoff.json" <<EOF
{"status": "implemented", "dispatch_seq": 1, "artifacts": [{"type": "summary", "path": "specs/${num}_candidate/summaries/01_x-summary.md", "summary": "y"}], "phases_completed": 1, "phases_total": 1, "blockers": []}
EOF
}

# write_derived_extensions_decl <compA_check_cmd> <compB_check_cmd>: writes
# $WORKDIR/.claude-extensions.json declaring both components' probes.
write_derived_extensions_decl() {
  local a_cmd="$1" b_cmd="$2"
  cat > "$WORKDIR/.claude-extensions.json" <<EOF
{"version":"1.0.0","extensions":{},"derived_artifact_probes":[{"component":"compA","check_command":"${a_cmd}","derived_output_dirs":["components/compA/certs"]},{"component":"compB","check_command":"${b_cmd}","derived_output_dirs":["components/compB/certs"]}]}
EOF
}

# commit_derived_fixture: like commit_fixture, but additionally stages components/ and (if
# present) .claude-extensions.json -- commit_fixture itself only ever stages specs/ and .claude/.
commit_derived_fixture() {
  ( cd "$WORKDIR" && git add specs/ .claude/ components/ >/dev/null 2>&1
    [ -f "$WORKDIR/.claude-extensions.json" ] && git add .claude-extensions.json >/dev/null 2>&1
    git commit -q -m "fixture" >/dev/null 2>&1 )
}

# write_derived_return_meta <num> <modified_files_json>
write_derived_return_meta() {
  local num="$1" mf="$2"
  cat > "$WORKDIR/specs/${num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":${mf}}
EOF
}

common_test_info "Case 990 (evidence-shaped): two declared components, one gate run (compA, probe passes) and one never run (compB, probe fails) -- ends red (verdict defer, derived_staleness true, status left implementing), and compA's regenerated certificate is STAGED, never dropped"

setup_sandbox
write_derived_components_fixture 990
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 990, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate 990 -- evidence-shaped derived staleness", "dependencies": [], "file_scope": ["components/compA/check.sh", "components/compB/check.sh"]}]}
EOF
write_derived_extensions_decl "true" "false"
commit_derived_fixture
# Simulate the agent's own work: compA's gate ran (check.sh AND its certificate both
# regenerated); compB's identity input changed but its gate never ran (check.sh changed, its
# certificate was NOT regenerated and stays at v1 -- exactly the incident shape).
echo "compA check v2" > "$WORKDIR/components/compA/check.sh"
echo "compA cert v2" > "$WORKDIR/components/compA/certs/digest.txt"
echo "compB check v2" > "$WORKDIR/components/compB/check.sh"
write_derived_return_meta 990 '["components/compA/check.sh","components/compA/certs/digest.txt","components/compB/check.sh"]'
run_sut specs/990_candidate --session sess_990 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/990_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 990

if [ "$(jqf '.verdict')" = "defer" ]; then
  common_test_pass "case 990 (evidence-shaped): verdict is 'defer'"
else
  common_test_fail "case 990 (evidence-shaped): expected verdict='defer', got: $LAST_STDOUT"
fi
if [ "$(jqf '.derived_staleness')" = "true" ]; then
  common_test_pass "case 990 (evidence-shaped): derived_staleness is true"
else
  common_test_fail "case 990 (evidence-shaped): expected derived_staleness=true, got: $LAST_STDOUT"
fi
if [ "$(jqf '.persisted_status')" = "implementing" ]; then
  common_test_pass "case 990 (evidence-shaped): persisted_status left at 'implementing'"
else
  common_test_fail "case 990 (evidence-shaped): expected persisted_status='implementing', got: $LAST_STDOUT"
fi
if grep -q "DERIVED-STALENESS" <<< "$LAST_STDERR" && grep -q "compB" <<< "$LAST_STDERR"; then
  common_test_pass "case 990 (evidence-shaped): a DERIVED-STALENESS line names the failing component (compB)"
else
  common_test_fail "case 990 (evidence-shaped): expected a DERIVED-STALENESS line naming compB. stderr: $LAST_STDERR"
fi
if grep -q "EXCURSION DROPPED.*compA/certs/digest.txt" <<< "$LAST_STDERR"; then
  common_test_fail "case 990 (evidence-shaped): compA's regenerated certificate was EXCURSION DROPPED -- the derived-output exemption did not apply"
else
  common_test_pass "case 990 (evidence-shaped): compA's regenerated certificate was NOT dropped as an excursion"
fi
if git -C "$WORKDIR" log -1 --stat --grep='land leftover implementation work' 2>/dev/null | grep -q "components/compA/certs/digest.txt"; then
  common_test_pass "case 990 (evidence-shaped): compA's regenerated certificate IS present in the resulting commit"
else
  common_test_fail "case 990 (evidence-shaped): expected components/compA/certs/digest.txt in the resulting commit"
fi

common_test_info "Case 991 (all probes pass): both components' probes pass -- verdict ok, derived_staleness false, regenerated certificate still staged with its cause"

setup_sandbox
write_derived_components_fixture 991
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 991, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate 991 -- all derived probes pass", "dependencies": [], "file_scope": ["components/compA/check.sh", "components/compB/check.sh"]}]}
EOF
write_derived_extensions_decl "true" "true"
commit_derived_fixture
echo "compA check v2" > "$WORKDIR/components/compA/check.sh"
echo "compA cert v2" > "$WORKDIR/components/compA/certs/digest.txt"
write_derived_return_meta 991 '["components/compA/check.sh","components/compA/certs/digest.txt"]'
run_sut specs/991_candidate --session sess_991 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/991_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 991

if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "case 991 (all pass): verdict is 'ok'"
else
  common_test_fail "case 991 (all pass): expected verdict='ok', got: $LAST_STDOUT"
fi
if [ "$(jqf '.derived_staleness')" = "false" ]; then
  common_test_pass "case 991 (all pass): derived_staleness is false"
else
  common_test_fail "case 991 (all pass): expected derived_staleness=false, got: $LAST_STDOUT"
fi
if [ "$(jqf '.persisted_status')" = "completed" ]; then
  common_test_pass "case 991 (all pass): persisted_status is 'completed'"
else
  common_test_fail "case 991 (all pass): expected persisted_status='completed', got: $LAST_STDOUT"
fi
if git -C "$WORKDIR" log -1 --stat --grep='land leftover implementation work' 2>/dev/null | grep -q "components/compA/certs/digest.txt"; then
  common_test_pass "case 991 (all pass): compA's regenerated certificate IS present in the resulting commit"
else
  common_test_fail "case 991 (all pass): expected components/compA/certs/digest.txt in the resulting commit"
fi

common_test_info "Case 992 (regression): no derived_artifact_probes declaration at all -- byte-for-byte unaffected: the regenerated certificate outside file_scope is DROPPED as an ordinary advisory excursion, exactly as before this mechanism existed"

setup_sandbox
write_derived_components_fixture 992
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 992, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate 992 -- no derived-probe declaration (regression)", "dependencies": [], "file_scope": ["components/compA/check.sh"]}]}
EOF
# Deliberately no write_derived_extensions_decl call -- no .claude-extensions.json at all.
commit_derived_fixture
echo "compA check v2" > "$WORKDIR/components/compA/check.sh"
echo "compA cert v2" > "$WORKDIR/components/compA/certs/digest.txt"
write_derived_return_meta 992 '["components/compA/check.sh","components/compA/certs/digest.txt"]'
run_sut specs/992_candidate --session sess_992 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/992_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 992

if [ "$(jqf '.derived_staleness')" = "false" ]; then
  common_test_pass "case 992 (regression): derived_staleness is false (no declaration, probe never executed)"
else
  common_test_fail "case 992 (regression): expected derived_staleness=false, got: $LAST_STDOUT"
fi
if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "case 992 (regression): verdict is 'ok' (phase accounting alone decides, unaffected by this mechanism)"
else
  common_test_fail "case 992 (regression): expected verdict='ok', got: $LAST_STDOUT"
fi
if grep -q "ADVISORY:.*compA/certs/digest.txt" <<< "$LAST_STDERR"; then
  common_test_pass "case 992 (regression): the ordinary file_scope excursion ADVISORY still fires for the out-of-scope certificate"
else
  common_test_fail "case 992 (regression): expected the ordinary ADVISORY excursion line. stderr: $LAST_STDERR"
fi
if grep -q "EXCURSION DROPPED.*compA/certs/digest.txt" <<< "$LAST_STDERR"; then
  common_test_pass "case 992 (regression): the out-of-scope certificate is EXCURSION DROPPED (not staged), exactly as before this mechanism existed"
else
  common_test_fail "case 992 (regression): expected EXCURSION DROPPED for the out-of-scope certificate. stderr: $LAST_STDERR"
fi
if git -C "$WORKDIR" show --stat -1 2>/dev/null | grep -q "components/compA/certs/digest.txt"; then
  common_test_fail "case 992 (regression): the out-of-scope certificate should NOT be in the resulting commit"
else
  common_test_pass "case 992 (regression): the out-of-scope certificate is correctly absent from the resulting commit"
fi
if grep -q "DERIVED-OUTPUT EXEMPTION" <<< "$LAST_STDERR"; then
  common_test_fail "case 992 (regression): unexpected DERIVED-OUTPUT EXEMPTION line with no declaration present"
else
  common_test_pass "case 992 (regression): no DERIVED-OUTPUT EXEMPTION line (no declaration, strict no-op)"
fi
# task-ref-ok:end

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# invocation_modified_files: the invocation-scoped (never reset) companion to cycle_modified_files,
# keyed by task number as a STRING key, unioned per task. Four regression cases: two-cycle union
# for one task; two distinct tasks produce two keys; a task reporting no modified_files adds no
# key; an absolute-path entry does not corrupt the map.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "invocation_modified_files (1): two postflight calls for the same task across two cycles union into one task key"
setup_sandbox
imf1_num=795
mkdir -p "$WORKDIR/specs/${imf1_num}_candidate/summaries"
echo x > "$WORKDIR/specs/${imf1_num}_candidate/summaries/01_x-summary.md"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${imf1_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #${imf1_num} -- invocation_modified_files two-cycle union", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_795.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"795": 1}, "dispatch_start_ts": {}, "cycle_modified_files": []}
EOF
cat > "$WORKDIR/specs/${imf1_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["agent-system/extensions/core/scripts/a.sh"]}
EOF
run_sut "specs/${imf1_num}_candidate" --session sess_795 --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$imf1_num"
cat > "$WORKDIR/specs/${imf1_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":2,"artifacts":[],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["agent-system/extensions/core/scripts/b.sh"]}
EOF
run_sut "specs/${imf1_num}_candidate" --session sess_795 --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 2 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$imf1_num"
imf1_mt_file="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_795.json"
if jq -e --arg t "$imf1_num" '.invocation_modified_files[$t] == ["agent-system/extensions/core/scripts/a.sh","agent-system/extensions/core/scripts/b.sh"]' "$imf1_mt_file" >/dev/null 2>&1; then
  common_test_pass "invocation_modified_files (1): two cycles for the same task unioned into one key"
else
  common_test_fail "invocation_modified_files (1): expected a union of both files under this task's key: $(cat "$imf1_mt_file" 2>/dev/null)"
fi

common_test_info "invocation_modified_files (2): two different tasks produce two distinct keys"
setup_sandbox
imf2a_num=796
imf2b_num=797
mkdir -p "$WORKDIR/specs/${imf2a_num}_candidate/summaries" "$WORKDIR/specs/${imf2b_num}_candidate/summaries"
echo x > "$WORKDIR/specs/${imf2a_num}_candidate/summaries/01_x-summary.md"
echo x > "$WORKDIR/specs/${imf2b_num}_candidate/summaries/01_x-summary.md"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${imf2a_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #${imf2a_num} -- invocation_modified_files two-task keys", "dependencies": [], "file_scope": []}, {"project_number": ${imf2b_num}, "project_name": "candidate2", "task_type": "general", "status": "implementing", "description": "candidate #${imf2b_num} -- invocation_modified_files two-task keys", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_796.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"796": 1, "797": 1}, "dispatch_start_ts": {}, "cycle_modified_files": []}
EOF
cat > "$WORKDIR/specs/${imf2a_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["agent-system/extensions/core/scripts/c.sh"]}
EOF
run_sut "specs/${imf2a_num}_candidate" --session sess_796 --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$imf2a_num"
cat > "$WORKDIR/specs/${imf2b_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["agent-system/extensions/core/scripts/d.sh"]}
EOF
run_sut "specs/${imf2b_num}_candidate" --session sess_796 --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$imf2b_num"
imf2_mt_file="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_796.json"
if jq -e --arg a "$imf2a_num" --arg b "$imf2b_num" \
  '(.invocation_modified_files[$a] == ["agent-system/extensions/core/scripts/c.sh"]) and (.invocation_modified_files[$b] == ["agent-system/extensions/core/scripts/d.sh"])' \
  "$imf2_mt_file" >/dev/null 2>&1; then
  common_test_pass "invocation_modified_files (2): two different tasks produced two distinct keys"
else
  common_test_fail "invocation_modified_files (2): expected two distinct per-task keys: $(cat "$imf2_mt_file" 2>/dev/null)"
fi

common_test_info "invocation_modified_files (3): a task reporting no modified_files adds no key"
setup_sandbox
imf3_num=798
mkdir -p "$WORKDIR/specs/${imf3_num}_candidate/summaries"
echo x > "$WORKDIR/specs/${imf3_num}_candidate/summaries/01_x-summary.md"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${imf3_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #${imf3_num} -- invocation_modified_files no-key-on-empty", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_798.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"798": 1}, "dispatch_start_ts": {}, "cycle_modified_files": []}
EOF
cat > "$WORKDIR/specs/${imf3_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":[]}
EOF
run_sut "specs/${imf3_num}_candidate" --session sess_798 --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$imf3_num"
imf3_mt_file="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_798.json"
if jq -e --arg t "$imf3_num" '(.invocation_modified_files // {}) | has($t) | not' "$imf3_mt_file" >/dev/null 2>&1; then
  common_test_pass "invocation_modified_files (3): a task with no modified_files adds no key"
else
  common_test_fail "invocation_modified_files (3): expected no key for this task: $(cat "$imf3_mt_file" 2>/dev/null)"
fi

common_test_info "invocation_modified_files (4): an absolute-path entry does not corrupt the map"
setup_sandbox
imf4_num=799
mkdir -p "$WORKDIR/specs/${imf4_num}_candidate/summaries"
echo x > "$WORKDIR/specs/${imf4_num}_candidate/summaries/01_x-summary.md"
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${imf4_num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #${imf4_num} -- invocation_modified_files absolute-path entry", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_799.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"799": 1}, "dispatch_start_ts": {}, "cycle_modified_files": []}
EOF
cat > "$WORKDIR/specs/${imf4_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["/tmp/absolute/excursion.sh"]}
EOF
run_sut "specs/${imf4_num}_candidate" --session sess_799 --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$imf4_num"
imf4_mt_file="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_799.json"
if jq -e '.' "$imf4_mt_file" >/dev/null 2>&1; then
  common_test_pass "invocation_modified_files (4): the multi-state file remains valid JSON after an absolute-path entry"
else
  common_test_fail "invocation_modified_files (4): the multi-state file is no longer valid JSON: $(cat "$imf4_mt_file" 2>/dev/null)"
fi
if jq -e --arg t "$imf4_num" '.invocation_modified_files[$t] == ["/tmp/absolute/excursion.sh"]' "$imf4_mt_file" >/dev/null 2>&1; then
  common_test_pass "invocation_modified_files (4): the absolute-path entry is recorded under its task's key unmodified"
else
  common_test_fail "invocation_modified_files (4): expected the absolute-path entry recorded verbatim: $(cat "$imf4_mt_file" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# task_summaries: the handoff `summary` string, upserted unconditionally on every non-dry-run
# multi-task-mode dispatch for the conclusion report's why-account block. Four regression cases:
# written for a non-failing status (implemented, and separately planned); a second dispatch for
# the same task overwrites rather than appends; an absent or empty handoff summary writes no
# entry at all; --dry-run writes nothing.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
write_ts_fixture() {
  # write_ts_fixture <candidate_num> <active_status> <dispatch_seq> <handoff_summary_json_value>
  # <handoff_status> -- handoff_summary_json_value is a jq --argjson value (a quoted string, or
  # the bare word "null" to omit the field).
  local num="$1" active_status="$2" seq="$3" summary_val="$4" handoff_status="$5"
  mkdir -p "$WORKDIR/specs/${num}_candidate/summaries"
  echo x > "$WORKDIR/specs/${num}_candidate/summaries/01_x-summary.md"
  write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${num}, "project_name": "candidate", "task_type": "general", "status": "${active_status}", "description": "candidate #${num} -- task_summaries", "dependencies": [], "file_scope": []}]}
EOF
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  commit_fixture
  cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${num}.json" <<EOF
{"detected_defects": [], "infra_failures": {}, "dispatch_seq": {"${num}": ${seq}}, "dispatch_start_ts": {}, "cycle_modified_files": []}
EOF
  if [ "$summary_val" = "null" ]; then
    jq -n --arg st "$handoff_status" --argjson seq "$seq" \
      '{status: $st, dispatch_seq: $seq, artifacts: [], phases_completed: 1, phases_total: 1, blockers: []}' \
      > "$WORKDIR/specs/${num}_candidate/.orchestrator-handoff.json"
  else
    jq -n --arg st "$handoff_status" --argjson seq "$seq" --arg s "$summary_val" \
      '{status: $st, summary: $s, dispatch_seq: $seq, artifacts: [], phases_completed: 1, phases_total: 1, blockers: []}' \
      > "$WORKDIR/specs/${num}_candidate/.orchestrator-handoff.json"
  fi
  cat > "$WORKDIR/specs/${num}_candidate/.return-meta.json" <<EOF
{"status":"${handoff_status}","dispatch_seq":${seq},"artifacts":[],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":[]}
EOF
}

common_test_info "task_summaries (1a): written for a non-failing status (implemented)"
setup_sandbox
ts1a_num=830
write_ts_fixture "$ts1a_num" "implementing" 1 "Gave scripts/gate.sh a parseable verdict." "implemented"
run_sut "specs/${ts1a_num}_candidate" --session "sess_${ts1a_num}" --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$ts1a_num"
ts1a_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${ts1a_num}.json"
if jq -e --arg t "$ts1a_num" '.task_summaries[$t] == "Gave scripts/gate.sh a parseable verdict."' "$ts1a_mt" >/dev/null 2>&1; then
  common_test_pass "task_summaries (1a): the handoff summary is persisted for status=implemented"
else
  common_test_fail "task_summaries (1a): expected the handoff summary under this task's key: $(cat "$ts1a_mt" 2>/dev/null)"
fi

common_test_info "task_summaries (1b): written for a non-failing status (planned)"
setup_sandbox
ts1b_num=831
write_ts_fixture "$ts1b_num" "planning" 1 "Chose a write-side fix over a new read." "planned"
run_sut "specs/${ts1b_num}_candidate" --session "sess_${ts1b_num}" --phase plan --task-type general \
  --agent planner-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$ts1b_num"
ts1b_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${ts1b_num}.json"
if jq -e --arg t "$ts1b_num" '.task_summaries[$t] == "Chose a write-side fix over a new read."' "$ts1b_mt" >/dev/null 2>&1; then
  common_test_pass "task_summaries (1b): the handoff summary is persisted for status=planned"
else
  common_test_fail "task_summaries (1b): expected the handoff summary under this task's key: $(cat "$ts1b_mt" 2>/dev/null)"
fi

common_test_info "task_summaries (2): a second dispatch for the same task overwrites rather than appends"
setup_sandbox
ts2_num=832
write_ts_fixture "$ts2_num" "implementing" 1 "First pass: scaffolding only." "implemented"
run_sut "specs/${ts2_num}_candidate" --session "sess_${ts2_num}" --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$ts2_num"
# A second dispatch, same candidate, dispatch_seq advanced -- mirrors a real second cycle.
jq '.dispatch_seq."832" = 2' "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${ts2_num}.json" \
  > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${ts2_num}.json.tmp" \
  && mv "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${ts2_num}.json.tmp" \
     "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${ts2_num}.json"
jq -n --arg s "Second pass: wired it through." \
  '{status: "implemented", summary: $s, dispatch_seq: 2, artifacts: [], phases_completed: 2, phases_total: 2, blockers: []}' \
  > "$WORKDIR/specs/${ts2_num}_candidate/.orchestrator-handoff.json"
cat > "$WORKDIR/specs/${ts2_num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":2,"artifacts":[],"metadata":{"phases_completed":2,"phases_total":2},"modified_files":[]}
EOF
run_sut "specs/${ts2_num}_candidate" --session "sess_${ts2_num}" --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 2 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$ts2_num"
ts2_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${ts2_num}.json"
if jq -e --arg t "$ts2_num" '.task_summaries[$t] == "Second pass: wired it through."' "$ts2_mt" >/dev/null 2>&1; then
  common_test_pass "task_summaries (2): the second dispatch's summary replaced the first (overwrite, not append)"
else
  common_test_fail "task_summaries (2): expected only the second summary under this task's key: $(cat "$ts2_mt" 2>/dev/null)"
fi

common_test_info "task_summaries (3a): an empty-string handoff summary writes no entry at all"
setup_sandbox
ts3a_num=833
write_ts_fixture "$ts3a_num" "implementing" 1 "" "implemented"
run_sut "specs/${ts3a_num}_candidate" --session "sess_${ts3a_num}" --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$ts3a_num"
ts3a_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${ts3a_num}.json"
if jq -e --arg t "$ts3a_num" '(.task_summaries // {}) | has($t) | not' "$ts3a_mt" >/dev/null 2>&1; then
  common_test_pass "task_summaries (3a): an empty-string summary adds no key (not an empty-string entry)"
else
  common_test_fail "task_summaries (3a): expected no key for this task: $(cat "$ts3a_mt" 2>/dev/null)"
fi

common_test_info "task_summaries (3b): an absent handoff summary field writes no entry at all"
setup_sandbox
ts3b_num=834
write_ts_fixture "$ts3b_num" "implementing" 1 "null" "implemented"
run_sut "specs/${ts3b_num}_candidate" --session "sess_${ts3b_num}" --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$ts3b_num"
ts3b_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${ts3b_num}.json"
if jq -e --arg t "$ts3b_num" '(.task_summaries // {}) | has($t) | not' "$ts3b_mt" >/dev/null 2>&1; then
  common_test_pass "task_summaries (3b): an absent summary field adds no key"
else
  common_test_fail "task_summaries (3b): expected no key for this task: $(cat "$ts3b_mt" 2>/dev/null)"
fi

common_test_info "task_summaries (4): --dry-run writes nothing"
setup_sandbox
ts4_num=835
write_ts_fixture "$ts4_num" "implementing" 1 "Would have recorded this, but dry-run." "implemented"
run_sut "specs/${ts4_num}_candidate" --session "sess_${ts4_num}" --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" --dry-run "$ts4_num"
ts4_mt="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_${ts4_num}.json"
if jq -e --arg t "$ts4_num" '(.task_summaries // {}) | has($t) | not' "$ts4_mt" >/dev/null 2>&1; then
  common_test_pass "task_summaries (4): --dry-run performs no write (no key for this task)"
else
  common_test_fail "task_summaries (4): expected --dry-run to write nothing: $(cat "$ts4_mt" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Landing verification at the completion write: the write is refused when the landing gate
# inside update-task-status.sh refuses, proceeds when it passes, and a task the gate cannot bound
# is a clean pass-through. No milestone ref is created on any path: postflight lands nothing
# onto one. Read through jqf's .derived_staleness-sibling .landing field.
# ═══════════════════════════════════════════════════════════════════════════════════════════════

write_milestone_fixture_base() {
  # write_milestone_fixture_base <num>: candidate task dir, summary, loop guard, handoff,
  # return-meta -- the non-milestone-specific half of every case below.
  local num="$1"
  mkdir -p "$WORKDIR/specs/${num}_candidate/summaries"
  echo x > "$WORKDIR/specs/${num}_candidate/summaries/01_x-summary.md"
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  cat > "$WORKDIR/specs/${num}_candidate/.orchestrator-loop-guard" <<EOF
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
  cat > "$WORKDIR/specs/${num}_candidate/.orchestrator-handoff.json" <<EOF
{"status": "implemented", "dispatch_seq": 1, "artifacts": [{"type": "summary", "path": "specs/${num}_candidate/summaries/01_x-summary.md", "summary": "y"}], "phases_completed": 1, "phases_total": 1, "blockers": []}
EOF
  cat > "$WORKDIR/specs/${num}_candidate/.return-meta.json" <<EOF
{"status":"implemented","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1}}
EOF
}

# task-ref-ok:begin category 6-adjacent: the "920"/"921"/"922" fixture numbers in the asserted
# diagnostic lines below are synthetic fixture data, not real task references.
common_test_info "Landing (A): a landing refusal (the batch record names an integration branch HEAD is not on) refuses the completion write and leaves the task at its in-flight status -- proves ordering: the gate runs before the write"

setup_sandbox
write_milestone_fixture_base 920
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 920, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #920", "dependencies": [], "file_scope": []}], "roadmap_milestones": [{"id": "M1", "title": "Fixture milestone", "progress": {"status": "active"}, "review": {"state": "none"}, "batches": [{"task_ids": [920], "description": "fixture batch"}]}]}
EOF
cat > "$WORKDIR/.claude-extensions.json" <<'EOF'
{"version":"1.0.0","extensions":{},"integration_branch":"no-such-branch"}
EOF
mkdir -p "$WORKDIR/specs/.orchestration/batch"
cat > "$WORKDIR/specs/.orchestration/batch/sess_920.json" <<'EOF'
{"schema": 1, "session_id": "sess_920", "task_numbers": [920], "admitted_at": "2026-01-01T00:00:00Z", "integration_branch": "no-such-branch", "integration_branch_declared": true, "landing_proofs": []}
EOF
( cd "$WORKDIR" && git add specs/ .claude/ .claude-extensions.json >/dev/null 2>&1 && git commit -q -m "fixture" >/dev/null 2>&1 )
run_sut specs/920_candidate --session sess_920 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/920_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 920

if [ "$(jqf '.verdict')" = "defer" ]; then
  common_test_pass "landing (A): verdict is 'defer' when the landing gate refuses"
else
  common_test_fail "landing (A): expected verdict='defer', got: $LAST_STDOUT"
fi
if [ "$(jqf '.landing')" = "true" ]; then
  common_test_pass "landing (A): landing is true"
else
  common_test_fail "landing (A): expected landing=true, got: $LAST_STDOUT"
fi
if [ "$(jqf '.persisted_status')" = "implementing" ]; then
  common_test_pass "landing (A): persisted_status stays 'implementing' -- the completion write never fired despite implemented_gate_passed being true (ordering proof)"
else
  common_test_fail "landing (A): expected persisted_status='implementing', got: $LAST_STDOUT"
fi
if grep -q "LANDING-REFUSED: task 920's completion status write was refused by the landing verification (exit 7)" <<< "$LAST_STDERR"; then
  common_test_pass "landing (A): a named LANDING-REFUSED notice is emitted"
else
  common_test_fail "landing (A): expected a LANDING-REFUSED notice. stderr: $LAST_STDERR"
fi
# The predicate's own line names the check and the remedy; the notice above points at it.
if grep -q "LANDING-REFUSED task 920 \[V1 branch\]" <<< "$LAST_STDERR" \
   && grep "LANDING-REFUSED task 920" <<< "$LAST_STDERR" | grep -q "Remedy:"; then
  common_test_pass "landing (A): the predicate's own line names the check and a remedy"
else
  common_test_fail "landing (A): expected the predicate's V1 line with a remedy. stderr: $LAST_STDERR"
fi
if [ "$(git -C "$WORKDIR" for-each-ref | grep -c 'refs/heads/milestone/')" = "0" ]; then
  common_test_pass "landing (A): the refusal created no milestone ref"
else
  common_test_fail "landing (A): a refs/heads/milestone/* ref exists after a refusal"
fi

common_test_info "Landing (B): a task that is a member of a roadmap milestone batch completes, and no milestone ref is created -- postflight lands nothing onto one"

setup_sandbox
write_milestone_fixture_base 921
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 921, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #921", "dependencies": [], "file_scope": []}], "roadmap_milestones": [{"id": "M1", "title": "Fixture milestone", "progress": {"status": "active"}, "review": {"state": "none"}, "batches": [{"task_ids": [921], "description": "fixture batch"}]}]}
EOF
commit_fixture
run_sut specs/921_candidate --session sess_921 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/921_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 921

if [ "$(jqf '.verdict')" = "ok" ]; then
  common_test_pass "landing (B): verdict is 'ok' when landing succeeds"
else
  common_test_fail "landing (B): expected verdict='ok', got: $LAST_STDOUT ($LAST_STDERR)"
fi
if [ "$(jqf '.landing')" = "false" ]; then
  common_test_pass "landing (B): landing is false"
else
  common_test_fail "landing (B): expected landing=false, got: $LAST_STDOUT"
fi
if [ "$(jqf '.persisted_status')" = "completed" ]; then
  common_test_pass "landing (B): persisted_status advances to 'completed'"
else
  common_test_fail "landing (B): expected persisted_status='completed', got: $LAST_STDOUT"
fi
if git -C "$WORKDIR" for-each-ref "refs/heads/milestone/" | grep -q .; then
  common_test_fail "landing (B): a refs/heads/milestone/* ref was created for a milestone-batch member"
else
  common_test_pass "landing (B): no refs/heads/milestone/* ref was created for a milestone-batch member"
fi

common_test_info "Landing (C): a task absent from every roadmap_milestones batch and from every batch record is a clean pass-through -- the completion write proceeds and no milestone ref is created"

setup_sandbox
write_milestone_fixture_base 922
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 922, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #922", "dependencies": [], "file_scope": []}]}
EOF
commit_fixture
run_sut specs/922_candidate --session sess_922 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/922_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 922

if [ "$(jqf '.verdict')" = "ok" ] && [ "$(jqf '.landing')" = "false" ] && [ "$(jqf '.persisted_status')" = "completed" ]; then
  common_test_pass "landing (C): no-milestone pass-through -- verdict ok, landing false, persisted_status completed"
else
  common_test_fail "landing (C): expected verdict=ok/landing=false/persisted_status=completed, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if git -C "$WORKDIR" for-each-ref "refs/heads/milestone/" | grep -q .; then
  common_test_fail "landing (C): no refs/heads/milestone/* ref should exist for a task in no batch"
else
  common_test_pass "landing (C): no refs/heads/milestone/* ref was created"
fi

# task-ref-ok:end

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Leftover work is committed ahead of the completion status write
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# task-ref-ok:begin category 6-adjacent: the "993"/"994"/"995" fixture numbers below, and the
# literal commit subjects asserted against, are synthetic fixture data, not real task references.
LEFTOVER_SUBJECT='land leftover implementation work'

# write_leftover_fixture <num> <return_meta_status>: one tracked source file edited and left
# uncommitted, reported in modified_files beside the task's own summary; empty file_scope so no
# excursion filtering runs. Requires setup_sandbox to have already run.
write_leftover_fixture() {
  local num="$1" meta_status="$2"
  mkdir -p "$WORKDIR/specs/${num}_candidate/summaries" "$WORKDIR/src"
  echo v1 > "$WORKDIR/src/work.sh"
  ( cd "$WORKDIR" && git add src/work.sh )
  write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": ${num}, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #${num}", "dependencies": [], "file_scope": []}]}
EOF
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  commit_fixture
  echo v2 > "$WORKDIR/src/work.sh"
  echo x > "$WORKDIR/specs/${num}_candidate/summaries/01_x-summary.md"
  cat > "$WORKDIR/specs/${num}_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
  cat > "$WORKDIR/specs/${num}_candidate/.return-meta.json" <<EOF
{"status":"${meta_status}","dispatch_seq":1,"artifacts":[{"type":"summary","path":"specs/${num}_candidate/summaries/01_x-summary.md","summary":"y"}],"metadata":{"phases_completed":1,"phases_total":1},"modified_files":["specs/${num}_candidate/summaries/01_x-summary.md","src/work.sh"]}
EOF
}
run_leftover_sut() {
  local num="$1"
  run_sut "specs/${num}_candidate" --session "sess_${num}" --phase implement --task-type general \
    --agent general-implementation-agent --loop-guard-file "specs/${num}_candidate/.orchestrator-loop-guard" \
    --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" "$num"
}

common_test_info "Case 993: the leftover-work commit precedes the status write; the completion commit follows it"
setup_sandbox
write_leftover_fixture 993 implemented
base_993=$(git -C "$WORKDIR" rev-parse HEAD)
run_leftover_sut 993
subjects_993=$(git -C "$WORKDIR" log --reverse --format=%s "${base_993}..HEAD")
if [ "$subjects_993" = "task 993: ${LEFTOVER_SUBJECT}"$'\n'"task 993: complete implementation" ]; then
  common_test_pass "case 993: exactly two commits, the leftover-work commit first and the completion commit second"
else
  common_test_fail "case 993: expected the leftover-work commit then the completion commit, got: $subjects_993 ($LAST_STDERR)"
fi
leftover_993=$(git -C "$WORKDIR" log -1 --format=%H --grep="$LEFTOVER_SUBJECT")
if [ "$(git -C "$WORKDIR" show --name-only --format= "$leftover_993")" = "src/work.sh" ]; then
  common_test_pass "case 993: the leftover-work commit carries the reported source file and nothing under the state directory"
else
  common_test_fail "case 993: unexpected leftover-work commit contents: $(git -C "$WORKDIR" show --name-only --format= "$leftover_993")"
fi
if [ "$(git -C "$WORKDIR" show "${leftover_993}:specs/state.json" | jq -r '.active_projects[0].status')" = "implementing" ] \
   && [ "$(git -C "$WORKDIR" show "HEAD:specs/state.json" | jq -r '.active_projects[0].status')" = "completed" ]; then
  common_test_pass "case 993: the state file reads implementing at the leftover-work commit and completed at the completion commit"
else
  common_test_fail "case 993: the status write did not fall between the two commits"
fi
if git -C "$WORKDIR" show --name-only --format= HEAD | grep -qx "specs/993_candidate/summaries/01_x-summary.md"; then
  common_test_pass "case 993: the task's own summary stays in the completion commit"
else
  common_test_fail "case 993: expected the summary in the completion commit, got: $(git -C "$WORKDIR" show --name-only --format= HEAD)"
fi
if [ "$(jqf '.verdict')" = "ok" ] && [ "$(jqf '.persisted_status')" = "completed" ] \
   && [ -z "$(git -C "$WORKDIR" status --porcelain -- src/work.sh)" ]; then
  common_test_pass "case 993: verdict ok, persisted_status completed, and the source file is clean against HEAD"
else
  common_test_fail "case 993: expected verdict=ok/persisted_status=completed with a clean source file, got: $LAST_STDOUT"
fi
if [ "$(echo "$LAST_STDOUT" | grep -c .)" = "1" ] && echo "$LAST_STDOUT" | jq -e . >/dev/null 2>&1; then
  common_test_pass "case 993: stdout is still exactly one JSON line"
else
  common_test_fail "case 993: stdout is not one JSON line: $LAST_STDOUT"
fi

common_test_info "Case 994: a leftover-work commit that does not land refuses the status write"
setup_sandbox
write_leftover_fixture 994 implemented
mv "$WORKDIR/.claude/scripts/git-commit-scoped.sh" "$WORKDIR/.claude/scripts/git-commit-scoped.real.sh"
cat > "$WORKDIR/.claude/scripts/git-commit-scoped.sh" <<'EOF'
#!/usr/bin/env bash
# Refuses the leftover-work commit as a contended path (exit 3); every other commit is real.
case "$*" in
  *"land leftover implementation work"*) exit 3 ;;
esac
exec bash "$(dirname "${BASH_SOURCE[0]}")/git-commit-scoped.real.sh" "$@"
EOF
chmod +x "$WORKDIR/.claude/scripts/git-commit-scoped.sh"
run_leftover_sut 994
if [ "$(jqf '.verdict')" = "defer" ] && [ "$(jqf '.persisted_status')" = "implementing" ] \
   && [ "$(jq -r '.active_projects[0].status' "$STATE_FILE")" = "implementing" ]; then
  common_test_pass "case 994: verdict defer and the task is left implementing -- the completion write never happened"
else
  common_test_fail "case 994: expected verdict=defer/persisted_status=implementing, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if git -C "$WORKDIR" log --format=%s | grep -q "complete implementation"; then
  common_test_fail "case 994: a 'complete implementation' commit was made for a task whose work did not land"
else
  common_test_pass "case 994: no commit claims completion"
fi
if grep -q "ERROR: git-commit-scoped.sh exited 3 for task 994's leftover-work commit" <<< "$LAST_STDERR"; then
  common_test_pass "case 994: the refusal names the task, the exit code and the leftover-work commit"
else
  common_test_fail "case 994: expected a named leftover-work ERROR on stderr; got: $LAST_STDERR"
fi
if git -C "$WORKDIR" log -1 --format=%s | grep -q "^task 994: orchestration paused"; then
  common_test_pass "case 994: the per-cycle commit that follows reads 'orchestration paused', not completion"
else
  common_test_fail "case 994: expected an 'orchestration paused' per-cycle commit, got: $(git -C "$WORKDIR" log -1 --format=%s)"
fi
if jq -e 'select(.class == "landing verification")' "$WORKDIR/specs/994_candidate/issues.jsonl" >/dev/null 2>&1; then
  common_test_pass "case 994: one issue-log entry of class 'landing verification' records the refusal"
else
  common_test_fail "case 994: expected a 'landing verification' issue-log entry"
fi

common_test_info "Case 995: a dispatch that is not 'implemented' makes the one per-cycle commit it always made"
setup_sandbox
write_leftover_fixture 995 partial
cat > "$WORKDIR/specs/995_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 1, "summary": "in progress", "artifacts": [], "phases_completed": 0, "phases_total": 1, "blockers": []}
EOF
base_995=$(git -C "$WORKDIR" rev-parse HEAD)
run_leftover_sut 995
subjects_995=$(git -C "$WORKDIR" log --format=%s "${base_995}..HEAD")
if [ "$(echo "$subjects_995" | grep -c .)" = "1" ] && ! echo "$subjects_995" | grep -q "$LEFTOVER_SUBJECT"; then
  common_test_pass "case 995: exactly one commit and no leftover-work commit for a partial dispatch"
else
  common_test_fail "case 995: expected one per-cycle commit and no leftover-work commit, got: $subjects_995 ($LAST_STDERR)"
fi
if git -C "$WORKDIR" show --name-only --format= HEAD | grep -qx "src/work.sh"; then
  common_test_pass "case 995: the per-cycle commit still carries the reported source file"
else
  common_test_fail "case 995: expected src/work.sh in the per-cycle commit, got: $(git -C "$WORKDIR" show --name-only --format= HEAD)"
fi

common_test_info "Case 996: a status write refused by the landing verification (exit 7) claims nothing"
setup_sandbox
write_leftover_fixture 996 implemented
mv "$WORKDIR/.claude/scripts/update-task-status.sh" "$WORKDIR/.claude/scripts/update-task-status.real.sh"
cat > "$WORKDIR/.claude/scripts/update-task-status.sh" <<'STUBEOF'
#!/usr/bin/env bash
# Refuses an implement postflight the way the landing gate does (exit 7, no write); every other
# call is real.
if [ "${1:-}" = "postflight" ] && [ "${3:-}" = "implement" ]; then
  echo "LANDING-REFUSED task ${2} [V5 nothing left behind]: stubbed refusal" >&2
  exit 7
fi
exec bash "$(dirname "${BASH_SOURCE[0]}")/update-task-status.real.sh" "$@"
STUBEOF
chmod +x "$WORKDIR/.claude/scripts/update-task-status.sh"
run_leftover_sut 996
if [ "$(jqf '.verdict')" = "defer" ] && [ "$(jqf '.persisted_status')" = "implementing" ] \
   && [ "$(jqf '.landing')" = "true" ]; then
  common_test_pass "case 996: verdict defer, persisted_status implementing, and the landing refusal is reported in the verdict"
else
  common_test_fail "case 996: expected verdict=defer/persisted_status=implementing/landing refusal true, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if git -C "$WORKDIR" log --format=%s | grep -q "complete implementation"; then
  common_test_fail "case 996: a 'complete implementation' commit was made after an exit-7 refusal"
else
  common_test_pass "case 996: no commit subject claims completion"
fi
if grep -q "LANDING-REFUSED: task 996's completion status write was refused by the landing verification (exit 7)" <<< "$LAST_STDERR"; then
  common_test_pass "case 996: one LANDING-REFUSED line names the task and points at the predicate's own line"
else
  common_test_fail "case 996: expected the LANDING-REFUSED line on stderr; got: $LAST_STDERR"
fi
if [ "$(jq -s '[.[] | select(.class == "landing verification" and .severity == "costly")] | length' "$WORKDIR/specs/996_candidate/issues.jsonl" 2>/dev/null)" = "1" ]; then
  common_test_pass "case 996: exactly one costly 'landing verification' issue-log entry"
else
  common_test_fail "case 996: expected one costly 'landing verification' issue-log entry, got: $(cat "$WORKDIR/specs/996_candidate/issues.jsonl" 2>/dev/null)"
fi
if [ "$(jq -r '.active_projects[0].completion_summary // ""' "$STATE_FILE")" = "" ]; then
  common_test_pass "case 996: no completion summary was propagated for the refused task"
else
  common_test_fail "case 996: a completion summary was propagated despite the refusal"
fi

common_test_info "Case 997: the completion commit's body carries the landing proof's phase list and commit list"
setup_sandbox
write_leftover_fixture 997 implemented
mkdir -p "$WORKDIR/specs/997_candidate/plans" "$WORKDIR/specs/.orchestration/batch"
cat > "$WORKDIR/specs/997_candidate/plans/01_x.md" <<'PLANEOF'
# Implementation Plan: candidate

- **Status**: [IMPLEMENTING]

### Phase 1: Build the thing [COMPLETED]

### Phase 2: Polish the thing [COMPLETED]
PLANEOF
jq '. + {source_store_commits: [{repository: "second-repo", commit: "abc123"}]}' \
  "$WORKDIR/specs/997_candidate/.return-meta.json" > "$WORKDIR/specs/997_candidate/.return-meta.json.new" \
  && mv "$WORKDIR/specs/997_candidate/.return-meta.json.new" "$WORKDIR/specs/997_candidate/.return-meta.json"
jq -n --arg b "$(git -C "$WORKDIR" symbolic-ref --short HEAD)" \
  '{schema: 1, session_id: "sess_997", task_numbers: [997], admitted_at: "2026-01-01T00:00:00Z",
    integration_branch: $b, integration_branch_declared: false, landing_proofs: []}' \
  > "$WORKDIR/specs/.orchestration/batch/sess_997.json"
run_leftover_sut 997
leftover_997=$(git -C "$WORKDIR" log -1 --format=%H --grep="$LEFTOVER_SUBJECT")
body_997=$(git -C "$WORKDIR" log -1 --format=%B --grep='complete implementation')
if [ "$(jq -r '.landing_proofs | length' "$WORKDIR/specs/.orchestration/batch/sess_997.json")" = "1" ] \
   && [ "$(jq -r '.landing_proofs[0].end_commit' "$WORKDIR/specs/.orchestration/batch/sess_997.json")" = "$leftover_997" ]; then
  common_test_pass "case 997: the status write recorded one landing proof whose end commit is the leftover-work commit"
else
  common_test_fail "case 997: expected one landing proof ending at the leftover-work commit, got: $(cat "$WORKDIR/specs/.orchestration/batch/sess_997.json") ($LAST_STDERR)"
fi
if [ "$(git -C "$WORKDIR" log -1 --format=%s)" = "task 997: complete implementation" ] \
   && grep -q -- "- Phase 1: Build the thing" <<< "$body_997" \
   && grep -q -- "- Phase 2: Polish the thing" <<< "$body_997"; then
  common_test_pass "case 997: the completion commit's body lists the phases"
else
  common_test_fail "case 997: expected the phase list in the completion commit body, got: $body_997 ($LAST_STDERR)"
fi
if [ -n "$leftover_997" ] && grep -q -- "- ${leftover_997}" <<< "$body_997" \
   && grep -q "End commit: ${leftover_997}" <<< "$body_997" \
   && grep -q -- "- second-repo abc123" <<< "$body_997"; then
  common_test_pass "case 997: the body lists the attributed commits, the end commit and the second-repository commit"
else
  common_test_fail "case 997: the body lacks the commit list, the end commit or the second-repository commit: $body_997"
fi
if grep -q "^Session: sess_997$" <<< "$body_997"; then
  common_test_pass "case 997: the session line still closes the message"
else
  common_test_fail "case 997: the session line is missing from the completion commit: $body_997"
fi
setup_sandbox
write_leftover_fixture 993 implemented
run_leftover_sut 993
body_993=$(git -C "$WORKDIR" log -1 --format=%b --grep='complete implementation')
if ! grep -q "Phases:" <<< "$body_993" && grep -q "^Session: sess_993$" <<< "$body_993"; then
  common_test_pass "case 997 (no proof): with no landing proof the body carries the session line only"
else
  common_test_fail "case 997 (no proof): unexpected completion commit body: $body_993"
fi
# task-ref-ok:end

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (META_SUPERSEDED): a per-dispatch supersession sidecar
# (`.dispatch/<seq>.superseded.json`) is present for the dispatch_seq under judgement. The shared
# `.return-meta.json` deliberately carries a DIFFERENT (newer) dispatch's own authoritative
# record, proving this is read correctly as belonging to someone else, not misattributed to the
# superseded dispatch. Records NO defect of any class, charges NO infra failure, makes NO status
# transition, and resolves verdict="defer" (never "failed") -- the direct opposite of the
# META_DISPATCH_SEQ_MISMATCH arm's attribution.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (META_SUPERSEDED): supersession sidecar records no defect, no infra charge, no status transition, verdict=defer"
setup_sandbox
stub_agent_file general-research-agent
mkdir -p "$WORKDIR/specs/920_candidate/reports" "$WORKDIR/specs/920_candidate/.dispatch"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 920, "project_name": "candidate", "task_type": "general", "status": "researching", "description": "candidate #920 -- META_SUPERSEDED_NOOP fixture", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/920_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 3, "detected_defects": [], "infra_failures": 0}
EOF
window_start=$(( $(now_ts) - 5 ))
# The shared file carries dispatch_seq=3 (a NEWER dispatch's own record) -- this dispatch's own
# seq under judgement is 1, deliberately mismatched, to prove the sidecar check pre-empts any
# meta_file-based read rather than misreading this newer record as belonging to seq 1.
cat > "$WORKDIR/specs/920_candidate/.return-meta.json" <<'EOF'
{"status":"researched","dispatch_seq":3,"artifacts":[{"type":"report","path":"specs/920_candidate/reports/01_x.md","summary":"y"}]}
EOF
echo '{"dispatch_seq":1,"phase":"research","observed_counter":3,"observed_status":"researching","verdict_reason":"own_dispatch_seq=1 < dispatch_seq_counter=3","agent_type":"general-research-agent","session_id":"sess_920","aborted_at":"2026-01-01T00:00:00Z"}' \
  > "$WORKDIR/specs/920_candidate/.dispatch/1.superseded.json"
run_sut specs/920_candidate --session sess_920 --phase research --task-type general \
  --agent general-research-agent --loop-guard-file specs/920_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 920

if [ "$(jqf '.verdict')" = "defer" ]; then
  common_test_pass "fixture (META_SUPERSEDED): verdict=defer, never failed"
else
  common_test_fail "fixture (META_SUPERSEDED): expected verdict=defer, got: $LAST_STDOUT ($LAST_STDERR)"
fi
ms_defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/920_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$ms_defect_count" = "0" ]; then
  common_test_pass "fixture (META_SUPERSEDED): zero detected_defects rows of any class recorded"
else
  common_test_fail "fixture (META_SUPERSEDED): expected 0 detected_defects, got $ms_defect_count"
fi
ms_infra_failures=$(jq -r '.infra_failures // 0' "$WORKDIR/specs/920_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$ms_infra_failures" = "0" ]; then
  common_test_pass "fixture (META_SUPERSEDED): zero infra_failures charged"
else
  common_test_fail "fixture (META_SUPERSEDED): expected 0 infra_failures, got $ms_infra_failures"
fi
new_status_920=$(jq -r --argjson n 920 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_920" = "researching" ]; then
  common_test_pass "fixture (META_SUPERSEDED): task status unchanged (no status transition attempted)"
else
  common_test_fail "fixture (META_SUPERSEDED): expected status to remain researching, got: $new_status_920"
fi
if jq -e --argjson n 920 '.active_projects[] | select(.project_number == $n) | has("blocked_cause") | not' "$WORKDIR/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "fixture (META_SUPERSEDED): no durable blocked_cause write either -- a correctly-aborted no-op writes no status at all"
else
  common_test_fail "fixture (META_SUPERSEDED): unexpected durable blocked_cause write for a correctly-aborted no-op: $(jq -c --argjson n 920 '.active_projects[] | select(.project_number == $n)' "$WORKDIR/specs/state.json")"
fi
if echo "$LAST_STDERR" | grep -q "correctly recognized its own supersession"; then
  common_test_pass "fixture (META_SUPERSEDED): stderr states the dispatch correctly recognized its own supersession, the opposite of the mismatch arm's attribution"
else
  common_test_fail "fixture (META_SUPERSEDED): expected the benign supersession notice on stderr, got: $LAST_STDERR"
fi
if echo "$LAST_STDERR" | grep -qi "dispatch_seq mismatch\|the real fault is agent-side"; then
  common_test_fail "fixture (META_SUPERSEDED): stderr must never read as a mismatch/agent-fault attribution for this case"
else
  common_test_pass "fixture (META_SUPERSEDED): stderr carries no mismatch/agent-fault attribution"
fi
# Commit-message half (reproduced live before the fix, per the plan's own reproduction task):
# dispatch_status is never assigned on this path (recovery declined before the assignment), so
# the commit-message `case "$dispatch_status" in ... *)` catch-all previously fell to
# "task N: orchestration dispatch off-schema" -- a benign no-op mischarged as off-schema. The
# fix recognizes decline_reason == META_SUPERSEDED_NOOP ahead of that case and emits a message
# naming the benign outcome instead.
ms_commit_subject=$(cd "$WORKDIR" && git log -1 --format=%s)
if [[ "$ms_commit_subject" == *"off-schema"* ]]; then
  common_test_fail "fixture (META_SUPERSEDED): commit message must not read off-schema for a correctly-aborted no-op, got: '$ms_commit_subject'"
else
  common_test_pass "fixture (META_SUPERSEDED): commit message does not read off-schema for a correctly-aborted no-op (got: '$ms_commit_subject')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (QUOTA_EXHAUSTED), candidate #1100: --quota-exhausted true -- no RECOVERY_DECLINED
# defect, pre-dispatch status restored from pending_dispatch's prior_status, quota_halt present
# in both the emitted JSON and mt_state_file-equivalent loop-guard-free path, infra_exempt_cycle
# true. No handoff, a present in-window .return-meta.json (status=in_progress) mirrors the
# research report's observed scenario (Stage-0 early metadata landed before the quota wall hit).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (QUOTA_EXHAUSTED): quota-flagged dispatch -- infra-exempt, status restored, no defect"
setup_sandbox
mkdir -p "$WORKDIR/specs/1100_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1100, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #1100 -- quota-exhausted dispatch", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
# pending_dispatch's prior_status ("researched") is DIFFERENT from the current state.json status
# ("planning", the in-flight marker skill_preflight_update already wrote before this dispatch),
# so a passing restore assertion proves an actual write occurred, not a coincidental match.
cat > "$WORKDIR/specs/1100_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0,
 "pending_dispatch": {"seq": 1, "phase": "plan", "forced": false, "prior_status": "researched",
                       "prior_last_updated": "2026-12-01T00:00:00Z", "prior_session_id": "sess_prior"}}
EOF
window_start=$(now_ts)
cat > "$WORKDIR/specs/1100_candidate/.return-meta.json" <<EOF
{"status": "in_progress", "dispatch_seq": 1}
EOF
run_sut specs/1100_candidate --session sess_1100 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/1100_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" --quota-exhausted true \
  --quota-reset-hint "2026-12-08T00:00:00Z" --quota-model "opus" --quota-alternatives "sonnet,haiku" 1100

if [ "$(jqf '.persisted_status')" = "researched" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED): pre-dispatch status (researched) restored"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED): expected persisted_status=researched, got: $LAST_STDOUT ($LAST_STDERR)"
fi
state_status_1100=$(jq -r --argjson n 1100 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$state_status_1100" = "researched" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED): state.json's own status field actually shows the restored value"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED): expected state.json status=researched, got: $state_status_1100"
fi
if [ "$(jqf '.infra_exempt_cycle')" = "true" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED): infra_exempt_cycle=true"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED): expected infra_exempt_cycle=true, got: $LAST_STDOUT"
fi
if jq -e '.quota_halt != null and .quota_halt.model == "opus" and .quota_halt.reset_hint == "2026-12-08T00:00:00Z"' <<<"$LAST_STDOUT" >/dev/null 2>&1; then
  common_test_pass "fixture (QUOTA_EXHAUSTED): quota_halt present in emitted JSON with the given fields"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED): expected a populated quota_halt object, got: $LAST_STDOUT"
fi
qe_defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/1100_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$qe_defect_count" = "0" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED): zero detected_defects rows recorded (no RECOVERY_DECLINED)"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED): expected 0 detected_defects, got $qe_defect_count: $(jq -c '.detected_defects' "$WORKDIR/specs/1100_candidate/.orchestrator-loop-guard")"
fi
qe_infra_failures=$(jq -r '.infra_failures // 0' "$WORKDIR/specs/1100_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$qe_infra_failures" = "1" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED): infra_failures incremented for auditability"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED): expected infra_failures=1, got $qe_infra_failures"
fi
if echo "$LAST_STDERR" | grep -q "usage-limit/quota wall"; then
  common_test_pass "fixture (QUOTA_EXHAUSTED): stderr carries the quota classification notice"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED): expected a usage-limit/quota wall notice on stderr, got: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (QUOTA_EXHAUSTED default-false), candidate #1101: byte-identical setup to #1100 except
# --quota-exhausted is OMITTED (defaults false) -- today's RECOVERY_DECLINED behaviour must stay
# unchanged: the new arm is additive, never a widened trigger on the existing STATUS_IN_PROGRESS
# decline path.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (QUOTA_EXHAUSTED default-false): omitting --quota-exhausted leaves RECOVERY_DECLINED behaviour unchanged"
setup_sandbox
mkdir -p "$WORKDIR/specs/1101_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1101, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #1101 -- default-false regression pin", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/1101_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0,
 "pending_dispatch": {"seq": 1, "phase": "plan", "forced": false, "prior_status": "researched",
                       "prior_last_updated": "2026-12-01T00:00:00Z", "prior_session_id": "sess_prior"}}
EOF
window_start=$(now_ts)
cat > "$WORKDIR/specs/1101_candidate/.return-meta.json" <<EOF
{"status": "in_progress", "dispatch_seq": 1}
EOF
run_sut specs/1101_candidate --session sess_1101 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/1101_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" 1101

if [ "$(jqf '.persisted_status')" = "planning" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED default-false): status NOT restored (stays at planning, uncharged by the quota arm)"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED default-false): expected persisted_status=planning (unchanged), got: $LAST_STDOUT ($LAST_STDERR)"
fi
if jq -e '.quota_halt == null' <<<"$LAST_STDOUT" >/dev/null 2>&1; then
  common_test_pass "fixture (QUOTA_EXHAUSTED default-false): quota_halt stays null"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED default-false): expected quota_halt=null, got: $LAST_STDOUT"
fi
drf_defect_count=$(jq -r '.detected_defects | map(select(.defect_class == "RECOVERY_DECLINED")) | length' "$WORKDIR/specs/1101_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$drf_defect_count" = "1" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED default-false): unchanged RECOVERY_DECLINED behaviour -- exactly one row recorded"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED default-false): expected exactly one RECOVERY_DECLINED row, got $drf_defect_count"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (QUOTA_EXHAUSTED, stale handoff), candidate #1102: the exact observed scenario -- a
# PRESENT handoff left on disk by an OLDER dispatch (dispatch_seq=3) of the same task, this
# dispatch mints dispatch_seq=5, and --quota-exhausted true fires. Before the widened gate at
# the quota/context-exhaustion arm, `[ ! -f "$handoff_file" ]` alone was false here (the file
# exists), so the whole QUOTA_EXHAUSTED arm was unreachable and this fell through to the
# genuinely-failed path with a stall/strand re-prompt recommended -- re-dispatching onto the
# same exhausted model. The fix: a handoff belonging to another dispatch is treated as absent.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (QUOTA_EXHAUSTED, stale handoff): a present OLDER-dispatch handoff does not block the usage-limit arm"
setup_sandbox
mkdir -p "$WORKDIR/specs/1102_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1102, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #1102 -- quota-exhausted dispatch behind a stale handoff", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/1102_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 5, "detected_defects": [], "infra_failures": 0,
 "pending_dispatch": {"seq": 5, "phase": "plan", "forced": false, "prior_status": "researched",
                       "prior_last_updated": "2026-12-01T00:00:00Z", "prior_session_id": "sess_prior"}}
EOF
# A FRESH-mtime handoff (so the mtime gate alone would not mark it stale) left by dispatch #3 of
# this same task -- the dispatch_seq-mismatch gate is the one that must catch it. This dispatch
# mints dispatch_seq=5; window_start predates the handoff's own write, so its mtime is in-window.
window_start=$(( $(now_ts) - 5 ))
cat > "$WORKDIR/specs/1102_candidate/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "dispatch_seq": 3, "phases_completed": 1, "phases_total": 6}
EOF
cat > "$WORKDIR/specs/1102_candidate/.return-meta.json" <<EOF
{"status": "in_progress", "dispatch_seq": 5}
EOF
run_sut specs/1102_candidate --session sess_1102 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/1102_candidate/.orchestrator-loop-guard \
  --dispatch-seq 5 --dispatch-start-ts "$window_start" --quota-exhausted true \
  --quota-reset-hint "2026-12-08T00:00:00Z" --quota-model "opus" --quota-alternatives "sonnet,haiku" 1102

if echo "$LAST_STDERR" | grep -q "DISPATCH_SEQ MISMATCH (older)"; then
  common_test_pass "fixture (QUOTA_EXHAUSTED, stale handoff): dispatch_seq-mismatch gate fired as expected (older direction)"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED, stale handoff): expected a DISPATCH_SEQ MISMATCH (older) notice, got: $LAST_STDERR"
fi
if [ "$(jqf '.infra_exempt_cycle')" = "true" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED, stale handoff): infra_exempt_cycle=true despite the present stale handoff"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED, stale handoff): expected infra_exempt_cycle=true, got: $LAST_STDOUT"
fi
if jq -e '.quota_halt != null and .quota_halt.model == "opus"' <<<"$LAST_STDOUT" >/dev/null 2>&1; then
  common_test_pass "fixture (QUOTA_EXHAUSTED, stale handoff): quota_halt populated"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED, stale handoff): expected a populated quota_halt object, got: $LAST_STDOUT"
fi
# verdict=defer (never "failed") entails no stall/strand re-prompt: that routing (WORK (o)) only
# ever fires on verdict="failed", structurally unreachable once infra_exempt_cycle routes this to
# "defer" in the verdict-resolution ladder -- so this single assertion subsumes "no re-prompt
# queued" without needing a separate multi-task mt_state_file fixture to observe it directly.
if [ "$(jqf '.verdict')" = "defer" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED, stale handoff): verdict=defer, not failed -- no stall/strand re-prompt is reachable"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED, stale handoff): expected verdict=defer, got: $LAST_STDOUT"
fi
qsh_defect_count=$(jq '.detected_defects | length' "$WORKDIR/specs/1102_candidate/.orchestrator-loop-guard" 2>/dev/null)
if [ "$qsh_defect_count" = "0" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED, stale handoff): zero detected_defects rows -- no RECOVERY_DECLINED and no HANDOFF_STALE_OR_ABSENT"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED, stale handoff): expected 0 detected_defects, got $qsh_defect_count: $(jq -c '.detected_defects' "$WORKDIR/specs/1102_candidate/.orchestrator-loop-guard")"
fi
if echo "$LAST_STDERR" | grep -q "superseded by the quota/context-exhaustion infrastructure classification"; then
  common_test_pass "fixture (QUOTA_EXHAUSTED, stale handoff): the pending HANDOFF_STALE_OR_ABSENT capture was explicitly suppressed, not silently dropped"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED, stale handoff): expected the new suppression NOTE on stderr, got: $LAST_STDERR"
fi
if [ "$(jqf '.persisted_status')" = "researched" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED, stale handoff): pre-dispatch status (researched) still restored"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED, stale handoff): expected persisted_status=researched, got: $LAST_STDOUT ($LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (QUOTA_EXHAUSTED, fresh handoff negative), candidate #1103: a FRESH handoff at the
# EXPECTED dispatch_seq, with --quota-exhausted true also set, must still take the
# handoff-present (trusted) path -- the widening at the quota/context-exhaustion arm must not
# swallow a legitimate handoff read. The quota arm itself (nested under the now-widened
# `[ ! -f ] || [ handoff_stale = true ]` gate) must simply not fire at all.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (QUOTA_EXHAUSTED, fresh handoff negative): a fresh handoff at the expected dispatch_seq is still trusted"
setup_sandbox
mkdir -p "$WORKDIR/specs/1103_candidate/summaries"
echo x > "$WORKDIR/specs/1103_candidate/summaries/01_x-summary.md"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1103, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #1103 -- fresh handoff with quota-exhausted also set", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/1103_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 7, "detected_defects": [], "infra_failures": 0}
EOF
# window_start predates the handoff's own write (now), so its mtime is in-window -- fresh, not
# stale. (Unlike the future_window idiom used elsewhere in this file to deliberately manufacture
# a stale-by-mtime handoff, this fixture needs the OPPOSITE: a genuinely fresh handoff.)
window_start=$(( $(now_ts) - 5 ))
cat > "$WORKDIR/specs/1103_candidate/.orchestrator-handoff.json" <<EOF
{"status":"implemented","dispatch_seq":7,"phases_completed":3,"phases_total":3,"artifacts":[{"type":"summary","path":"specs/1103_candidate/summaries/01_x-summary.md","summary":"y"}]}
EOF
run_sut specs/1103_candidate --session sess_1103 --phase implement --task-type general \
  --agent general-implementation-agent --loop-guard-file specs/1103_candidate/.orchestrator-loop-guard \
  --dispatch-seq 7 --dispatch-start-ts "$window_start" --quota-exhausted true \
  --quota-reset-hint "2026-12-08T00:00:00Z" --quota-model "opus" --quota-alternatives "sonnet,haiku" 1103

if [ "$(jqf '.status')" = "implemented" ] && [ "$(jqf '.phases_completed')" = "3" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED, fresh handoff negative): the fresh, correctly-sequenced handoff is honored (implemented, 3/3), not swallowed by the widened quota gate"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED, fresh handoff negative): expected status=implemented phases_completed=3 from the trusted handoff, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if [ "$(jqf '.infra_exempt_cycle')" = "false" ] || [ "$(jqf '.infra_exempt_cycle')" = "null" ]; then
  common_test_pass "fixture (QUOTA_EXHAUSTED, fresh handoff negative): infra_exempt_cycle not set -- the quota arm never fired"
else
  common_test_fail "fixture (QUOTA_EXHAUSTED, fresh handoff negative): expected infra_exempt_cycle unset/false, got: $LAST_STDOUT"
fi
if echo "$LAST_STDERR" | grep -q "usage-limit/quota wall"; then
  common_test_fail "fixture (QUOTA_EXHAUSTED, fresh handoff negative): did not expect the quota classification notice, got: $LAST_STDERR"
else
  common_test_pass "fixture (QUOTA_EXHAUSTED, fresh handoff negative): no quota classification notice -- the handoff-present path was taken instead"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Characterization: the Move-3 bookkeeping fold-in and routing block, folded into this script
# from skill-orchestrate/SKILL.md's former Move 3 inline bash (watchdog-alert/idle-notice
# fold-in, pending_ask_user accumulation, the infra-failure charge against max_infra_failures,
# and the stall/strand re-prompt routing). These assertions were written and observed PASSING
# against the inline bash's behavior before the move, and pass unchanged after it -- their
# purpose is to pin the post-move behavior so a future edit cannot silently narrow or widen it.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Move-3 bookkeeping (1): an ask_user verdict appends {task, decision} to pending_ask_user"
setup_sandbox
mkdir -p "$WORKDIR/specs/1150_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1150, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #1150", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1150.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "failed_tasks": [], "pending_ask_user": [], "dispatch_seq": {"1150": 1}, "dispatch_start_ts": {}}
EOF
cat > "$WORKDIR/specs/1150_candidate/.return-meta.json" <<'EOF'
{"status":"blocked","dispatch_seq":1,"blockers":[{"target":"a choice only the operator can make","verbatim_goal":"pick a disposition","why_it_failed":"two defensible routes, no local tie-breaker"}],"user_decision":{"question":"Route A or route B?","options":["A","B"]}}
EOF
run_sut specs/1150_candidate --session sess_1150 --phase implement --task-type general \
  --agent general-implementation-agent --dispatch-seq 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" 1150

mv3_mt_1150="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1150.json"
if jq -e '.pending_ask_user | any(.task == 1150 and .decision.question == "Route A or route B?")' "$mv3_mt_1150" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (1): pending_ask_user accumulated {task, decision} for the ask_user verdict"
else
  common_test_fail "Move-3 bookkeeping (1): pending_ask_user missing the expected entry: $(jq -c '.pending_ask_user' "$mv3_mt_1150")"
fi

common_test_info "Move-3 bookkeeping (2): a defer+infra_exempt_cycle verdict charges failed_tasks only at/above the threshold"
setup_sandbox
mkdir -p "$WORKDIR/specs/1151_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1151, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #1151", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1151.json" <<'EOF'
{"detected_defects": [], "infra_failures": {"1151": 2}, "failed_tasks": [], "dispatch_seq": {"1151": 1}, "dispatch_start_ts": {}}
EOF
run_sut specs/1151_candidate 1151 --session sess_1151 --phase implement --task-type general \
  --agent general-implementation-agent --cycle-count 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" \
  --quota-exhausted true --quota-reset-hint "2026-12-08T00:00:00Z" --quota-model opus --quota-alternatives sonnet

mv3_mt_1151="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1151.json"
if [ "$(jqf '.infra_exempt_cycle')" = "true" ]; then
  common_test_pass "Move-3 bookkeeping (2): fixture reaches infra_exempt_cycle=true (precondition for the threshold charge)"
else
  common_test_fail "Move-3 bookkeeping (2): expected infra_exempt_cycle=true, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if jq -e '(.infra_failures["1151"] // 0) == 3' "$mv3_mt_1151" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (2): infra_failures[1151] incremented to 3 before the threshold charge reads it"
else
  common_test_fail "Move-3 bookkeeping (2): expected infra_failures[1151]==3, got: $(jq -c '.infra_failures' "$mv3_mt_1151")"
fi
if jq -e '.failed_tasks | index(1151)' "$mv3_mt_1151" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (2): at the default threshold (3), infra_failures>=3 charges failed_tasks"
else
  common_test_fail "Move-3 bookkeeping (2): expected 1151 charged into failed_tasks at infra_failures==3, got: $(jq -c '.failed_tasks' "$mv3_mt_1151")"
fi
# Durable charge-site write (docs/architecture/task-status-model.md): the MAX_INFRA_FAILURES
# cap additionally writes status=blocked + a structured cause to specs/state.json, through the
# sanctioned writer -- not only into the session-ephemeral failed_tasks[] array above.
if jq -e '.active_projects[] | select(.project_number == 1151) | .status == "blocked" and .blocked_cause.kind == "max_infra_failures" and (.blocked_cause.detail | length > 0)' \
    "$WORKDIR/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (2): the MAX_INFRA_FAILURES cap durably writes status=blocked with blocked_cause.kind=max_infra_failures"
else
  common_test_fail "Move-3 bookkeeping (2): expected a durable blocked_cause.kind=max_infra_failures write, got: $(jq -c '.active_projects[] | select(.project_number == 1151)' "$WORKDIR/specs/state.json")"
fi

common_test_info "Move-3 bookkeeping (2b): below the threshold, the same arm does NOT charge failed_tasks"
setup_sandbox
mkdir -p "$WORKDIR/specs/1152_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1152, "project_name": "candidate", "task_type": "general", "status": "implementing", "description": "candidate #1152", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1152.json" <<'EOF'
{"detected_defects": [], "infra_failures": {"1152": 0}, "failed_tasks": [], "dispatch_seq": {"1152": 1}, "dispatch_start_ts": {}}
EOF
run_sut specs/1152_candidate 1152 --session sess_1152 --phase implement --task-type general \
  --agent general-implementation-agent --cycle-count 1 --dispatch-start-ts "$(( $(now_ts) - 5 ))" \
  --quota-exhausted true --quota-reset-hint "2026-12-08T00:00:00Z" --quota-model opus --quota-alternatives sonnet

mv3_mt_1152="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1152.json"
if jq -e '(.infra_failures["1152"] // 0) == 1' "$mv3_mt_1152" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (2b): infra_failures[1152] incremented to 1"
else
  common_test_fail "Move-3 bookkeeping (2b): expected infra_failures[1152]==1, got: $(jq -c '.infra_failures' "$mv3_mt_1152")"
fi
if jq -e '(.failed_tasks // []) | index(1152) | not' "$mv3_mt_1152" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (2b): below the threshold (1 < 3), failed_tasks is NOT charged"
else
  common_test_fail "Move-3 bookkeeping (2b): 1152 was charged into failed_tasks below the threshold: $(jq -c '.failed_tasks' "$mv3_mt_1152")"
fi
if jq -e '.active_projects[] | select(.project_number == 1152) | has("blocked_cause") | not' \
    "$WORKDIR/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (2b): below the threshold, no durable blocked_cause write occurs either"
else
  common_test_fail "Move-3 bookkeeping (2b): unexpected durable blocked_cause write below the threshold: $(jq -c '.active_projects[] | select(.project_number == 1152)' "$WORKDIR/specs/state.json")"
fi

common_test_info "Move-3 bookkeeping (3): a fresh failed+stall signal queues a re-prompt and is NOT charged into failed_tasks"
setup_sandbox
mkdir -p "$WORKDIR/specs/1153_candidate/plans"
write_state <<'EOF'
{"active_projects":[{"project_number":1153,"title":"stall probe","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1153.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "pending_stall_reprompt": [], "stall_ledger": [], "failed_tasks": [], "stall_reprompted": [], "dispatch_start_ts": {}}
EOF
stall_ts_1153="$(now_ts)"
sleep 1
echo "phase 1 work" > "$WORKDIR/specs/1153_candidate/plans/01_p.md"
# task-ref-ok:begin category 6-adjacent: the commit subject below is synthetic fixture data
# asserting commit-attribution-lib.sh's own message-key convention match on a real-shaped
# subject -- never a citation of this repo's own ephemeral task tracker. 1153 is the fixture's
# arbitrary candidate number and carries no relationship to any real specs/{NNN}_{SLUG}/ task.
( cd "$WORKDIR" && git add specs/1153_candidate >/dev/null 2>&1 \
    && git commit -q -m "task 1153 phase 1: work landed, wrap-up abandoned" >/dev/null 2>&1 )
# task-ref-ok:end
run_sut "specs/1153_candidate" 1153 --session sess_1153 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --dispatch-seq 1 --dispatch-start-ts "$stall_ts_1153"

mv3_mt_1153="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1153.json"
if [ "$(jqf '.stall_suspected')" = "true" ] && [ "$(jqf '.verdict')" = "failed" ]; then
  common_test_pass "Move-3 bookkeeping (3): fixture reaches verdict=failed with stall_suspected=true (precondition)"
else
  common_test_fail "Move-3 bookkeeping (3): expected verdict=failed stall_suspected=true, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if jq -e '.pending_stall_reprompt | any(.task == 1153 and .dispatch_seq == 1 and .signal == "stall")' "$mv3_mt_1153" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (3): a fresh stall signal lands in pending_stall_reprompt[] with signal='stall'"
else
  common_test_fail "Move-3 bookkeeping (3): expected a pending_stall_reprompt entry, got: $(jq -c '.pending_stall_reprompt' "$mv3_mt_1153")"
fi
if jq -e '.stall_ledger | any(.task == 1153)' "$mv3_mt_1153" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (3): stall_ledger also accumulates the same entry"
else
  common_test_fail "Move-3 bookkeeping (3): stall_ledger missing the entry: $(jq -c '.stall_ledger' "$mv3_mt_1153")"
fi
if jq -e '(.failed_tasks // []) | index(1153) | not' "$mv3_mt_1153" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (3): the fresh stall signal is NOT charged into failed_tasks"
else
  common_test_fail "Move-3 bookkeeping (3): 1153 was charged into failed_tasks despite a fresh re-promptable stall: $(jq -c '.failed_tasks' "$mv3_mt_1153")"
fi
if echo "$LAST_STDERR" | grep -q "STALL SUSPECTED (dispatch_seq=1)"; then
  common_test_pass "Move-3 bookkeeping (3): the STALL SUSPECTED stderr line is preserved verbatim"
else
  common_test_fail "Move-3 bookkeeping (3): expected STALL SUSPECTED stderr line, got: $LAST_STDERR"
fi
if jq -e '.active_projects[] | select(.project_number == 1153) | has("blocked_cause") | not' \
    "$WORKDIR/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (3): a queued re-prompt also writes no durable blocked_cause (mirrors the ephemeral non-charge)"
else
  common_test_fail "Move-3 bookkeeping (3): unexpected durable blocked_cause write for a queued re-prompt: $(jq -c '.active_projects[] | select(.project_number == 1153)' "$WORKDIR/specs/state.json")"
fi

common_test_info "Move-3 bookkeeping (4): the SAME signal already spent at this dispatch_seq (stall_reprompted) charges failed_tasks instead"
setup_sandbox
mkdir -p "$WORKDIR/specs/1154_candidate/plans"
write_state <<'EOF'
{"active_projects":[{"project_number":1154,"title":"stall probe spent","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1154.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "pending_stall_reprompt": [], "stall_ledger": [], "failed_tasks": [], "stall_reprompted": [{"task":1154,"dispatch_seq":1}], "dispatch_start_ts": {}}
EOF
stall_ts_1154="$(now_ts)"
sleep 1
echo "phase 1 work" > "$WORKDIR/specs/1154_candidate/plans/01_p.md"
# task-ref-ok:begin category 6-adjacent: the commit subject below is synthetic fixture data
# asserting commit-attribution-lib.sh's own message-key convention match on a real-shaped
# subject -- never a citation of this repo's own ephemeral task tracker. 1154 is the fixture's
# arbitrary candidate number and carries no relationship to any real specs/{NNN}_{SLUG}/ task.
( cd "$WORKDIR" && git add specs/1154_candidate >/dev/null 2>&1 \
    && git commit -q -m "task 1154 phase 1: work landed, wrap-up abandoned" >/dev/null 2>&1 )
# task-ref-ok:end
run_sut "specs/1154_candidate" 1154 --session sess_1154 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --dispatch-seq 1 --dispatch-start-ts "$stall_ts_1154"

mv3_mt_1154="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1154.json"
if jq -e '.failed_tasks | index(1154)' "$mv3_mt_1154" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (4): a stall signal already spent at this dispatch_seq charges failed_tasks instead of re-queuing"
else
  common_test_fail "Move-3 bookkeeping (4): expected 1154 charged into failed_tasks, got: $(jq -c '.failed_tasks' "$mv3_mt_1154")"
fi
if jq -e '.pending_stall_reprompt | length == 0' "$mv3_mt_1154" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (4): no new pending_stall_reprompt entry is queued for an already-spent re-prompt"
else
  common_test_fail "Move-3 bookkeeping (4): unexpected pending_stall_reprompt entry: $(jq -c '.pending_stall_reprompt' "$mv3_mt_1154")"
fi
# Durable charge-site write: a generic failed verdict (not off-schema, no reprompt queued since
# this signal was already spent) additionally writes status=blocked + a structured cause
# (kind=failed) to specs/state.json.
if jq -e '.active_projects[] | select(.project_number == 1154) | .status == "blocked" and .blocked_cause.kind == "failed" and (.blocked_cause.detail | length > 0)' \
    "$WORKDIR/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (4): the generic failed-verdict charge durably writes status=blocked with blocked_cause.kind=failed"
else
  common_test_fail "Move-3 bookkeeping (4): expected a durable blocked_cause.kind=failed write, got: $(jq -c '.active_projects[] | select(.project_number == 1154)' "$WORKDIR/specs/state.json")"
fi

common_test_info "Move-3 bookkeeping (5): a watchdog-alert 'stranded' row folds into routing (signal='strand') without rewriting the JSON output's own stranded_suspected field"
setup_sandbox
mkdir -p "$WORKDIR/specs/1155_candidate"
write_state <<'EOF'
{"active_projects":[{"project_number":1155,"title":"alert fold probe","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1155.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "pending_stall_reprompt": [], "stall_ledger": [], "failed_tasks": [], "stall_reprompted": [], "dispatch_start_ts": {}}
EOF
echo '{"task":1155,"dispatch_seq":1,"verdict":"stranded"}' > "$WORKDIR/specs/.orchestration/alert-1155.jsonl"
sleep 1
dead_ts_1155="$(now_ts)"
run_sut "specs/1155_candidate" 1155 --session sess_1155 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --dispatch-seq 1 --dispatch-start-ts "$dead_ts_1155" \
  --alert-file "$WORKDIR/specs/.orchestration/alert-1155.jsonl"

mv3_mt_1155="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1155.json"
if [ "$(jqf '.stranded_suspected')" = "false" ]; then
  common_test_pass "Move-3 bookkeeping (5): the returned JSON's own stranded_suspected field stays the strand-probe-only value (unfolded)"
else
  common_test_fail "Move-3 bookkeeping (5): expected the JSON stranded_suspected to stay false (unfolded), got: $LAST_STDOUT"
fi
if jq -e '.pending_stall_reprompt | any(.task == 1155 and .signal == "strand")' "$mv3_mt_1155" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (5): the watchdog alert's 'stranded' verdict routes a re-prompt with signal='strand'"
else
  common_test_fail "Move-3 bookkeeping (5): expected a pending_stall_reprompt entry with signal=strand, got: $(jq -c '.pending_stall_reprompt' "$mv3_mt_1155")"
fi

common_test_info "Move-3 bookkeeping (6): a watchdog-alert 'outer_bound_reached' row feeds extra_signals and routes signal='outer_bound'"
setup_sandbox
mkdir -p "$WORKDIR/specs/1156_candidate"
write_state <<'EOF'
{"active_projects":[{"project_number":1156,"title":"alert fold probe 2","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1156.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "pending_stall_reprompt": [], "stall_ledger": [], "failed_tasks": [], "stall_reprompted": [], "dispatch_start_ts": {}}
EOF
echo '{"task":1156,"dispatch_seq":1,"verdict":"outer_bound_reached"}' > "$WORKDIR/specs/.orchestration/alert-1156.jsonl"
sleep 1
dead_ts_1156="$(now_ts)"
run_sut "specs/1156_candidate" 1156 --session sess_1156 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --dispatch-seq 1 --dispatch-start-ts "$dead_ts_1156" \
  --alert-file "$WORKDIR/specs/.orchestration/alert-1156.jsonl"

mv3_mt_1156="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1156.json"
if jq -e '.pending_stall_reprompt | any(.task == 1156 and .signal == "outer_bound")' "$mv3_mt_1156" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (6): the watchdog alert's 'outer_bound_reached' verdict routes a re-prompt with signal='outer_bound'"
else
  common_test_fail "Move-3 bookkeeping (6): expected a pending_stall_reprompt entry with signal=outer_bound, got: $(jq -c '.pending_stall_reprompt' "$mv3_mt_1156")"
fi

common_test_info "Move-3 bookkeeping (7): an idle_notice_observed[task]==dispatch_seq match feeds extra_signals and routes signal='idle_notice'"
setup_sandbox
mkdir -p "$WORKDIR/specs/1157_candidate"
write_state <<'EOF'
{"active_projects":[{"project_number":1157,"title":"idle notice probe","status":"implementing","task_type":"meta","next_artifact_number":1}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1157.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "pending_stall_reprompt": [], "stall_ledger": [], "failed_tasks": [], "stall_reprompted": [], "dispatch_start_ts": {}, "idle_notice_observed": {"1157": 9}}
EOF
sleep 1
dead_ts_1157="$(now_ts)"
run_sut "specs/1157_candidate" 1157 --session sess_1157 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --dispatch-seq 9 --dispatch-start-ts "$dead_ts_1157"

mv3_mt_1157="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1157.json"
if jq -e '.pending_stall_reprompt | any(.task == 1157 and .dispatch_seq == 9 and .signal == "idle_notice")' "$mv3_mt_1157" >/dev/null 2>&1; then
  common_test_pass "Move-3 bookkeeping (7): a matching idle_notice_observed[task]==dispatch_seq routes a re-prompt with signal='idle_notice'"
else
  common_test_fail "Move-3 bookkeeping (7): expected a pending_stall_reprompt entry with signal=idle_notice, got: $(jq -c '.pending_stall_reprompt' "$mv3_mt_1157")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (CONTEXT_EXHAUSTED), candidate #1160: --context-exhausted true -- no RECOVERY_DECLINED/
# HANDOFF_STALE_OR_ABSENT defect (structural bypass, modeled on the QUOTA_EXHAUSTED arm's own
# sibling-position precedent), no pre-dispatch status restore, no quota_halt, no run halt
# (infra_exempt_cycle stays false -- charged as a genuine work cycle, per this task's own
# disposition decision), `context_exhaustion` folded into the queued pending_stall_reprompt[]
# entry's `signal`, and that entry additionally carries phases_completed/phases_total corroborated
# from the plan's own phase headings (2 of 3 closed) -- this is what lets Move 4 compose a remedy
# naming the open phase mechanically instead of leaving the narrowing to the lead's judgment.
# No handoff, no .return-meta.json, no commit (isolates this signal from stall_suspected, which
# is already pinned by fixture 1153/1200 above).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (CONTEXT_EXHAUSTED): context-exhausted dispatch -- no defect, not infra-exempt, signal+phase-counts queued"
setup_sandbox
mkdir -p "$WORKDIR/specs/1160_candidate/plans"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1160, "project_name": "candidate", "task_type": "meta", "status": "implementing", "description": "candidate #1160 -- context-exhausted dispatch", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
cat > "$WORKDIR/specs/1160_candidate/plans/01_p.md" <<'EOF'
# Plan
### Phase 1: First [COMPLETED]
### Phase 2: Second [COMPLETED]
### Phase 3: Third [NOT STARTED]
EOF
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1160.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "pending_stall_reprompt": [], "stall_ledger": [], "failed_tasks": [], "stall_reprompted": [], "dispatch_start_ts": {}}
EOF
window_start_1160="$(now_ts)"
run_sut "specs/1160_candidate" 1160 --session sess_1160 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --dispatch-seq 1 --dispatch-start-ts "$window_start_1160" --context-exhausted true

if [ "$(jqf '.verdict')" = "failed" ] && [ "$(jqf '.infra_exempt_cycle')" = "false" ]; then
  common_test_pass "fixture (CONTEXT_EXHAUSTED): verdict=failed, infra_exempt_cycle=false (charged as a genuine work cycle, never infra-exempt)"
else
  common_test_fail "fixture (CONTEXT_EXHAUSTED): expected verdict=failed infra_exempt_cycle=false, got: $LAST_STDOUT ($LAST_STDERR)"
fi
if jq -e '.quota_halt == null' <<<"$LAST_STDOUT" >/dev/null 2>&1; then
  common_test_pass "fixture (CONTEXT_EXHAUSTED): quota_halt stays null (no run halt)"
else
  common_test_fail "fixture (CONTEXT_EXHAUSTED): expected quota_halt=null, got: $LAST_STDOUT"
fi
mv3_mt_1160="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1160.json"
ce_defect_count=$(jq '.detected_defects | length' "$mv3_mt_1160" 2>/dev/null)
if [ "$ce_defect_count" = "0" ]; then
  common_test_pass "fixture (CONTEXT_EXHAUSTED): zero detected_defects rows recorded (no RECOVERY_DECLINED, no HANDOFF_STALE_OR_ABSENT)"
else
  common_test_fail "fixture (CONTEXT_EXHAUSTED): expected 0 detected_defects, got $ce_defect_count: $(jq -c '.detected_defects' "$mv3_mt_1160")"
fi
new_status_1160=$(jq -r --argjson n 1160 '.active_projects[] | select(.project_number == $n) | .status' "$WORKDIR/specs/state.json")
if [ "$new_status_1160" = "implementing" ]; then
  common_test_pass "fixture (CONTEXT_EXHAUSTED): status NOT restored -- stays at its pre-dispatch value (the committed work is real)"
else
  common_test_fail "fixture (CONTEXT_EXHAUSTED): expected status to remain implementing (no restore), got: $new_status_1160"
fi
if jq -e '.pending_stall_reprompt | any(.task == 1160 and .dispatch_seq == 1 and (.signal | contains("context_exhaustion")) and .phases_completed == 2 and .phases_total == 3)' "$mv3_mt_1160" >/dev/null 2>&1; then
  common_test_pass "fixture (CONTEXT_EXHAUSTED): a pending_stall_reprompt entry carries signal~context_exhaustion and phases_completed=2 phases_total=3 (corroborated from plan headings)"
else
  common_test_fail "fixture (CONTEXT_EXHAUSTED): expected a matching pending_stall_reprompt entry, got: $(jq -c '.pending_stall_reprompt' "$mv3_mt_1160")"
fi
if jq -e '(.failed_tasks // []) | index(1160) | not' "$mv3_mt_1160" >/dev/null 2>&1; then
  common_test_pass "fixture (CONTEXT_EXHAUSTED): not charged into failed_tasks (the re-prompt relay owns it instead)"
else
  common_test_fail "fixture (CONTEXT_EXHAUSTED): 1160 was charged into failed_tasks despite a fresh re-promptable signal: $(jq -c '.failed_tasks' "$mv3_mt_1160")"
fi
if echo "$LAST_STDERR" | grep -q "ran out of context mid-phase"; then
  common_test_pass "fixture (CONTEXT_EXHAUSTED): stderr carries the context-exhaustion classification notice"
else
  common_test_fail "fixture (CONTEXT_EXHAUSTED): expected a context-exhaustion notice on stderr, got: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixture (CONTEXT_EXHAUSTED default-false), candidate #1161: byte-identical setup to #1160 except
# --context-exhausted is OMITTED (defaults false) -- today's HANDOFF_STALE_OR_ABSENT behaviour
# must stay unchanged: the new arm is additive, never a widened bypass of the existing `*`
# catch-all, and no context_exhaustion signal is ever folded in without the flag.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Fixture (CONTEXT_EXHAUSTED default-false): omitting --context-exhausted leaves HANDOFF_STALE_OR_ABSENT behaviour unchanged"
setup_sandbox
mkdir -p "$WORKDIR/specs/1161_candidate/plans"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1161, "project_name": "candidate", "task_type": "meta", "status": "implementing", "description": "candidate #1161 -- default-false regression pin", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
cat > "$WORKDIR/specs/1161_candidate/plans/01_p.md" <<'EOF'
# Plan
### Phase 1: First [COMPLETED]
### Phase 2: Second [COMPLETED]
### Phase 3: Third [NOT STARTED]
EOF
commit_fixture
cat > "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1161.json" <<'EOF'
{"detected_defects": [], "infra_failures": {}, "pending_stall_reprompt": [], "stall_ledger": [], "failed_tasks": [], "stall_reprompted": [], "dispatch_start_ts": {}}
EOF
window_start_1161="$(now_ts)"
run_sut "specs/1161_candidate" 1161 --session sess_1161 --phase implement \
  --task-type meta --agent general-implementation-agent --cycle-count 1 \
  --dispatch-seq 1 --dispatch-start-ts "$window_start_1161"

mv3_mt_1161="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-sess_1161.json"
drf_ce_defect_count=$(jq -r '.detected_defects | map(select(.defect_class == "HANDOFF_STALE_OR_ABSENT")) | length' "$mv3_mt_1161" 2>/dev/null)
if [ "$drf_ce_defect_count" = "1" ]; then
  common_test_pass "fixture (CONTEXT_EXHAUSTED default-false): unchanged HANDOFF_STALE_OR_ABSENT behaviour -- exactly one row recorded"
else
  common_test_fail "fixture (CONTEXT_EXHAUSTED default-false): expected exactly one HANDOFF_STALE_OR_ABSENT row, got $drf_ce_defect_count"
fi
if jq -e '.pending_stall_reprompt | any(.signal | contains("context_exhaustion")) | not' "$mv3_mt_1161" >/dev/null 2>&1; then
  common_test_pass "fixture (CONTEXT_EXHAUSTED default-false): no context_exhaustion signal is folded in without the flag"
else
  common_test_fail "fixture (CONTEXT_EXHAUSTED default-false): unexpected context_exhaustion signal, got: $(jq -c '.pending_stall_reprompt' "$mv3_mt_1161")"
fi
if jq -e '.failed_tasks | index(1161)' "$mv3_mt_1161" >/dev/null 2>&1; then
  common_test_pass "fixture (CONTEXT_EXHAUSTED default-false): with no signal fired at all, 1161 is charged into failed_tasks as before (non-vacuous: no pending_stall_reprompt entry exists either)"
else
  common_test_fail "fixture (CONTEXT_EXHAUSTED default-false): expected 1161 charged into failed_tasks, got: $(jq -c '.failed_tasks' "$mv3_mt_1161")"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Fixtures (Open offload runs): _record_open_offload_runs, called at the quota-dead
# classification site, appends to `.open_offload_runs` -- advisory only (D5), never a verdict
# input. lib/offload-run-probe-lib.sh and the REAL solver-offload-runstate-lib.sh are copied
# into the sandbox ONLY for these fixtures (same-directory candidate, mirroring the deployed
# tree's own flat lib/ layout) -- every other fixture in this suite never has this library
# present, which is itself fixture (c) below's "probe absent" case made structural rather than
# incidental.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
install_offload_probe_pf() {
  cp "$OFFLOAD_PROBE_LIB_SRC" "$WORKDIR/.claude/scripts/lib/offload-run-probe-lib.sh"
  cp "$REAL_RUNSTATE_LIB" "$WORKDIR/.claude/scripts/lib/solver-offload-runstate-lib.sh"
}
open_offload_fixture_run_pf() {
  local run_id="$1" owner="$2"
  (
    export XDG_STATE_HOME="$OFFLOAD_STATE_HOME_PF"
    export SOLVER_OFFLOAD_OWNER="$owner"
    unset CLAUDE_CODE_SESSION_ID
    # shellcheck disable=SC1090
    source "$REAL_RUNSTATE_LIB"
    runstate_open "$run_id" "lbl-$run_id" "hetzner" "cpx11" "hel1" "/tmp/x" "Target" >/dev/null
  )
}

if [ -n "$REAL_RUNSTATE_LIB" ]; then
  # --- Fixture (a): an owned open run at a quota death -> exactly one open_offload_runs entry
  # with a non-empty takeover_command, and verdict/infra_exempt_cycle/status are UNAFFECTED
  # (identical to fixture (QUOTA_EXHAUSTED) #1100's own behavior) -------------------------------
  common_test_info "Fixture (Open offload runs, a): an owned open run at a quota death appends exactly one entry"
  setup_sandbox
  install_offload_probe_pf
  OFFLOAD_STATE_HOME_PF="$WORKDIR/state-offload-1104"
  mkdir -p "$OFFLOAD_STATE_HOME_PF"
  open_offload_fixture_run_pf "run-1104" "owner-sess-1104"
  mkdir -p "$WORKDIR/specs/1104_candidate"
  write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1104, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #1104 -- quota-exhausted dispatch with an owned open offload run", "dependencies": [], "file_scope": []}]}
EOF
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  commit_fixture
  cat > "$WORKDIR/specs/1104_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0,
 "pending_dispatch": {"seq": 1, "phase": "plan", "forced": false, "prior_status": "researched",
                       "prior_last_updated": "2026-12-01T00:00:00Z", "prior_session_id": "sess_prior"}}
EOF
  window_start=$(now_ts)
  cat > "$WORKDIR/specs/1104_candidate/.return-meta.json" <<EOF
{"status": "in_progress", "dispatch_seq": 1}
EOF
  export XDG_STATE_HOME="$OFFLOAD_STATE_HOME_PF"
  export SOLVER_OFFLOAD_OWNER="owner-sess-1104"
  run_sut specs/1104_candidate --session sess_1104 --phase plan --task-type meta \
    --agent planner-agent --loop-guard-file specs/1104_candidate/.orchestrator-loop-guard \
    --dispatch-seq 1 --dispatch-start-ts "$window_start" --quota-exhausted true \
    --quota-reset-hint "2026-12-08T00:00:00Z" --quota-model "opus" --quota-alternatives "sonnet,haiku" 1104
  unset XDG_STATE_HOME SOLVER_OFFLOAD_OWNER
  oor_count_a="$(jq '.open_offload_runs | length' "$WORKDIR/specs/1104_candidate/.orchestrator-loop-guard" 2>/dev/null)"
  if [ "$oor_count_a" = "1" ]; then
    common_test_pass "fixture (Open offload runs, a): exactly one open_offload_runs entry appended"
  else
    common_test_fail "fixture (Open offload runs, a): expected exactly 1 entry, got $oor_count_a: $(jq -c '.open_offload_runs' "$WORKDIR/specs/1104_candidate/.orchestrator-loop-guard")"
  fi
  oor_takeover_a="$(jq -r '.open_offload_runs[0].takeover_command // ""' "$WORKDIR/specs/1104_candidate/.orchestrator-loop-guard" 2>/dev/null)"
  if [ -n "$oor_takeover_a" ]; then
    common_test_pass "fixture (Open offload runs, a): the appended entry carries a non-empty takeover_command ($oor_takeover_a)"
  else
    common_test_fail "fixture (Open offload runs, a): expected a non-empty takeover_command"
  fi
  if [ "$(jqf '.infra_exempt_cycle')" = "true" ]; then
    common_test_pass "fixture (Open offload runs, a): infra_exempt_cycle=true, unaffected by the append"
  else
    common_test_fail "fixture (Open offload runs, a): expected infra_exempt_cycle=true unaffected, got: $LAST_STDOUT"
  fi
  if [ "$(jqf '.persisted_status')" = "researched" ]; then
    common_test_pass "fixture (Open offload runs, a): pre-dispatch status (researched) still restored, unaffected by the append"
  else
    common_test_fail "fixture (Open offload runs, a): expected persisted_status=researched unaffected, got: $LAST_STDOUT"
  fi
  (
    export XDG_STATE_HOME="$OFFLOAD_STATE_HOME_PF"
    export SOLVER_OFFLOAD_OWNER="owner-sess-1104"
    unset CLAUDE_CODE_SESSION_ID
    # shellcheck disable=SC1090
    source "$REAL_RUNSTATE_LIB"
    runstate_close "run-1104" "destroyed" >/dev/null 2>&1 || true
  )

  # --- Fixture (b): no open run owned -> open_offload_runs appends nothing -----------------
  common_test_info "Fixture (Open offload runs, b): no owned open run -- nothing appended"
  setup_sandbox
  install_offload_probe_pf
  OFFLOAD_STATE_HOME_PF="$WORKDIR/state-offload-1105"
  mkdir -p "$OFFLOAD_STATE_HOME_PF"
  mkdir -p "$WORKDIR/specs/1105_candidate"
  write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1105, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #1105 -- quota-exhausted dispatch with no open offload run", "dependencies": [], "file_scope": []}]}
EOF
  echo "## Tasks" > "$WORKDIR/specs/TODO.md"
  commit_fixture
  cat > "$WORKDIR/specs/1105_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0}
EOF
  window_start=$(now_ts)
  cat > "$WORKDIR/specs/1105_candidate/.return-meta.json" <<EOF
{"status": "in_progress", "dispatch_seq": 1}
EOF
  export XDG_STATE_HOME="$OFFLOAD_STATE_HOME_PF"
  export SOLVER_OFFLOAD_OWNER="owner-sess-1105"
  run_sut specs/1105_candidate --session sess_1105 --phase plan --task-type meta \
    --agent planner-agent --loop-guard-file specs/1105_candidate/.orchestrator-loop-guard \
    --dispatch-seq 1 --dispatch-start-ts "$window_start" --quota-exhausted true 1105
  unset XDG_STATE_HOME SOLVER_OFFLOAD_OWNER
  oor_count_b="$(jq -r '.open_offload_runs // [] | length' "$WORKDIR/specs/1105_candidate/.orchestrator-loop-guard" 2>/dev/null)"
  if [ "$oor_count_b" = "0" ]; then
    common_test_pass "fixture (Open offload runs, b): no owned open run -- zero entries appended"
  else
    common_test_fail "fixture (Open offload runs, b): expected 0 entries, got $oor_count_b"
  fi
else
  common_test_info "Fixtures (Open offload runs, a/b) skipped: could not resolve a real solver-offload-runstate-lib.sh fixture"
fi

# --- Fixture (c): the probe library is absent entirely -> appends nothing, changes no other
# field (byte-comparable to fixture (QUOTA_EXHAUSTED) #1100's own known-good behavior) --------
common_test_info "Fixture (Open offload runs, c): probe library absent -- appends nothing, no other field changes"
setup_sandbox
mkdir -p "$WORKDIR/specs/1106_candidate"
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 1106, "project_name": "candidate", "task_type": "meta", "status": "planning", "description": "candidate #1106 -- quota-exhausted dispatch, probe library absent", "dependencies": [], "file_scope": []}]}
EOF
echo "## Tasks" > "$WORKDIR/specs/TODO.md"
commit_fixture
cat > "$WORKDIR/specs/1106_candidate/.orchestrator-loop-guard" <<'EOF'
{"dispatch_seq_counter": 1, "detected_defects": [], "infra_failures": 0,
 "pending_dispatch": {"seq": 1, "phase": "plan", "forced": false, "prior_status": "researched",
                       "prior_last_updated": "2026-12-01T00:00:00Z", "prior_session_id": "sess_prior"}}
EOF
window_start=$(now_ts)
cat > "$WORKDIR/specs/1106_candidate/.return-meta.json" <<EOF
{"status": "in_progress", "dispatch_seq": 1}
EOF
run_sut specs/1106_candidate --session sess_1106 --phase plan --task-type meta \
  --agent planner-agent --loop-guard-file specs/1106_candidate/.orchestrator-loop-guard \
  --dispatch-seq 1 --dispatch-start-ts "$window_start" --quota-exhausted true \
  --quota-reset-hint "2026-12-08T00:00:00Z" --quota-model "opus" --quota-alternatives "sonnet,haiku" 1106
oor_count_c="$(jq -r '.open_offload_runs // [] | length' "$WORKDIR/specs/1106_candidate/.orchestrator-loop-guard" 2>/dev/null)"
if [ "$oor_count_c" = "0" ]; then
  common_test_pass "fixture (Open offload runs, c): probe library absent -- zero entries appended"
else
  common_test_fail "fixture (Open offload runs, c): expected 0 entries with the probe library absent, got $oor_count_c"
fi
if [ "$(jqf '.infra_exempt_cycle')" = "true" ] && [ "$(jqf '.persisted_status')" = "researched" ]; then
  common_test_pass "fixture (Open offload runs, c): every other field (infra_exempt_cycle, persisted_status) unchanged from the probe-absent baseline"
else
  common_test_fail "fixture (Open offload runs, c): expected infra_exempt_cycle=true and persisted_status=researched unaffected, got: $LAST_STDOUT"
fi

# ─── scribe-pass pre-check call site (structural, source-level): postflight-scribe-pass.sh is
# called unguarded alongside the sapience-notes call, inside the SAME `postflight_rc -eq 0`
# conditional -- gating it on the completion branch, never the postflight_rc -ne 0 paths (exit
# 6 deploy-pending, exit 7 landing-refused, and every arm that never reaches that branch at
# all). A full behavioral simulation across every postflight_rc value is not added here, the
# same way the directly analogous run-task-observers.sh/sapience call sites have none either
# (see test-run-task-observers.sh for THAT script's own behavioral coverage) -- this is a
# structural proof that the call is correctly placed in the source, not a second copy of
# postflight-scribe-pass.sh's own behavioral suite (test-postflight-scribe-pass.sh covers that).
# ────────────────────────────────────────────────────────────────────────────────────────────────
scribe_pass_call_line="$(grep -n 'postflight-scribe-pass\.sh' "$SUT_SRC" | grep -v '^[0-9]*:[[:space:]]*#' | head -1 | cut -d: -f1)"
sapience_call_line="$(grep -n 'postflight-sapience-notes\.sh' "$SUT_SRC" | grep -v '^[0-9]*:[[:space:]]*#' | head -1 | cut -d: -f1)"
postflight_rc_eq0_line="$(grep -n 'if \[ "\$postflight_rc" -eq 0 \]; then' "$SUT_SRC" | head -1 | cut -d: -f1)"
# The next top-level `fi` after that `if` closes the guarded block -- approximate with the next
# blank-or-`fi`-only line at or past both call sites, which is safe here because this is the
# narrowest enclosing conditional either call site sits in (confirmed by both calls appearing
# strictly after it and strictly before the very next bare `fi` line in the live source).
next_fi_line="$(awk -v start="$postflight_rc_eq0_line" 'NR > start && $0 ~ /^[[:space:]]*fi[[:space:]]*$/ {print NR; exit}' "$SUT_SRC")"
if [ -n "$scribe_pass_call_line" ] && [ -n "$sapience_call_line" ] && [ -n "$postflight_rc_eq0_line" ] && \
   [ -n "$next_fi_line" ] && \
   [ "$scribe_pass_call_line" -gt "$postflight_rc_eq0_line" ] && [ "$scribe_pass_call_line" -lt "$next_fi_line" ] && \
   [ "$sapience_call_line" -gt "$postflight_rc_eq0_line" ] && [ "$sapience_call_line" -lt "$next_fi_line" ]; then
  common_test_pass "scribe-pass pre-check call site: postflight-scribe-pass.sh is called inside the same postflight_rc -eq 0 block as postflight-sapience-notes.sh"
else
  common_test_fail "scribe-pass pre-check call site: not found inside the postflight_rc -eq 0 block (scribe=$scribe_pass_call_line sapience=$sapience_call_line if=$postflight_rc_eq0_line fi=$next_fi_line)"
fi
if sed -n "${scribe_pass_call_line},$((scribe_pass_call_line + 4))p" "$SUT_SRC" | grep -q -- '--defect-store'; then
  common_test_pass "scribe-pass pre-check call site: forwards --defect-store so a same-invocation aux_dispatch[] row can still be emitted"
else
  common_test_fail "scribe-pass pre-check call site: does not forward --defect-store"
fi

# ─── Source-store invariants: unconditional, never skipped -- the whole point of each check is
# that it must run every time, so a check that could silently no-op would provide no guarantee.
# ────────────────────────────────────────────────────────────────────────────────────────────────
sut_src_checksum_after="$(sha256sum "$SUT_SRC" | awk '{print $1}')"
if [ "$sut_src_checksum_after" = "$SUT_SRC_CHECKSUM_BEFORE" ]; then
  common_test_pass "invariant: $SUT_SRC is byte-identical before and after this full run (the real source store was never written)"
else
  common_test_fail "invariant: $SUT_SRC changed during this run -- before=$SUT_SRC_CHECKSUM_BEFORE after=$sut_src_checksum_after"
fi
anchor_bak_residue="$(find "$CORE_DIR" -name "*.anchor-bak" 2>/dev/null)"
if [ -z "$anchor_bak_residue" ]; then
  common_test_pass "invariant: no *.anchor-bak file survives under $CORE_DIR"
else
  common_test_fail "invariant: *.anchor-bak residue found under $CORE_DIR: $anchor_bak_residue"
fi

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="

[ "$FAILED" -eq 0 ]

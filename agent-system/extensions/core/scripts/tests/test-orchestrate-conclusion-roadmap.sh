#!/usr/bin/env bash
# test-orchestrate-conclusion-roadmap.sh - Regression suite for orchestrate-conclusion-roadmap.sh,
# the single executable copy of /orchestrate's conclusion-stage roadmap-update step
# (context/contracts/conclusion-stage.md's Step 5), invoked unconditionally from Move 4's
# finalize sequence.
#
# Structural model: test-orchestrate-batch-gate.sh (set -uo pipefail, common_test_repo_root,
# common_test_resolve_subject/common_test_declare_subject source-store-first resolution,
# mktemp -d scratch root with a scratch specs/state.json and scratch git repo, pass/fail
# counters, exit 0/1/2) and test-roadmap-generation.sh (the classic-layout ROADMAP.md fixture
# shape, isolation discipline).
#
# ISOLATION CONTRACT: every case builds a fresh scratch project root under mktemp -d with its
# own <scratch>/.claude/scripts/{orchestrate-conclusion-roadmap.sh,roadmap-integration.sh,
# generate-task-order.sh,deploy-root-guard.sh,events-append.sh,issue-record.sh,
# git-commit-scoped.sh,lint/lint-roadmap-batch-proposals.sh,lib/{common.sh,task-lookup-lib.sh,
# runtime-file-patterns.sh,roadmap-preflight-lib.sh,status-vocabulary.sh,roadmap-entries-lib.sh,
# file-scope-overlap.sh,milestone-maturity-lib.sh,task-classification-lib.sh,
# task-readiness-lib.sh}} and a real
# <scratch>/.git repo. The suite never reads or writes the real specs/ROADMAP.md,
# specs/events.jsonl, or specs/state.json -- a checksum guard at the end confirms all three are
# byte-identical to how this suite found them.
#
# task-ref-ok:begin inline, category 3: command-usage examples -- fixture project numbers
# (901-910, and 920-981 for the previous-work record case group) are synthetic specs/state.json
# rows, unrelated to this repository's own task-management numbering.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (the
# SUT or a hard dependency was not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

DEPLOY_SCRIPTS_SRC="$REPO_ROOT/.claude/scripts"
SOURCE_STORE_SCRIPTS="$REPO_ROOT/agent-system/extensions/core/scripts"

resolve() {
  # resolve <desc> <relative-path-under-scripts/>
  common_test_resolve_subject "$1" "deploy-tree-first" "$DEPLOY_SCRIPTS_SRC/$2" "$SOURCE_STORE_SCRIPTS/$2"
}

SUT="$(resolve "orchestrate-conclusion-roadmap.sh" "orchestrate-conclusion-roadmap.sh")" || exit 2
common_test_declare_subject "$SUT"
GUARD_SRC="$(resolve "deploy-root-guard.sh" "deploy-root-guard.sh")" || exit 2
common_test_declare_subject "$GUARD_SRC"
COMMON_SRC="$(resolve "lib/common.sh" "lib/common.sh")" || exit 2
common_test_declare_subject "$COMMON_SRC"
TASK_LOOKUP_SRC="$(resolve "lib/task-lookup-lib.sh" "lib/task-lookup-lib.sh")" || exit 2
common_test_declare_subject "$TASK_LOOKUP_SRC"
RUNTIME_PATTERNS_SRC="$(resolve "lib/runtime-file-patterns.sh" "lib/runtime-file-patterns.sh")" || exit 2
common_test_declare_subject "$RUNTIME_PATTERNS_SRC"
GATE_EVIDENCE_SRC="$(resolve "check-gate-evidence.sh" "check-gate-evidence.sh")" || exit 2
common_test_declare_subject "$GATE_EVIDENCE_SRC"
GATE_EVIDENCE_LIB_SRC="$(resolve "lib/gate-evidence-lib.sh" "lib/gate-evidence-lib.sh")" || exit 2
common_test_declare_subject "$GATE_EVIDENCE_LIB_SRC"
PREFLIGHT_SRC="$(resolve "lib/roadmap-preflight-lib.sh" "lib/roadmap-preflight-lib.sh")" || exit 2
common_test_declare_subject "$PREFLIGHT_SRC"
STATUSVOC_SRC="$(resolve "lib/status-vocabulary.sh" "lib/status-vocabulary.sh")" || exit 2
common_test_declare_subject "$STATUSVOC_SRC"
ENTRIES_SRC="$(resolve "lib/roadmap-entries-lib.sh" "lib/roadmap-entries-lib.sh")" || exit 2
common_test_declare_subject "$ENTRIES_SRC"
SCOPE_OVERLAP_SRC="$(resolve "lib/file-scope-overlap.sh" "lib/file-scope-overlap.sh")" || exit 2
common_test_declare_subject "$SCOPE_OVERLAP_SRC"
ROADMAP_INTEGRATION_SRC="$(resolve "roadmap-integration.sh" "roadmap-integration.sh")" || exit 2
common_test_declare_subject "$ROADMAP_INTEGRATION_SRC"
MATURITY_SRC="$(resolve "lib/milestone-maturity-lib.sh" "lib/milestone-maturity-lib.sh")" || exit 2
common_test_declare_subject "$MATURITY_SRC"
GTO_SRC="$(resolve "generate-task-order.sh" "generate-task-order.sh")" || exit 2
common_test_declare_subject "$GTO_SRC"
LINT_SRC="$(resolve "lint/lint-roadmap-batch-proposals.sh" "lint/lint-roadmap-batch-proposals.sh")" || exit 2
common_test_declare_subject "$LINT_SRC"
# Phase 6 (authored-batch width work) made the lint source Phase 1's shared readiness
# predicate for its new findings (g)/(h); both are now a hard dependency of LINT_SRC.
TASK_CLASSIFICATION_SRC="$(resolve "lib/task-classification-lib.sh" "lib/task-classification-lib.sh")" || exit 2
common_test_declare_subject "$TASK_CLASSIFICATION_SRC"
TASK_READINESS_SRC="$(resolve "lib/task-readiness-lib.sh" "lib/task-readiness-lib.sh")" || exit 2
# pending-decision-lib.sh is roadmap-integration.sh's third readiness-seam dependency: it
# answers "does this task owe the operator a blocking decision", which the per-batch runnability
# verdict reads. A scratch missing it fails the render.
PENDING_DECISION_SRC="$(resolve "lib/pending-decision-lib.sh" "lib/pending-decision-lib.sh")" || exit 2
common_test_declare_subject "$TASK_READINESS_SRC"
common_test_declare_subject "$PENDING_DECISION_SRC"
EVENTS_SRC="$(resolve "events-append.sh" "events-append.sh")" || exit 2
common_test_declare_subject "$EVENTS_SRC"
ISSUE_SRC="$(resolve "issue-record.sh" "issue-record.sh")" || exit 2
common_test_declare_subject "$ISSUE_SRC"
COMMIT_SRC="$(resolve "git-commit-scoped.sh" "git-commit-scoped.sh")" || exit 2
common_test_declare_subject "$COMMIT_SRC"
# check-staged-citations.sh and its two pattern libraries: git-commit-scoped.sh's own V15-gate
# dependency. Without them, any real (non-empty-diff) commit this suite's sandbox attempts
# refuses with exit 11 ("could not run cleanly") rather than landing.
CHECK_STAGED_CITATIONS_SRC="$(resolve "check-staged-citations.sh" "check-staged-citations.sh")" || exit 2
common_test_declare_subject "$CHECK_STAGED_CITATIONS_SRC"
TASK_REF_PATTERNS_SRC="$(resolve "lib/task-reference-patterns.sh" "lib/task-reference-patterns.sh")" || exit 2
common_test_declare_subject "$TASK_REF_PATTERNS_SRC"
RECORD_VERSION_PATTERNS_SRC="$(resolve "lib/record-version-patterns.sh" "lib/record-version-patterns.sh")" || exit 2
common_test_declare_subject "$RECORD_VERSION_PATTERNS_SRC"
# scribe-prose-patterns.sh: git-commit-scoped.sh's own V16-gate dependency (the commit-MESSAGE
# content check). Without it, any real commit this suite's sandbox attempts refuses with
# exit 12 ("library missing") rather than landing.
SCRIBE_PROSE_PATTERNS_SRC="$(resolve "lib/scribe-prose-patterns.sh" "lib/scribe-prose-patterns.sh")" || exit 2
common_test_declare_subject "$SCRIBE_PROSE_PATTERNS_SRC"
HANDOFF_SRC="$(resolve "milestone-review-handoff.sh" "milestone-review-handoff.sh")" || exit 2
common_test_declare_subject "$HANDOFF_SRC"
STATEWRITE_SRC="$(resolve "state-write.sh" "state-write.sh")" || exit 2
common_test_declare_subject "$STATEWRITE_SRC"
BATCH_ADMISSION_SRC="$(resolve "lib/batch-admission-lib.sh" "lib/batch-admission-lib.sh")" || exit 2
common_test_declare_subject "$BATCH_ADMISSION_SRC"
PNUMINUSE_SRC="$(resolve "lib/project-number-inuse.sh" "lib/project-number-inuse.sh")" || exit 2
common_test_declare_subject "$PNUMINUSE_SRC"
TASKLOCK_SRC="$(resolve "task-lock.sh" "task-lock.sh")" || exit 2
common_test_declare_subject "$TASKLOCK_SRC"

PASSED=0
FAILED=0

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

REAL_ROADMAP="$REPO_ROOT/specs/ROADMAP.md"
REAL_EVENTS="$REPO_ROOT/specs/events.jsonl"
REAL_STATE="$REPO_ROOT/specs/state.json"
REAL_ROADMAP_SUM_BEFORE=""
REAL_EVENTS_SUM_BEFORE=""
REAL_STATE_SUM_BEFORE=""
[ -f "$REAL_ROADMAP" ] && REAL_ROADMAP_SUM_BEFORE="$(sha256sum "$REAL_ROADMAP" | awk '{print $1}')"
[ -f "$REAL_EVENTS" ] && REAL_EVENTS_SUM_BEFORE="$(sha256sum "$REAL_EVENTS" | awk '{print $1}')"
[ -f "$REAL_STATE" ] && REAL_STATE_SUM_BEFORE="$(sha256sum "$REAL_STATE" | awk '{print $1}')"

# ─── Harness helpers ────────────────────────────────────────────────────────────────────────

# build_sandbox -- builds an isolated <scratch>/.claude/scripts/{...} deploy-shaped tree plus a
# real git repo at <scratch>/.git. Echoes the scratch root.
build_sandbox() {
  local scratch
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" "$scratch/.claude/scripts/lint" "$scratch/specs"
  cp "$SUT" "$scratch/.claude/scripts/orchestrate-conclusion-roadmap.sh"
  cp "$GUARD_SRC" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$COMMON_SRC" "$scratch/.claude/scripts/lib/common.sh"
  cp "$TASK_LOOKUP_SRC" "$scratch/.claude/scripts/lib/task-lookup-lib.sh"
  cp "$RUNTIME_PATTERNS_SRC" "$scratch/.claude/scripts/lib/runtime-file-patterns.sh"
  cp "$PREFLIGHT_SRC" "$scratch/.claude/scripts/lib/roadmap-preflight-lib.sh"
  cp "$STATUSVOC_SRC" "$scratch/.claude/scripts/lib/status-vocabulary.sh"
  cp "$ENTRIES_SRC" "$scratch/.claude/scripts/lib/roadmap-entries-lib.sh"
  cp "$SCOPE_OVERLAP_SRC" "$scratch/.claude/scripts/lib/file-scope-overlap.sh"
  cp "$ROADMAP_INTEGRATION_SRC" "$scratch/.claude/scripts/roadmap-integration.sh"
  cp "$MATURITY_SRC" "$scratch/.claude/scripts/lib/milestone-maturity-lib.sh"
  # milestone-review-handoff.sh names gate-evidence-lib.sh in its required-library presence loop
  # and exits early with a named warning without it, so every sandbox that runs the handoff needs
  # it -- not only the one case that reads a verdict directly.
  cp "$GATE_EVIDENCE_LIB_SRC" "$scratch/.claude/scripts/lib/gate-evidence-lib.sh"
  cp "$GTO_SRC" "$scratch/.claude/scripts/generate-task-order.sh"
  cp "$LINT_SRC" "$scratch/.claude/scripts/lint/lint-roadmap-batch-proposals.sh"
  cp "$TASK_CLASSIFICATION_SRC" "$scratch/.claude/scripts/lib/task-classification-lib.sh"
  cp "$TASK_READINESS_SRC" "$scratch/.claude/scripts/lib/task-readiness-lib.sh"
  cp "$PENDING_DECISION_SRC" "$scratch/.claude/scripts/lib/pending-decision-lib.sh"
  cp "$EVENTS_SRC" "$scratch/.claude/scripts/events-append.sh"
  cp "$ISSUE_SRC" "$scratch/.claude/scripts/issue-record.sh"
  cp "$COMMIT_SRC" "$scratch/.claude/scripts/git-commit-scoped.sh"
  cp "$CHECK_STAGED_CITATIONS_SRC" "$scratch/.claude/scripts/check-staged-citations.sh"
  cp "$TASK_REF_PATTERNS_SRC" "$scratch/.claude/scripts/lib/task-reference-patterns.sh"
  cp "$RECORD_VERSION_PATTERNS_SRC" "$scratch/.claude/scripts/lib/record-version-patterns.sh"
  cp "$SCRIBE_PROSE_PATTERNS_SRC" "$scratch/.claude/scripts/lib/scribe-prose-patterns.sh"
  cp "$HANDOFF_SRC" "$scratch/.claude/scripts/milestone-review-handoff.sh"
  cp "$BATCH_ADMISSION_SRC" "$scratch/.claude/scripts/lib/batch-admission-lib.sh"
  cp "$STATEWRITE_SRC" "$scratch/.claude/scripts/state-write.sh"
  cp "$PNUMINUSE_SRC" "$scratch/.claude/scripts/lib/project-number-inuse.sh"
  cp "$TASKLOCK_SRC" "$scratch/.claude/scripts/task-lock.sh"
  chmod +x "$scratch"/.claude/scripts/*.sh "$scratch"/.claude/scripts/lint/*.sh
  git -C "$scratch" init -q
  git -C "$scratch" config user.email "test@example.com"
  git -C "$scratch" config user.name "Test Suite"
  echo "$scratch"
}

# write_state <scratch> <project_number> -- a single-project, no-dependency, "not_started"
# (ready) state.json fixture.
write_state() {
  local scratch="$1" pnum="$2"
  cat > "$scratch/specs/state.json" <<EOF
{
  "active_topics": ["alpha"],
  "active_projects": [
    {"project_number": ${pnum}, "status": "not_started", "title": "Fixture item ${pnum} description", "topic": "alpha", "dependencies": [], "project_name": "item_${pnum}"}
  ]
}
EOF
}

# write_generated_roadmap_stale <scratch> -- a generated ROADMAP.md holding only the sentinel
# line, so --regenerate always changes content (adds the fixture item) -- used to force an
# "OUTCOME: ... rewrote" result.
write_generated_roadmap_stale() {
  local scratch="$1"
  printf '%s\n' '<!-- generated by roadmap-integration.sh from specs/state.json; do not edit -->' \
    > "$scratch/specs/ROADMAP.md"
}

# write_classic_roadmap <scratch> -- a hand-authored classic 8-header ROADMAP.md, which the
# conclusion step must leave untouched.
write_classic_roadmap() {
  local scratch="$1"
  cat > "$scratch/specs/ROADMAP.md" <<'EOF'
# Roadmap

*Fixture preamble for test-orchestrate-conclusion-roadmap.sh.*

## Goal

Fixture goal text, authored.

## Gate state

Fixture gate-state text, authored.

## Next

(rendered by --regenerate)

## Open work

(rendered by --regenerate)

## Checks before and after every call

Fixture checks text, authored.

## Settled decisions (do not re-litigate)

Fixture decisions text, authored.

## Standing rules

Fixture rules text, authored.

## Unfiled observations (none worth a task yet)

(none worth a task yet)
EOF
}

# mt_state_write <path> <task_numbers_json_array> [<failed_tasks_json_array>]
#   [<dispatch_start_ts_json_object>] [<completed_tasks_json_array>]
#   [<current_statuses_json_object>] -- the multi-task batch state file
# orchestrate-conclusion-roadmap.sh reads via --state-file. The three new trailing arguments
# default to today's shapes ({}, [], {}) so every pre-existing call site (which passes none of
# them) is unchanged and already IS the zero-dispatch no-write path (empty dispatch_start_ts).
mt_state_write() {
  local path="$1" task_numbers="$2" failed="${3:-[]}" dispatch_start_ts="${4:-{\}}" \
    completed="${5:-[]}" current_statuses="${6:-{\}}"
  jq -n --argjson tn "$task_numbers" --argjson ft "$failed" \
    --argjson dst "$dispatch_start_ts" --argjson ct "$completed" --argjson cs "$current_statuses" \
    '{session_id: "sess_test", task_numbers: $tn, failed_tasks: $ft,
      dispatch_start_ts: $dst, completed_tasks: $ct, current_statuses: $cs}' > "$path"
}

# run_sut <scratch> [args...] -- invokes the SUT with CWD set to the scratch root (git-commit-
# scoped.sh's own git operations resolve relative to CWD, matching the house convention already
# established by test-orchestrate-conclusion-aggregate.sh's commit-scope case).
run_sut() {
  local scratch="$1"; shift
  local stdout_file stderr_file
  stdout_file="$(mktemp)"; stderr_file="$(mktemp)"
  (cd "$scratch" && bash "$scratch/.claude/scripts/orchestrate-conclusion-roadmap.sh" "$@") >"$stdout_file" 2>"$stderr_file"
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

MT_STATE="$TOP_WORKDIR/mt-state.json"

# =====================================================================================
# Case A: all_terminal, generated roadmap -- the regenerate fires, the scoped commit lands on
# specs/ROADMAP.md alone, and stderr carries OUTCOME: --regenerate rewrote.
# =====================================================================================
common_test_info "Case A: all_terminal, generated roadmap"
SCRATCH_A="$(build_sandbox)"
write_state "$SCRATCH_A" 901
write_generated_roadmap_stale "$SCRATCH_A"
git -C "$SCRATCH_A" add specs/ROADMAP.md
git -C "$SCRATCH_A" commit -q -m "seed"
mt_state_write "$MT_STATE" '[901]'
run_sut "$SCRATCH_A" --session sess_caseA --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case A: exits 0"
else
  common_test_fail "Case A: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if echo "$LAST_STDOUT" | grep -q "^OUTCOME: --regenerate rewrote"; then
  common_test_pass "Case A: stdout carries OUTCOME: --regenerate rewrote"
else
  common_test_fail "Case A: expected an OUTCOME: --regenerate rewrote line, got stdout=$LAST_STDOUT"
fi
caseA_commit_files="$(git -C "$SCRATCH_A" show --name-only --format= HEAD 2>/dev/null)"
if [ "$caseA_commit_files" = "specs/ROADMAP.md" ]; then
  common_test_pass "Case A: the scoped commit lands on specs/ROADMAP.md alone"
else
  common_test_fail "Case A: expected the HEAD commit to touch only specs/ROADMAP.md, got: $caseA_commit_files"
fi
if echo "$LAST_STDOUT" | grep -q "^Scan complete\. shape=.* findings="; then
  common_test_pass "Case A: the advisory lint ran to completion and its scan line is in the outcome block"
else
  common_test_fail "Case A: expected the lint's 'Scan complete.' line in the outcome block, got stdout=$LAST_STDOUT"
fi
# The fixture store carries no roadmap_milestones, so item 901 sits in no batch and the rendered
# file reduces it to its number on the unscheduled line -- per-task titles live in specs/TODO.md,
# not here. Matching the number on that line is what proves the regenerate actually read this
# store rather than leaving a stale file in place.
if grep -qxF '901' "$SCRATCH_A/specs/ROADMAP.md"; then
  common_test_pass "Case A: the regenerated file actually contains the fixture item"
else
  common_test_fail "Case A: expected item 901 on the unscheduled line of the regenerated ROADMAP.md, got: $(grep -A 2 '^## Open tasks in no batch' "$SCRATCH_A/specs/ROADMAP.md" | tr '\n' ';')"
fi

# =====================================================================================
# Case B: a partial-exit-shaped state file (non-empty failed_tasks) produces an identical
# outcome, proving the script carries no exit_status branch at all -- it never reads
# failed_tasks. Paired with a grep-level structural assertion over the deployed SKILL.md.
# =====================================================================================
common_test_info "Case B: partial-exit-shaped state file produces an identical outcome"
SCRATCH_B="$(build_sandbox)"
write_state "$SCRATCH_B" 902
write_generated_roadmap_stale "$SCRATCH_B"
git -C "$SCRATCH_B" add specs/ROADMAP.md
git -C "$SCRATCH_B" commit -q -m "seed"
mt_state_write "$MT_STATE" '[902]' '[902]'
run_sut "$SCRATCH_B" --session sess_caseB --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -q "^OUTCOME: --regenerate rewrote"; then
  common_test_pass "Case B: a non-empty failed_tasks state file still fires the regenerate (no exit_status branch)"
else
  common_test_fail "Case B: expected an identical rewrote outcome regardless of failed_tasks, got exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi

DEPLOYED_SKILL_MD="$DEPLOY_SCRIPTS_SRC/../skills/skill-orchestrate/SKILL.md"
if [ -f "$DEPLOYED_SKILL_MD" ]; then
  move4_body="$(awk '/^### Move 4: Branch/,/^### Move 5: Conclusion/' "$DEPLOYED_SKILL_MD")"
  if echo "$move4_body" | grep -q "orchestrate-conclusion-roadmap.sh --session" \
    && ! echo "$move4_body" | grep -B3 "orchestrate-conclusion-roadmap.sh --session" | grep -qE '^\s*if '; then
    common_test_pass "Case B: the deployed SKILL.md's Move 4 invocation sits unconditionally (no guarding 'if' immediately above it)"
  else
    common_test_fail "Case B: expected an unconditional invocation line inside Move 4 of the deployed SKILL.md"
  fi
else
  common_test_info "Case B: deployed SKILL.md not found -- skipping the structural grep assertion (environment limitation, not a case failure)"
fi

# =====================================================================================
# Case C: absent/unknown -- --regenerate is never invoked (no OUTCOME: line at all),
# specs/ROADMAP.md stays absent, and all three degrade surfaces fire: the named warning, the
# roadmap_regenerate_blocked row in events.jsonl plus its own scoped commit, and at least one
# issues.jsonl row per scratch task dir.
# =====================================================================================
common_test_info "Case C: absent ROADMAP.md triggers the loud three-part degrade"
SCRATCH_C="$(build_sandbox)"
write_state "$SCRATCH_C" 903
mkdir -p "$SCRATCH_C/specs/903_item_903"
git -C "$SCRATCH_C" add specs/state.json 2>/dev/null || true
git -C "$SCRATCH_C" commit -q -m "seed" --allow-empty
mt_state_write "$MT_STATE" '[903]'
run_sut "$SCRATCH_C" --session sess_caseC --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case C: exits 0"
else
  common_test_fail "Case C: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if echo "$LAST_STDOUT" | grep -q "^OUTCOME:"; then
  common_test_fail "Case C: expected NO OUTCOME: line at all (regenerate never invoked), got stdout=$LAST_STDOUT"
else
  common_test_pass "Case C: no OUTCOME: line is printed (regenerate was never invoked)"
fi
if echo "$LAST_STDOUT" | grep -q "^Scan complete\. shape=.* findings="; then
  common_test_pass "Case C: the advisory lint runs on the degrade arm too (it reads state, never the file)"
else
  common_test_fail "Case C: expected the lint's 'Scan complete.' line on the degrade arm, got stdout=$LAST_STDOUT"
fi
if [ ! -f "$SCRATCH_C/specs/ROADMAP.md" ]; then
  common_test_pass "Case C: specs/ROADMAP.md stays absent (never scaffolded)"
else
  common_test_fail "Case C: specs/ROADMAP.md was unexpectedly created"
fi
if echo "$LAST_STDERR" | grep -qi "roadmap regenerate blocked" || echo "$LAST_STDOUT" | grep -qi "roadmap regenerate blocked"; then
  common_test_pass "Case C: a named structured warning is surfaced"
else
  common_test_fail "Case C: expected a named 'roadmap regenerate blocked' warning, got stderr=$LAST_STDERR stdout=$LAST_STDOUT"
fi
if [ -f "$SCRATCH_C/specs/events.jsonl" ] && grep -q "roadmap_regenerate_blocked" "$SCRATCH_C/specs/events.jsonl"; then
  common_test_pass "Case C: a roadmap_regenerate_blocked row lands in the scratch events.jsonl"
else
  common_test_fail "Case C: expected a roadmap_regenerate_blocked row in events.jsonl"
fi
caseC_events_commit="$(git -C "$SCRATCH_C" log --oneline -- specs/events.jsonl 2>/dev/null | wc -l | tr -d ' ')"
if [ "$caseC_events_commit" -ge 1 ]; then
  common_test_pass "Case C: the degrade's events.jsonl write is itself scoped-committed"
else
  common_test_fail "Case C: expected at least one commit touching specs/events.jsonl"
fi
if [ -f "$SCRATCH_C/specs/903_item_903/issues.jsonl" ] && [ -s "$SCRATCH_C/specs/903_item_903/issues.jsonl" ]; then
  common_test_pass "Case C: at least one issues.jsonl row lands in the scratch task directory"
else
  common_test_fail "Case C: expected a non-empty issues.jsonl in the scratch task directory"
fi

# =====================================================================================
# Case D: idempotence -- two back-to-back runs with no intervening state change; the second
# emits OUTCOME: --regenerate left ... unchanged and creates no second commit.
# =====================================================================================
common_test_info "Case D: a second run with no intervening change is a no-op"
SCRATCH_D="$(build_sandbox)"
write_state "$SCRATCH_D" 904
write_generated_roadmap_stale "$SCRATCH_D"
git -C "$SCRATCH_D" add specs/ROADMAP.md
git -C "$SCRATCH_D" commit -q -m "seed"
mt_state_write "$MT_STATE" '[904]'
run_sut "$SCRATCH_D" --session sess_caseD_1 --state-file "$MT_STATE"
first_run_commit_count="$(git -C "$SCRATCH_D" log --oneline | wc -l | tr -d ' ')"

run_sut "$SCRATCH_D" --session sess_caseD_2 --state-file "$MT_STATE"
second_run_commit_count="$(git -C "$SCRATCH_D" log --oneline | wc -l | tr -d ' ')"

if echo "$LAST_STDOUT" | grep -q "^OUTCOME: --regenerate left .* unchanged"; then
  common_test_pass "Case D: the second run emits OUTCOME: --regenerate left ... unchanged"
else
  common_test_fail "Case D: expected an 'unchanged' OUTCOME on the second run, got stdout=$LAST_STDOUT"
fi
if [ "$second_run_commit_count" = "$first_run_commit_count" ]; then
  common_test_pass "Case D: the second run creates no second commit ($first_run_commit_count -> $second_run_commit_count)"
else
  common_test_fail "Case D: expected no new commit on the second run, got $first_run_commit_count -> $second_run_commit_count"
fi

# =====================================================================================
# Case E: the pending marker -- written on a real run, carrying cc_session_id and
# continuation_count: 0; never written under --dry-run.
# =====================================================================================
common_test_info "Case E: the pending marker is written on a real run, never under --dry-run"
SCRATCH_E="$(build_sandbox)"
write_state "$SCRATCH_E" 905
write_generated_roadmap_stale "$SCRATCH_E"
git -C "$SCRATCH_E" add specs/ROADMAP.md
git -C "$SCRATCH_E" commit -q -m "seed"
mt_state_write "$MT_STATE" '[905]'
CLAUDE_CODE_SESSION_ID="cc-test-xyz" run_sut "$SCRATCH_E" --session sess_caseE --state-file "$MT_STATE"
MARKER_E="$SCRATCH_E/specs/.orchestration/.conclusion-pending-sess_caseE.json"

if [ -f "$MARKER_E" ]; then
  common_test_pass "Case E: the pending marker is written on a real run"
else
  common_test_fail "Case E: expected the pending marker at $MARKER_E"
fi
if [ -f "$MARKER_E" ] && [ "$(jq -r '.cc_session_id' "$MARKER_E" 2>/dev/null)" = "cc-test-xyz" ] \
  && [ "$(jq -r '.continuation_count' "$MARKER_E" 2>/dev/null)" = "0" ]; then
  common_test_pass "Case E: the marker carries cc_session_id and continuation_count: 0"
else
  common_test_fail "Case E: expected cc_session_id=cc-test-xyz and continuation_count=0, got: $(cat "$MARKER_E" 2>/dev/null)"
fi

SCRATCH_E2="$(build_sandbox)"
write_state "$SCRATCH_E2" 906
write_generated_roadmap_stale "$SCRATCH_E2"
git -C "$SCRATCH_E2" add specs/ROADMAP.md
git -C "$SCRATCH_E2" commit -q -m "seed"
mt_state_write "$MT_STATE" '[906]'
run_sut "$SCRATCH_E2" --session sess_caseE2 --state-file "$MT_STATE" --dry-run
MARKER_E2="$SCRATCH_E2/specs/.orchestration/.conclusion-pending-sess_caseE2.json"
if [ ! -f "$MARKER_E2" ]; then
  common_test_pass "Case E: --dry-run never writes the pending marker"
else
  common_test_fail "Case E: --dry-run unexpectedly wrote the pending marker at $MARKER_E2"
fi

# =====================================================================================
# Case F: a hand-authored classic file is refused -- --regenerate is never invoked, the file is
# byte-identical afterwards, and the degrade summary names the migration.
# =====================================================================================
common_test_info "Case F: a hand-authored classic ROADMAP.md degrades and names the migration"
SCRATCH_F="$(build_sandbox)"
write_state "$SCRATCH_F" 907
write_classic_roadmap "$SCRATCH_F"
cp "$SCRATCH_F/specs/ROADMAP.md" "$SCRATCH_F/roadmap-before.md"
git -C "$SCRATCH_F" add specs/ROADMAP.md
git -C "$SCRATCH_F" commit -q -m "seed"
mt_state_write "$MT_STATE" '[907]'
run_sut "$SCRATCH_F" --session sess_caseF --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -q "^verdict: classic$" \
  && ! echo "$LAST_STDOUT" | grep -q "^OUTCOME:"; then
  common_test_pass "Case F: exits 0 with verdict classic and no OUTCOME: line (regenerate never invoked)"
else
  common_test_fail "Case F: expected exit 0, verdict classic and no OUTCOME: line, got exit=$LAST_EXIT stdout=$LAST_STDOUT"
fi
if cmp -s "$SCRATCH_F/roadmap-before.md" "$SCRATCH_F/specs/ROADMAP.md"; then
  common_test_pass "Case F: the hand-authored file is byte-identical afterwards"
else
  common_test_fail "Case F: the hand-authored ROADMAP.md was modified"
fi
if echo "$LAST_STDOUT" | grep -q "^regenerate: skipped .*migrate-roadmap-to-milestones.sh"; then
  common_test_pass "Case F: the degrade summary names migrate-roadmap-to-milestones.sh"
else
  common_test_fail "Case F: expected the degrade summary to name the migration, got stdout=$LAST_STDOUT"
fi
if [ -f "$SCRATCH_F/specs/events.jsonl" ] && grep -q "roadmap_regenerate_blocked" "$SCRATCH_F/specs/events.jsonl"; then
  common_test_pass "Case F: a roadmap_regenerate_blocked row lands in the scratch events.jsonl"
else
  common_test_fail "Case F: expected a roadmap_regenerate_blocked row in events.jsonl"
fi

# =====================================================================================
# Case G: the store's own output path is the one regenerated and committed.
# =====================================================================================
common_test_info "Case G: roadmap_context.output_path is classified, regenerated and committed"
SCRATCH_G="$(build_sandbox)"
write_state "$SCRATCH_G" 908
jq '.roadmap_context = {output_path: "docs/ROADMAP.md"}' "$SCRATCH_G/specs/state.json" > "$SCRATCH_G/specs/state.json.new" \
  && mv "$SCRATCH_G/specs/state.json.new" "$SCRATCH_G/specs/state.json"
mkdir -p "$SCRATCH_G/docs"
printf '%s\n' '<!-- generated by roadmap-integration.sh from specs/state.json; do not edit -->' > "$SCRATCH_G/docs/ROADMAP.md"
git -C "$SCRATCH_G" add docs/ROADMAP.md
git -C "$SCRATCH_G" commit -q -m "seed"
mt_state_write "$MT_STATE" '[908]'
run_sut "$SCRATCH_G" --session sess_caseG --state-file "$MT_STATE"
caseG_commit_files="$(git -C "$SCRATCH_G" show --name-only --format= HEAD 2>/dev/null)"
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -q "^OUTCOME: --regenerate rewrote" \
  && [ "$caseG_commit_files" = "docs/ROADMAP.md" ] && [ ! -e "$SCRATCH_G/specs/ROADMAP.md" ]; then
  common_test_pass "Case G: the resolved output path is regenerated and is the only path committed"
else
  common_test_fail "Case G: expected docs/ROADMAP.md regenerated and committed alone, got exit=$LAST_EXIT files=$caseG_commit_files stdout=$LAST_STDOUT"
fi

# =====================================================================================
# Case H: milestone handoff wiring -- a fully-done milestone produces review.state="prepared"
# with no review.ref, a specs/milestones/<id>-review-handoff.md file, and the single-line
# `/slice` recommendation on stderr (no REFUSED: line, no /please line, no /merge line) -- fired
# from THIS SUT's own non-fatal call site, not a direct call to milestone-review-handoff.sh. The
# handoff never calls review-stack-prepare.sh at all, so there is no fork and no refusal arm to
# select between.
# =====================================================================================
common_test_info "Case H: milestone handoff fires from orchestrate-conclusion-roadmap.sh after a successful regenerate"
SCRATCH_H="$(build_sandbox)"
write_state "$SCRATCH_H" 909
jq '.active_projects[0].status = "completed" | .roadmap_milestones = [{"id": "M1", "title": "Fixture milestone", "progress": {"status": "active"}, "review": {"state": "none"}, "batches": [{"task_ids": [909], "description": "fixture batch"}]}]' \
  "$SCRATCH_H/specs/state.json" > "$SCRATCH_H/specs/state.json.new" \
  && mv "$SCRATCH_H/specs/state.json.new" "$SCRATCH_H/specs/state.json"
write_generated_roadmap_stale "$SCRATCH_H"
git -C "$SCRATCH_H" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_H" commit -q -m "seed"
mt_state_write "$MT_STATE" '[909]'
run_sut "$SCRATCH_H" --session sess_caseH --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case H: SUT still exits 0 with the handoff wired in"
else
  common_test_fail "Case H: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if grep -q "MILESTONE REVIEW READY: milestone M1" <<< "$LAST_STDERR"; then
  common_test_pass "Case H: a named MILESTONE REVIEW READY notice names milestone M1"
else
  common_test_fail "Case H: expected a MILESTONE REVIEW READY notice. stderr=$LAST_STDERR"
fi
if grep -qE '^  */slice$' <<< "$LAST_STDERR" \
   && ! grep -q "^REFUSED:" <<< "$LAST_STDERR" \
   && ! grep -q "/please" <<< "$LAST_STDERR" \
   && ! grep -qE "^  ?/merge( |\$)" <<< "$LAST_STDERR"; then
  common_test_pass "Case H: the single-line /slice recommendation is printed, with no REFUSED:, /please, or /merge line"
else
  common_test_fail "Case H: expected a /slice line with no REFUSED:/\`/please\`/\`/merge\` text. stderr=$LAST_STDERR"
fi
if [ -f "$SCRATCH_H/specs/milestones/M1-review-handoff.md" ] && grep -q -- "^- task 909" "$SCRATCH_H/specs/milestones/M1-review-handoff.md"; then
  common_test_pass "Case H: specs/milestones/M1-review-handoff.md is written and lists the milestone's task"
else
  common_test_fail "Case H: expected specs/milestones/M1-review-handoff.md listing the milestone's task"
fi
if jq -e '.roadmap_milestones[0].review.state == "prepared" and (.roadmap_milestones[0].review.ref == null)' "$SCRATCH_H/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Case H: state.json's review.state is 'prepared' with no review.ref"
else
  common_test_fail "Case H: expected review.state=prepared and no review.ref in state.json: $(cat "$SCRATCH_H/specs/state.json")"
fi
if grep -nE 'git[[:space:]]+push|git-push-granted\.sh|\bgh[[:space:]]+pr\b|\bglab[[:space:]]+mr\b' "$HANDOFF_SRC" | grep -v '^[0-9]*:#' | grep -v "NEVER CALLS" >/dev/null 2>&1; then
  common_test_fail "Case H: milestone-review-handoff.sh contains a forbidden push/PR invocation"
else
  common_test_pass "Case H: milestone-review-handoff.sh contains no git push/git-push-granted.sh/gh pr/glab mr invocation"
fi
# Class B second-commit assertion: a SEPARATE commit (never a widening of the roadmap-regenerate
# commit above it, since milestone-review-handoff.sh runs after that commit has already fired)
# lands naming exactly the prepared file plus specs/state.json.
caseH_handoff_commit="$(git -C "$SCRATCH_H" log --format='%H' --grep='^orchestrate conclusion: milestone review handoff$' -1)"
if [ -n "$caseH_handoff_commit" ]; then
  common_test_pass "Case H: a second, separate commit lands with message 'orchestrate conclusion: milestone review handoff'"
  caseH_handoff_files="$(git -C "$SCRATCH_H" show --name-only --format= "$caseH_handoff_commit" | grep -v '^$' | sort)"
  caseH_expected_files="$(printf '%s\n' "specs/milestones/M1-review-handoff.md" "specs/state.json" | sort)"
  if [ "$caseH_handoff_files" = "$caseH_expected_files" ]; then
    common_test_pass "Case H: the second commit names exactly specs/milestones/M1-review-handoff.md and specs/state.json"
  else
    common_test_fail "Case H: expected exactly specs/milestones/M1-review-handoff.md and specs/state.json in the second commit, got: $caseH_handoff_files"
  fi
else
  common_test_fail "Case H: expected a second commit 'orchestrate conclusion: milestone review handoff' -- none found in $(git -C "$SCRATCH_H" log --format='%s')"
fi

# =====================================================================================
# Case H2: a MIXED pass -- one milestone and one goal both prepare in the same invocation. The
# SUT's `PREPARED: ` parse reads the prefix alone and never the grain, so the second commit must
# name BOTH prepared paths plus specs/state.json. Case H above is deliberately left as it stands:
# its own fixture declares no primary_goals, so its exact-set expectation is still correct for
# it, and this mixed-pass expectation belongs in its own case rather than as an edit to that one.
# =====================================================================================
common_test_info "Case H2: a mixed milestone+goal pass commits both prepared paths in the one second commit"
SCRATCH_H2="$(build_sandbox)"
write_state "$SCRATCH_H2" 909
jq '.active_projects[0].status = "completed"
    | .roadmap_milestones = [{"id": "M1", "title": "Fixture milestone", "progress": {"status": "active"}, "review": {"state": "none"}, "batches": [{"task_ids": [909], "description": "fixture batch"}]}]
    | .primary_goals = [{"id": "GC", "title": "Fixture goal", "aim": "Fixture aim", "milestone_ids": ["M1"], "review": {"state": "none"}}]' \
  "$SCRATCH_H2/specs/state.json" > "$SCRATCH_H2/specs/state.json.new" \
  && mv "$SCRATCH_H2/specs/state.json.new" "$SCRATCH_H2/specs/state.json"
write_generated_roadmap_stale "$SCRATCH_H2"
git -C "$SCRATCH_H2" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_H2" commit -q -m "seed"
mt_state_write "$MT_STATE" '[909]'
run_sut "$SCRATCH_H2" --session sess_caseH2 --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case H2: SUT exits 0 on a mixed milestone+goal pass"
else
  common_test_fail "Case H2: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if grep -q "GOAL REVIEW READY: goal GC" <<< "$LAST_STDERR" \
   && grep -q "MILESTONE REVIEW READY: milestone M1" <<< "$LAST_STDERR"; then
  common_test_pass "Case H2: both the goal and the milestone notices are printed"
else
  common_test_fail "Case H2: expected both a GOAL REVIEW READY and a MILESTONE REVIEW READY notice. stderr=$LAST_STDERR"
fi
caseH2_slice_n="$(grep -cE '^  */slice$' <<< "$LAST_STDERR")"
if [ "$caseH2_slice_n" -eq 1 ]; then
  common_test_pass "Case H2: exactly one invitation line is printed for the one body of work"
else
  common_test_fail "Case H2: expected exactly one /slice line, got $caseH2_slice_n. stderr=$LAST_STDERR"
fi
caseH2_commit="$(git -C "$SCRATCH_H2" log --format='%H' --grep='^orchestrate conclusion: milestone review handoff$' -1)"
if [ -n "$caseH2_commit" ]; then
  caseH2_files="$(git -C "$SCRATCH_H2" show --name-only --format= "$caseH2_commit" | grep -v '^$' | sort)"
  caseH2_expected="$(printf '%s\n' "specs/goals/GC-review-handoff.md" "specs/milestones/M1-review-handoff.md" "specs/state.json" | sort)"
  if [ "$caseH2_files" = "$caseH2_expected" ]; then
    common_test_pass "Case H2: the second commit names both prepared paths plus specs/state.json -- the grain-blind PREPARED: parse needed no change"
  else
    common_test_fail "Case H2: expected both prepared paths plus specs/state.json, got: $caseH2_files"
  fi
else
  common_test_fail "Case H2: expected a second commit 'orchestrate conclusion: milestone review handoff' -- none found in $(git -C "$SCRATCH_H2" log --format='%s')"
fi
if jq -e '(.primary_goals[0].review.state == "prepared") and (.roadmap_milestones[0].review.state == "prepared")' "$SCRATCH_H2/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Case H2: both review states are written prepared -- suppression governs printing, never writing"
else
  common_test_fail "Case H2: expected both review states prepared: $(cat "$SCRATCH_H2/specs/state.json")"
fi

# =====================================================================================
# Case H2: the no-milestone-prepared skip -- when no milestone's review transitions none ->
# prepared this invocation (Case A/B's shape: no roadmap_milestones at all), the SECOND commit
# never fires, since there is no PREPARED: line for it to parse.
# =====================================================================================
common_test_info "Case H2: no milestone prepared -> the second (handoff) commit never fires"
SCRATCH_H2="$(build_sandbox)"
write_state "$SCRATCH_H2" 909
jq '.active_projects[0].status = "completed"' "$SCRATCH_H2/specs/state.json" > "$SCRATCH_H2/specs/state.json.new" \
  && mv "$SCRATCH_H2/specs/state.json.new" "$SCRATCH_H2/specs/state.json"
write_generated_roadmap_stale "$SCRATCH_H2"
git -C "$SCRATCH_H2" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_H2" commit -q -m "seed"
mt_state_write "$MT_STATE" '[909]'
run_sut "$SCRATCH_H2" --session sess_caseH2 --state-file "$MT_STATE"
caseH2_handoff_commit="$(git -C "$SCRATCH_H2" log --format='%H' --grep='^orchestrate conclusion: milestone review handoff$' -1)"
if [ "$LAST_EXIT" -eq 0 ] && [ -z "$caseH2_handoff_commit" ]; then
  common_test_pass "Case H2: no roadmap_milestones -> no second (handoff) commit fires, exit 0"
else
  common_test_fail "Case H2: expected exit 0 and no handoff commit, got exit=$LAST_EXIT handoff_commit=$caseH2_handoff_commit"
fi

# =====================================================================================
# Case I: a handoff failure is non-fatal -- the roadmap regenerate and its commit still
# succeed, and the SUT still exits 0, even when milestone-review-handoff.sh itself crashes.
# =====================================================================================
common_test_info "Case I: milestone-review-handoff.sh failure does not fail the roadmap conclusion stage"
SCRATCH_I="$(build_sandbox)"
write_state "$SCRATCH_I" 910
write_generated_roadmap_stale "$SCRATCH_I"
git -C "$SCRATCH_I" add specs/ROADMAP.md
git -C "$SCRATCH_I" commit -q -m "seed"
# Simulate a crashing handoff script -- any failure mode must leave the roadmap stage unaffected.
printf '%s\n' '#!/usr/bin/env bash' 'exit 1' > "$SCRATCH_I/.claude/scripts/milestone-review-handoff.sh"
chmod +x "$SCRATCH_I/.claude/scripts/milestone-review-handoff.sh"
mt_state_write "$MT_STATE" '[910]'
run_sut "$SCRATCH_I" --session sess_caseI --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case I: SUT still exits 0 when the handoff script crashes"
else
  common_test_fail "Case I: expected exit 0 despite the crashing handoff, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if echo "$LAST_STDOUT" | grep -q "^OUTCOME: --regenerate rewrote"; then
  common_test_pass "Case I: the roadmap regenerate still ran and rewrote the file"
else
  common_test_fail "Case I: expected the regenerate to still succeed, got stdout=$LAST_STDOUT"
fi
caseI_commit_files="$(git -C "$SCRATCH_I" show --name-only --format= HEAD 2>/dev/null)"
if [ "$caseI_commit_files" = "specs/ROADMAP.md" ]; then
  common_test_pass "Case I: the roadmap regenerate commit still landed, unaffected by the handoff crash"
else
  common_test_fail "Case I: expected the roadmap commit to still land, got: $caseI_commit_files"
fi

# =====================================================================================
# Previous-work record case group: the displaced roadmap_previous_batch state key, written
# before the verdict case entirely and gated solely on a non-empty .dispatch_start_ts.
# =====================================================================================

# --- Case PW-A: a dispatching invocation on a generated store writes exactly one record naming
#     the dispatched task, its resolved title and outcome "completed"; HEAD~1 is the separate
#     previous-work commit touching specs/state.json alone, HEAD is the roadmap-regenerate commit
#     touching the roadmap path alone --- (a)
common_test_info "Case PW-A: a dispatching invocation writes exactly one record with its own separate specs/state.json commit"
SCRATCH_PWA="$(build_sandbox)"
write_state "$SCRATCH_PWA" 920
write_generated_roadmap_stale "$SCRATCH_PWA"
git -C "$SCRATCH_PWA" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_PWA" commit -q -m "seed"
mt_state_write "$MT_STATE" '[920]' '[]' '{"920": 1700000000}' '[920]' '{"920": "completed"}'
run_sut "$SCRATCH_PWA" --session sess_casePWA --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case PW-A: SUT exits 0"
else
  common_test_fail "Case PW-A: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if jq -e '.roadmap_previous_batch.tasks | length == 1
    and .[0].number == 920 and .[0].outcome == "completed" and (.[0].title | length) > 0' \
    "$SCRATCH_PWA/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Case PW-A: the record names the dispatched task, its resolved title and outcome completed"
else
  common_test_fail "Case PW-A: expected one record for task 920, outcome completed, with a resolved title, got: $(jq -c '.roadmap_previous_batch' "$SCRATCH_PWA/specs/state.json" 2>/dev/null)"
fi
pwa_head_files="$(git -C "$SCRATCH_PWA" show --name-only --format= HEAD 2>/dev/null)"
pwa_head1_files="$(git -C "$SCRATCH_PWA" show --name-only --format= HEAD~1 2>/dev/null)"
if [ "$pwa_head_files" = "specs/ROADMAP.md" ] && [ "$pwa_head1_files" = "specs/state.json" ]; then
  common_test_pass "Case PW-A: HEAD~1 is a separate commit touching specs/state.json alone, HEAD touches the roadmap path alone"
else
  common_test_fail "Case PW-A: expected HEAD~1=specs/state.json, HEAD=specs/ROADMAP.md, got HEAD~1=$pwa_head1_files HEAD=$pwa_head_files"
fi
if echo "$LAST_STDOUT" | grep -qxF "previous work: recorded 1 task(s)"; then
  common_test_pass "Case PW-A: stdout outcome line reports recorded 1 task(s)"
else
  common_test_fail "Case PW-A: expected the recorded-1-task outcome line, got stdout=$LAST_STDOUT"
fi

# --- Case PW-B: a second dispatching invocation on a DIFFERENT task REPLACES the record
#     entirely -- the first invocation's task is gone and the record holds exactly one batch --- (b)
common_test_info "Case PW-B: a second dispatching invocation replaces the previous-work record entirely"
SCRATCH_PWB="$(build_sandbox)"
cat > "$SCRATCH_PWB/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 930, "status": "not_started", "title": "Fixture item 930 description", "dependencies": []},
    {"project_number": 931, "status": "not_started", "title": "Fixture item 931 description", "dependencies": []}
  ],
  "roadmap_previous_batch": {"session_id": "sess_prior", "recorded_at": "2026-01-01T00:00:00Z",
    "tasks": [{"number": 930, "title": "Stale fixture item 930", "outcome": "completed"}]}
}
EOF
write_generated_roadmap_stale "$SCRATCH_PWB"
git -C "$SCRATCH_PWB" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_PWB" commit -q -m "seed"
mt_state_write "$MT_STATE" '[931]' '[]' '{"931": 1700000002}' '[931]' '{"931": "completed"}'
run_sut "$SCRATCH_PWB" --session sess_casePWB --state-file "$MT_STATE"
if jq -e '.roadmap_previous_batch.tasks | length == 1 and .[0].number == 931' \
    "$SCRATCH_PWB/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Case PW-B: the record is replaced wholly -- only task 931 remains, task 930 is gone"
else
  common_test_fail "Case PW-B: expected the record to be replaced with only task 931, got: $(jq -c '.roadmap_previous_batch' "$SCRATCH_PWB/specs/state.json" 2>/dev/null)"
fi

# --- Case PW-C: a zero-dispatch invocation (empty/absent dispatch_start_ts, non-empty
#     .task_numbers) writes nothing, leaves a pre-seeded record byte-identical, and fires no
#     specs/state.json commit --- (c)
common_test_info "Case PW-C: a zero-dispatch invocation leaves the pre-seeded record untouched and fires no state.json commit"
SCRATCH_PWC="$(build_sandbox)"
cat > "$SCRATCH_PWC/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 940, "status": "not_started", "title": "Fixture item 940 description", "dependencies": []}
  ],
  "roadmap_previous_batch": {"session_id": "sess_prior2", "recorded_at": "2026-01-02T00:00:00Z",
    "tasks": [{"number": 940, "title": "Stale fixture item 940", "outcome": "completed"}]}
}
EOF
write_generated_roadmap_stale "$SCRATCH_PWC"
git -C "$SCRATCH_PWC" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_PWC" commit -q -m "seed"
pwc_state_before="$(sha256sum "$SCRATCH_PWC/specs/state.json" | awk '{print $1}')"
mt_state_write "$MT_STATE" '[940]'
run_sut "$SCRATCH_PWC" --session sess_casePWC --state-file "$MT_STATE"
pwc_state_after="$(sha256sum "$SCRATCH_PWC/specs/state.json" | awk '{print $1}')"
if [ "$pwc_state_before" = "$pwc_state_after" ]; then
  common_test_pass "Case PW-C: zero-dispatch invocation leaves state.json byte-identical"
else
  common_test_fail "Case PW-C: zero-dispatch invocation should leave state.json untouched"
fi
pwc_pw_commit="$(git -C "$SCRATCH_PWC" log --format='%H' --grep='^orchestrate conclusion: previous-work record$' -1)"
if [ -z "$pwc_pw_commit" ]; then
  common_test_pass "Case PW-C: no previous-work record commit fires on a zero-dispatch invocation"
else
  common_test_fail "Case PW-C: expected no previous-work record commit, found $pwc_pw_commit"
fi
if echo "$LAST_STDOUT" | grep -qxF "previous work: not recorded (no dispatch this invocation)"; then
  common_test_pass "Case PW-C: stdout outcome line reports not-recorded (no dispatch)"
else
  common_test_fail "Case PW-C: expected the not-recorded (no dispatch) outcome line, got stdout=$LAST_STDOUT"
fi

# --- Case PW-D: a dispatched task that is in neither completed_tasks nor failed_tasks but whose
#     current_statuses entry is "partial" records outcome: "partial" --- (d)
common_test_info "Case PW-D: a dispatched task absent from completed/failed but present in current_statuses records that status as outcome"
SCRATCH_PWD="$(build_sandbox)"
write_state "$SCRATCH_PWD" 950
write_generated_roadmap_stale "$SCRATCH_PWD"
git -C "$SCRATCH_PWD" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_PWD" commit -q -m "seed"
mt_state_write "$MT_STATE" '[950]' '[]' '{"950": 1700000003}' '[]' '{"950": "partial"}'
run_sut "$SCRATCH_PWD" --session sess_casePWD --state-file "$MT_STATE"
if jq -e '.roadmap_previous_batch.tasks[0].outcome == "partial"' \
    "$SCRATCH_PWD/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Case PW-D: a dispatched task left partial (in neither completed_tasks nor failed_tasks) records outcome 'partial'"
else
  common_test_fail "Case PW-D: expected outcome 'partial', got: $(jq -c '.roadmap_previous_batch' "$SCRATCH_PWD/specs/state.json" 2>/dev/null)"
fi

# --- Case PW-E: a dispatching invocation on a classic (hand-authored, not "generated")
#     roadmap store still writes the record (Ruling Q1) while still skipping the regenerate and
#     its commit --- (e)
common_test_info "Case PW-E: a dispatching invocation on a classic-verdict store still writes the record while skipping the regenerate"
SCRATCH_PWE="$(build_sandbox)"
write_state "$SCRATCH_PWE" 960
write_classic_roadmap "$SCRATCH_PWE"
git -C "$SCRATCH_PWE" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_PWE" commit -q -m "seed"
mt_state_write "$MT_STATE" '[960]' '[]' '{"960": 1700000004}' '[960]' '{"960": "completed"}'
run_sut "$SCRATCH_PWE" --session sess_casePWE --state-file "$MT_STATE"
if jq -e '.roadmap_previous_batch.tasks | length == 1 and .[0].number == 960' \
    "$SCRATCH_PWE/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Case PW-E: the record is still written on a classic-verdict store (Ruling Q1)"
else
  common_test_fail "Case PW-E: expected the record to be written despite the classic verdict, got: $(jq -c '.roadmap_previous_batch' "$SCRATCH_PWE/specs/state.json" 2>/dev/null)"
fi
if echo "$LAST_STDOUT" | grep -q "^regenerate: skipped"; then
  common_test_pass "Case PW-E: the regenerate is still skipped for the classic verdict"
else
  common_test_fail "Case PW-E: expected the regenerate to be skipped, got stdout=$LAST_STDOUT"
fi

# --- Case PW-F: a dispatching invocation under --dry-run writes no record and no commit --- (f)
common_test_info "Case PW-F: --dry-run writes no record and no commit"
SCRATCH_PWF="$(build_sandbox)"
write_state "$SCRATCH_PWF" 970
write_generated_roadmap_stale "$SCRATCH_PWF"
git -C "$SCRATCH_PWF" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_PWF" commit -q -m "seed"
pwf_state_before="$(sha256sum "$SCRATCH_PWF/specs/state.json" | awk '{print $1}')"
mt_state_write "$MT_STATE" '[970]' '[]' '{"970": 1700000005}' '[970]' '{"970": "completed"}'
run_sut "$SCRATCH_PWF" --session sess_casePWF --state-file "$MT_STATE" --dry-run
pwf_state_after="$(sha256sum "$SCRATCH_PWF/specs/state.json" | awk '{print $1}')"
if [ "$pwf_state_before" = "$pwf_state_after" ]; then
  common_test_pass "Case PW-F: --dry-run leaves state.json byte-identical (no record written)"
else
  common_test_fail "Case PW-F: expected state.json untouched under --dry-run"
fi
pwf_pw_commit="$(git -C "$SCRATCH_PWF" log --format='%H' --grep='^orchestrate conclusion: previous-work record$' -1)"
if [ -z "$pwf_pw_commit" ]; then
  common_test_pass "Case PW-F: no previous-work record commit fires under --dry-run"
else
  common_test_fail "Case PW-F: expected no previous-work record commit under --dry-run"
fi
if echo "$LAST_STDOUT" | grep -qxF "previous work: not recorded (--dry-run)"; then
  common_test_pass "Case PW-F: stdout outcome line reports not-recorded (--dry-run)"
else
  common_test_fail "Case PW-F: expected the not-recorded (--dry-run) outcome line, got stdout=$LAST_STDOUT"
fi

# --- Case PW-G: an invocation that refused one admitted candidate records only the dispatched
#     task (Ruling Q3) --- (g)
common_test_info "Case PW-G: an invocation with one dispatched and one refused candidate records only the dispatched task"
SCRATCH_PWG="$(build_sandbox)"
cat > "$SCRATCH_PWG/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 980, "status": "not_started", "title": "Fixture item 980 description", "dependencies": []},
    {"project_number": 981, "status": "not_started", "title": "Fixture item 981 description", "dependencies": []}
  ]
}
EOF
write_generated_roadmap_stale "$SCRATCH_PWG"
git -C "$SCRATCH_PWG" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_PWG" commit -q -m "seed"
# .task_numbers names BOTH candidates (980 admitted and dispatched, 981 admitted then refused);
# .dispatch_start_ts carries only 980 -- the refused candidate 981 never receives a dispatch
# timestamp, so it is not a member of the roster this record is built from.
mt_state_write "$MT_STATE" '[980, 981]' '[]' '{"980": 1700000006}' '[980]' '{"980": "completed"}'
run_sut "$SCRATCH_PWG" --session sess_casePWG --state-file "$MT_STATE"
if jq -e '.roadmap_previous_batch.tasks | length == 1 and .[0].number == 980' \
    "$SCRATCH_PWG/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Case PW-G: only the dispatched task (980) is a member; the refused candidate (981) is not"
else
  common_test_fail "Case PW-G: expected only task 980 in the record, got: $(jq -c '.roadmap_previous_batch' "$SCRATCH_PWG/specs/state.json" 2>/dev/null)"
fi

# =====================================================================================
# Case NM-A/B/C/D: the "changes:" and "next milestone:" outcome-block lines. Fixture project
# numbers 950-957 fall inside the 920-981 range this file's own top-of-file task-ref-ok note
# already covers.
# =====================================================================================

# --- Case NM-A: generated arm -- a dispatching invocation completes a milestone-attributed
#     task; "changes:" names it with its milestone, and "next milestone:" classifies the
#     still-open candidate milestone's remaining members into ready/blocked.
common_test_info "Case NM-A: generated arm -- both new outcome lines present, milestone-attributed"
SCRATCH_NMA="$(build_sandbox)"
cat > "$SCRATCH_NMA/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 950, "status": "completed", "title": "Fixture item 950", "dependencies": []},
    {"project_number": 951, "status": "not_started", "title": "Fixture item 951", "dependencies": []},
    {"project_number": 952, "status": "implementing", "title": "Fixture item 952", "dependencies": []}
  ],
  "roadmap_milestones": [
    {"id": "M1", "title": "Closed milestone", "aim": "a", "progress": {"status": "closed", "closed": "2026-01-01"},
     "batches": [{"task_ids": [950], "description": "closed work"}]},
    {"id": "M2", "title": "Open milestone", "aim": "a", "progress": {"status": "active"},
     "batches": [{"task_ids": [951, 952], "description": "open work"}]}
  ]
}
EOF
write_generated_roadmap_stale "$SCRATCH_NMA"
git -C "$SCRATCH_NMA" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_NMA" commit -q -m "seed"
mt_state_write "$MT_STATE" '[950]' '[]' '{"950": 1700000010}' '[950]' '{"950": "completed"}'
run_sut "$SCRATCH_NMA" --session sess_caseNMA --state-file "$MT_STATE"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case NM-A: SUT exits 0"
else
  common_test_fail "Case NM-A: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if echo "$LAST_STDOUT" | grep -qxF "changes: completed 1 task(s) (950 [M1]); route verdicts: none recorded this invocation; spawned: none recorded this invocation"; then
  common_test_pass "Case NM-A: 'changes:' names the completed task with its milestone, and reports no route verdicts/spawned tasks"
else
  common_test_fail "Case NM-A: unexpected 'changes:' line" "stdout=$LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qxF "next milestone: M2 -- ready: 951; blocked: 952 (implementing)"; then
  common_test_pass "Case NM-A: 'next milestone:' names M2 (first non-closed), classifying 951 ready and 952 blocked"
else
  common_test_fail "Case NM-A: unexpected 'next milestone:' line" "stdout=$LAST_STDOUT"
fi
if jq -e '.roadmap_previous_batch.tasks[0].milestone == "M1" and (.roadmap_previous_batch.milestones == ["M1"])' \
    "$SCRATCH_NMA/specs/state.json" >/dev/null 2>&1; then
  common_test_pass "Case NM-A: roadmap_previous_batch carries the per-task milestone attribution and the touched-milestone set"
else
  common_test_fail "Case NM-A: expected milestone attribution M1 on the record" "$(jq -c '.roadmap_previous_batch' "$SCRATCH_NMA/specs/state.json" 2>/dev/null)"
fi

# --- Case NM-AA: the completed task's own milestone has ALREADY pruned it out of task_ids into
#     done_ids -- the shape state-write.sh's locked transform leaves behind the moment
#     it takes a task terminal, which is exactly the write this stage runs immediately after.
#     The "changes:" line must still resolve the milestone from TASK_TO_MILESTONE_JSON's
#     task_ids-union-done_ids inversion, never lose the attribution.
common_test_info "Case NM-AA: a completed task already pruned into done_ids still attributes to its milestone"
SCRATCH_NMAA="$(build_sandbox)"
cat > "$SCRATCH_NMAA/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 954, "status": "completed", "title": "Fixture item 954", "dependencies": []}
  ],
  "roadmap_milestones": [
    {"id": "M4", "title": "Pruned milestone", "aim": "a", "progress": {"status": "active"},
     "batches": [{"task_ids": [], "done_ids": [954], "description": "pruned work"}]}
  ]
}
EOF
write_generated_roadmap_stale "$SCRATCH_NMAA"
git -C "$SCRATCH_NMAA" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_NMAA" commit -q -m "seed"
mt_state_write "$MT_STATE" '[954]' '[]' '{"954": 1700000010}' '[954]' '{"954": "completed"}'
run_sut "$SCRATCH_NMAA" --session sess_caseNMAA --state-file "$MT_STATE"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case NM-AA: SUT exits 0"
else
  common_test_fail "Case NM-AA: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if echo "$LAST_STDOUT" | grep -qxF "changes: completed 1 task(s) (954 [M4]); route verdicts: none recorded this invocation; spawned: none recorded this invocation"; then
  common_test_pass "Case NM-AA: 'changes:' names the completed task with its milestone even though it was already in done_ids"
else
  common_test_fail "Case NM-AA: unexpected 'changes:' line" "stdout=$LAST_STDOUT"
fi

# --- Case NM-B: degrade arm (classic hand-authored roadmap) -- both new lines still render,
#     reading the authored roadmap_milestones entries directly rather than the rendered file.
common_test_info "Case NM-B: degrade arm (classic) -- both new outcome lines still present"
SCRATCH_NMB="$(build_sandbox)"
cat > "$SCRATCH_NMB/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 953, "status": "not_started", "title": "Fixture item 953", "dependencies": []}
  ],
  "roadmap_milestones": [
    {"id": "M3", "title": "Only milestone", "aim": "a", "progress": {"status": "active"},
     "batches": [{"task_ids": [953], "description": "work"}]}
  ]
}
EOF
write_classic_roadmap "$SCRATCH_NMB"
git -C "$SCRATCH_NMB" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_NMB" commit -q -m "seed"
mt_state_write "$MT_STATE" '[953]'
run_sut "$SCRATCH_NMB" --session sess_caseNMB --state-file "$MT_STATE"
if echo "$LAST_STDOUT" | grep -qxF "changes: completed: none recorded this invocation; route verdicts: none recorded this invocation; spawned: none recorded this invocation"; then
  common_test_pass "Case NM-B: 'changes:' renders on the degrade arm"
else
  common_test_fail "Case NM-B: expected the no-ingredients 'changes:' line on the degrade arm" "stdout=$LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qxF "next milestone: M3 -- ready: 953; blocked: none"; then
  common_test_pass "Case NM-B: 'next milestone:' renders on the degrade arm, reading authored entries directly"
else
  common_test_fail "Case NM-B: expected the M3 'next milestone:' line on the degrade arm" "stdout=$LAST_STDOUT"
fi

# --- Case NM-C: route_verdicts and spawned_tasks present on the multi-task state file -- the
#     real counts render instead of the "none recorded" wording.
common_test_info "Case NM-C: 'changes:' renders real route_verdicts/spawned_tasks counts when present"
SCRATCH_NMC="$(build_sandbox)"
write_state "$SCRATCH_NMC" 954
write_generated_roadmap_stale "$SCRATCH_NMC"
git -C "$SCRATCH_NMC" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_NMC" commit -q -m "seed"
jq -n '{session_id: "sess_test", task_numbers: [954], failed_tasks: [], dispatch_start_ts: {},
        completed_tasks: [], current_statuses: {},
        route_verdicts: [{task: 954, verdict: "re_research"}],
        spawned_tasks: [955, 956]}' > "$MT_STATE"
run_sut "$SCRATCH_NMC" --session sess_caseNMC --state-file "$MT_STATE"
if echo "$LAST_STDOUT" | grep -qxF "changes: completed: none recorded this invocation; route verdicts: 1 re-routed; spawned: 2 new task(s)"; then
  common_test_pass "Case NM-C: real route_verdicts/spawned_tasks counts render instead of 'none recorded'"
else
  common_test_fail "Case NM-C: expected the real-counts 'changes:' line" "stdout=$LAST_STDOUT"
fi

# --- Case NM-D: every milestone closed -- "next milestone:" renders the no-candidate wording.
common_test_info "Case NM-D: every milestone closed -- 'next milestone:' renders the no-candidate wording"
SCRATCH_NMD="$(build_sandbox)"
cat > "$SCRATCH_NMD/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 957, "status": "completed", "title": "Fixture item 957", "dependencies": []}
  ],
  "roadmap_milestones": [
    {"id": "M4", "title": "Closed only milestone", "aim": "a", "progress": {"status": "closed", "closed": "2026-01-01"},
     "batches": [{"task_ids": [957], "description": "done work"}]}
  ]
}
EOF
write_generated_roadmap_stale "$SCRATCH_NMD"
git -C "$SCRATCH_NMD" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_NMD" commit -q -m "seed"
mt_state_write "$MT_STATE" '[957]'
run_sut "$SCRATCH_NMD" --session sess_caseNMD --state-file "$MT_STATE"
if echo "$LAST_STDOUT" | grep -qxF "next milestone: none (every milestone closed)"; then
  common_test_pass "Case NM-D: 'next milestone:' renders the no-candidate wording when every milestone is closed"
else
  common_test_fail "Case NM-D: expected the no-candidate 'next milestone:' line" "stdout=$LAST_STDOUT"
fi

# =====================================================================================
# Case P4-A/B/C: the advisory lint call site is scoped to this invocation's own touched
# milestone set. Fixture project numbers 960-964 fall inside the 920-981 range this file's own
# top-of-file task-ref-ok note already covers.
# =====================================================================================

# --- Case P4-A: the invocation touches exactly one milestone (M-X) -- the advisory block shows
#     only M-X's remedy-bearing finding, never M-Y's (an unrelated, untouched milestone with its
#     own real territory-overlap finding).
common_test_info "Case P4-A: scoped lint call shows only the touched milestone's remedy-bearing finding"
SCRATCH_P4A="$(build_sandbox)"
cat > "$SCRATCH_P4A/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 960, "status": "completed", "title": "Fixture item 960", "dependencies": [], "file_scope": ["agent-system/extensions/core/p4x1"]},
    {"project_number": 961, "status": "not_started", "title": "Fixture item 961", "dependencies": [], "file_scope": ["agent-system/extensions/core/p4x1"]},
    {"project_number": 962, "status": "not_started", "title": "Fixture item 962", "dependencies": [], "file_scope": ["agent-system/extensions/core/p4y1"]},
    {"project_number": 963, "status": "not_started", "title": "Fixture item 963", "dependencies": [], "file_scope": ["agent-system/extensions/core/p4y1"]}
  ],
  "roadmap_milestones": [
    {"id": "M-X", "title": "Touched milestone", "aim": "a", "progress": {"status": "active"},
     "batches": [{"task_ids": [960], "description": "x work"}]},
    {"id": "M-Y", "title": "Untouched milestone", "aim": "a", "progress": {"status": "active"},
     "batches": [{"task_ids": [962], "description": "y work"}]}
  ]
}
EOF
write_generated_roadmap_stale "$SCRATCH_P4A"
git -C "$SCRATCH_P4A" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_P4A" commit -q -m "seed"
mt_state_write "$MT_STATE" '[960]' '[]' '{"960": 1700000020}' '[960]' '{"960": "completed"}'
run_sut "$SCRATCH_P4A" --session sess_caseP4A --state-file "$MT_STATE"
if echo "$LAST_STDOUT" | grep -qF "milestone M-X batch 1" && echo "$LAST_STDOUT" | grep -qF "FINDING (a)"; then
  common_test_pass "Case P4-A: the touched milestone M-X's finding (a) is shown"
else
  common_test_fail "Case P4-A: expected M-X's FINDING (a) in stdout" "stdout=$LAST_STDOUT"
fi
if ! echo "$LAST_STDOUT" | grep -qF "milestone M-Y"; then
  common_test_pass "Case P4-A: the untouched milestone M-Y's finding is not shown"
else
  common_test_fail "Case P4-A: M-Y should not appear in the scoped advisory block" "stdout=$LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF -- "--- advisory batch-proposal lint findings (scope: touched milestone(s) M-X, remedy-bearing classes only) (never acted on) ---"; then
  common_test_pass "Case P4-A: the advisory header names the active scope"
else
  common_test_fail "Case P4-A: expected the scope-naming advisory header" "stdout=$LAST_STDOUT"
fi

# --- Case P4-B: the invocation dispatches a task that is not a member of any milestone's
#     batches -- the touched set is empty, and the explicit no-touched-milestone line renders
#     (rather than an empty block), with neither M-X's nor M-Y's finding shown.
common_test_info "Case P4-B: no milestone-member task touched -- explicit no-touched-milestone line, no findings"
SCRATCH_P4B="$(build_sandbox)"
cat > "$SCRATCH_P4B/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 964, "status": "completed", "title": "Fixture item 964", "dependencies": []},
    {"project_number": 965, "status": "not_started", "title": "Fixture item 965", "dependencies": [], "file_scope": ["agent-system/extensions/core/p4x1"]},
    {"project_number": 966, "status": "not_started", "title": "Fixture item 966", "dependencies": [], "file_scope": ["agent-system/extensions/core/p4x1"]}
  ],
  "roadmap_milestones": [
    {"id": "M-X", "title": "Unrelated milestone", "aim": "a", "progress": {"status": "active"},
     "batches": [{"task_ids": [965], "description": "x work"}]}
  ]
}
EOF
write_generated_roadmap_stale "$SCRATCH_P4B"
git -C "$SCRATCH_P4B" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_P4B" commit -q -m "seed"
mt_state_write "$MT_STATE" '[964]' '[]' '{"964": 1700000021}' '[964]' '{"964": "completed"}'
run_sut "$SCRATCH_P4B" --session sess_caseP4B --state-file "$MT_STATE"
if echo "$LAST_STDOUT" | grep -qF "(no touched milestone this invocation)"; then
  common_test_pass "Case P4-B: the explicit no-touched-milestone line renders"
else
  common_test_fail "Case P4-B: expected the no-touched-milestone line" "stdout=$LAST_STDOUT"
fi
if ! echo "$LAST_STDOUT" | grep -qF "FINDING (a)"; then
  common_test_pass "Case P4-B: no finding renders when the touched set is empty"
else
  common_test_fail "Case P4-B: expected zero findings with an empty touched set" "stdout=$LAST_STDOUT"
fi

# --- Case P4-C: the lint exits non-zero -- the conclusion stage's own exit status is unaffected.
common_test_info "Case P4-C: the scoped lint call's non-zero exit never affects this script's own exit status"
SCRATCH_P4C="$(build_sandbox)"
cat > "$SCRATCH_P4C/.claude/scripts/lint/lint-roadmap-batch-proposals.sh" <<'STUB'
#!/usr/bin/env bash
echo "STUB-LINT: simulated internal failure" >&2
exit 7
STUB
chmod +x "$SCRATCH_P4C/.claude/scripts/lint/lint-roadmap-batch-proposals.sh"
write_state "$SCRATCH_P4C" 967
write_generated_roadmap_stale "$SCRATCH_P4C"
git -C "$SCRATCH_P4C" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_P4C" commit -q -m "seed"
mt_state_write "$MT_STATE" '[967]'
run_sut "$SCRATCH_P4C" --session sess_caseP4C --state-file "$MT_STATE"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case P4-C: the conclusion stage still exits 0 when the scoped lint call exits 7"
else
  common_test_fail "Case P4-C: expected exit 0, got exit=$LAST_EXIT" "stderr=$LAST_STDERR"
fi
if grep -q "advisory lint exit=7 (never acted on)" <<< "$LAST_STDERR"; then
  common_test_pass "Case P4-C: the non-zero exit code is reported verbatim and marked never acted on"
else
  common_test_fail "Case P4-C: expected 'exit=7 (never acted on)'" "stderr=$LAST_STDERR"
fi

# =====================================================================================
# Case GE-A/B/C: the third advisory block -- the roadmap gate-evidence checker.
#
# The checker is copied in PER CASE rather than from build_sandbox, so every case above keeps
# the behaviour it was written against (the block's own `[ -f ]` guard leaves it inert when the
# script is absent, which Case GE-C asserts directly).
#
# Why GE-B installs a STUB that exits NONZERO: the real checker's exit status is unconditionally
# 0, so running it could never distinguish "the conclusion script ignores this exit code" from
# "this exit code happened to be 0". Only a deliberately failing stub makes the never-acted-on
# assertion mean anything.
# =====================================================================================
install_gate_evidence_checker() {
  # install_gate_evidence_checker <scratch> -- copies the real checker and its library in.
  local scratch="$1"
  cp "$GATE_EVIDENCE_SRC" "$scratch/.claude/scripts/check-gate-evidence.sh"
  cp "$GATE_EVIDENCE_LIB_SRC" "$scratch/.claude/scripts/lib/gate-evidence-lib.sh"
  chmod +x "$scratch/.claude/scripts/check-gate-evidence.sh"
}

common_test_info "Case GE-A: the gate-evidence advisory block runs and reports on stderr"
SCRATCH_GEA="$(build_sandbox)"
install_gate_evidence_checker "$SCRATCH_GEA"
write_state "$SCRATCH_GEA" 931
jq '.active_projects[0].status = "completed"
    | .roadmap_milestones = [
        {"id": "M1", "title": "Evidenced milestone", "aim": "a",
         "gate": "The evidenced condition holds.",
         "progress": {"status": "active"},
         "batches": [{"task_ids": [931], "description": "fixture batch"}],
         "gate_evidence": [{"clause": "the evidenced condition holds", "check_command": "true"}]},
        {"id": "M2", "title": "Unmet milestone", "aim": "a",
         "gate": "The unmet condition holds.",
         "progress": {"status": "active"},
         "batches": [],
         "gate_evidence": [{"clause": "the unmet condition holds", "check_command": "exit 9"}]}
      ]' \
  "$SCRATCH_GEA/specs/state.json" > "$SCRATCH_GEA/specs/state.json.new" \
  && mv "$SCRATCH_GEA/specs/state.json.new" "$SCRATCH_GEA/specs/state.json"
write_generated_roadmap_stale "$SCRATCH_GEA"
git -C "$SCRATCH_GEA" add specs/ROADMAP.md specs/state.json
git -C "$SCRATCH_GEA" commit -q -m "seed"
mt_state_write "$MT_STATE" '[931]'
run_sut "$SCRATCH_GEA" --session sess_caseGEA --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case GE-A: SUT exits 0 with the gate-evidence block wired in"
else
  common_test_fail "Case GE-A: expected exit 0, got exit=$LAST_EXIT stderr=$LAST_STDERR"
fi
if grep -q "advisory gate-evidence check exit=.*(never acted on)" <<< "$LAST_STDERR"; then
  common_test_pass "Case GE-A: the block prints its exit code with the (never acted on) suffix"
else
  common_test_fail "Case GE-A: expected the block's '(never acted on)' line. stderr=$LAST_STDERR"
fi
if grep -q "met=1 unmet=1 cannot_determine=0" <<< "$LAST_STDERR"; then
  common_test_pass "Case GE-A: the checker's own summary line reaches stderr with real verdicts"
else
  common_test_fail "Case GE-A: expected a met=1 unmet=1 summary on stderr. stderr=$LAST_STDERR"
fi
if grep -q "^M2: unmet" <<< "$LAST_STDERR"; then
  common_test_pass "Case GE-A: the unmet entry is named on stderr"
else
  common_test_fail "Case GE-A: expected M2's unmet line on stderr. stderr=$LAST_STDERR"
fi
# The stdout outcome contract must stay exactly what it was: the checker's output must never
# leak into the parsed stdout block.
if ! grep -q "met=\|unmet=\|gate-evidence" <<< "$LAST_STDOUT"; then
  common_test_pass "Case GE-A: no gate-evidence output leaks into the parsed stdout outcome block"
else
  common_test_fail "Case GE-A: gate-evidence output polluted stdout: $LAST_STDOUT"
fi
if grep -q "^verdict: " <<< "$LAST_STDOUT"; then
  common_test_pass "Case GE-A: the stdout outcome block still carries its verdict: line"
else
  common_test_fail "Case GE-A: the stdout outcome contract changed. stdout=$LAST_STDOUT"
fi

common_test_info "Case GE-B: a checker exiting nonzero does not fail the conclusion stage"
SCRATCH_GEB="$(build_sandbox)"
cat > "$SCRATCH_GEB/.claude/scripts/check-gate-evidence.sh" <<'STUB'
#!/usr/bin/env bash
# Deliberately failing stub: proves the conclusion script never acts on this exit code.
echo "STUB-GATE-EVIDENCE: simulated internal failure" >&2
exit 3
STUB
chmod +x "$SCRATCH_GEB/.claude/scripts/check-gate-evidence.sh"
write_state "$SCRATCH_GEB" 932
write_generated_roadmap_stale "$SCRATCH_GEB"
git -C "$SCRATCH_GEB" add specs/ROADMAP.md
git -C "$SCRATCH_GEB" commit -q -m "seed"
mt_state_write "$MT_STATE" '[932]'
run_sut "$SCRATCH_GEB" --session sess_caseGEB --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case GE-B: a checker exiting 3 still leaves the conclusion stage at exit 0"
else
  common_test_fail "Case GE-B: the checker's nonzero exit propagated -- got exit=$LAST_EXIT"
fi
if grep -q "advisory gate-evidence check exit=3 (never acted on)" <<< "$LAST_STDERR"; then
  common_test_pass "Case GE-B: the nonzero exit code is reported verbatim and marked never acted on"
else
  common_test_fail "Case GE-B: expected 'exit=3 (never acted on)'. stderr=$LAST_STDERR"
fi
if grep -q "STUB-GATE-EVIDENCE: simulated internal failure" <<< "$LAST_STDERR" \
   && ! grep -q "STUB-GATE-EVIDENCE" <<< "$LAST_STDOUT"; then
  common_test_pass "Case GE-B: the failing checker's output lands on stderr only, never stdout"
else
  common_test_fail "Case GE-B: the stub's output was missing from stderr or leaked to stdout"
fi

common_test_info "Case GE-C: an absent checker leaves the block inert"
SCRATCH_GEC="$(build_sandbox)"
write_state "$SCRATCH_GEC" 933
write_generated_roadmap_stale "$SCRATCH_GEC"
git -C "$SCRATCH_GEC" add specs/ROADMAP.md
git -C "$SCRATCH_GEC" commit -q -m "seed"
mt_state_write "$MT_STATE" '[933]'
run_sut "$SCRATCH_GEC" --session sess_caseGEC --state-file "$MT_STATE"

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case GE-C: an absent checker leaves the conclusion stage at exit 0"
else
  common_test_fail "Case GE-C: expected exit 0 with no checker present, got exit=$LAST_EXIT"
fi
if ! grep -q "advisory gate-evidence check" <<< "$LAST_STDERR"; then
  common_test_pass "Case GE-C: the block's [ -f ] guard keeps it silent when the checker is absent"
else
  common_test_fail "Case GE-C: the block ran with no checker on disk. stderr=$LAST_STDERR"
fi

# The non-blocking guarantee is POSITIONAL, so assert the order structurally rather than only
# trusting the block's own comment: the gate-evidence block must sit after the
# milestone-review-handoff block, which is what already wrote any review.state transition.
GE_LINE="$(grep -n 'GATE_EVIDENCE_SCRIPT=' "$SUT" | head -1 | cut -d: -f1)"
HO_LINE="$(grep -n 'HANDOFF_SCRIPT=' "$SUT" | head -1 | cut -d: -f1)"
if [ -n "$GE_LINE" ] && [ -n "$HO_LINE" ] && [ "$GE_LINE" -gt "$HO_LINE" ]; then
  common_test_pass "Case GE-D: the gate-evidence block sits after the milestone-review-handoff block (line $GE_LINE > $HO_LINE)"
else
  common_test_fail "Case GE-D: expected the gate-evidence block after the handoff block, got gate=$GE_LINE handoff=$HO_LINE"
fi

# ─── Live-tree isolation guard ───────────────────────────────────────────────────────────────
REAL_ROADMAP_SUM_AFTER=""
REAL_EVENTS_SUM_AFTER=""
REAL_STATE_SUM_AFTER=""
[ -f "$REAL_ROADMAP" ] && REAL_ROADMAP_SUM_AFTER="$(sha256sum "$REAL_ROADMAP" | awk '{print $1}')"
[ -f "$REAL_EVENTS" ] && REAL_EVENTS_SUM_AFTER="$(sha256sum "$REAL_EVENTS" | awk '{print $1}')"
[ -f "$REAL_STATE" ] && REAL_STATE_SUM_AFTER="$(sha256sum "$REAL_STATE" | awk '{print $1}')"
if [ "$REAL_ROADMAP_SUM_BEFORE" = "$REAL_ROADMAP_SUM_AFTER" ] \
  && [ "$REAL_EVENTS_SUM_BEFORE" = "$REAL_EVENTS_SUM_AFTER" ] \
  && [ "$REAL_STATE_SUM_BEFORE" = "$REAL_STATE_SUM_AFTER" ]; then
  common_test_pass "Isolation: the real specs/ROADMAP.md, specs/events.jsonl, and specs/state.json are untouched"
else
  common_test_fail "Isolation: a real specs/ file changed during this suite's run"
fi

echo ""
echo "========================================"
echo "test-orchestrate-conclusion-roadmap.sh Summary"
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
# task-ref-ok:end

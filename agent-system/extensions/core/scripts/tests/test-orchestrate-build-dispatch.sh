#!/usr/bin/env bash
# test-orchestrate-build-dispatch.sh - Fixture suite for orchestrate-build-dispatch.sh, proving
# the generated per-dispatch context file carries every input the inline Stage 3.5 recipe it
# replaces would have interpolated, that the four optional blocks are skipped (never emitted
# empty) when their gate is off, and that the continuation-pointer resolution it shares with
# orchestrate-triage-classify.sh cannot silently drift back into two copies.
#
# Structural model: test-skill-base-lifecycle.sh / test-validate-return-meta.sh (mktemp -d
# WORKDIR with an EXIT-trap cleanup, explicit-mode common_test_resolve_subject resolution for
# TRIAGE_CLASSIFY/CONT_LIB (mode=deploy-tree-first), pass()/fail()/info() helpers with integer
# counters, exit 0 all-pass / 1 any-fail / 2 environment error). The SUT itself uses
# mode=source-store -- see the CANDIDATE-RESOLUTION comment at its own resolution call below for
# why.
#
# ISOLATION CONTRACT (never touches the real specs/ tree or real state.json): the SUT
# (orchestrate-build-dispatch.sh) is invoked as a subprocess with SKILL_REPO_ROOT exported to a
# scratch fixture directory under WORKDIR. skill-base.sh's own `SKILL_REPO_ROOT="${SKILL_REPO_ROOT
# :-...}"` line honors an already-exported value rather than recomputing it, so `cd
# "$SKILL_REPO_ROOT"` inside the SUT lands in the fixture, and every bare-relative path the SUT's
# collaborators use (specs/state.json, specs/{padded}_{project}/...) resolves there -- never
# against the real repo. The SUT's own three `${SKILL_REPO_ROOT}/.claude/scripts/*.sh` calls
# (sapience-retrieve.sh, literature-lit-flag-resolve.sh, literature-briefing-invoke.sh) are pointed
# at deterministic STUBS installed in the fixture, so this suite is immune to the real Sapience
# vault's contents and the real (or absent) Literature corpus -- what is under test is the SUT's
# OWN gating/branching logic, not those collaborators' real behavior. The SUT's `source
# "${SCRIPT_DIR}/skill-base.sh"` / `lib/manifest-routing-lib.sh` / `lib/continuation-pointer-lib.sh`
# lines are NOT overridden -- they resolve to the real, deployed (or source-store) copies
# alongside the SUT itself, which is exactly what should be under test.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (the SUT
# or a required library was not found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

# CANDIDATE-RESOLUTION for the SUT only (deliberate -- same rationale as test-force-phases.sh's
# own documented inversion): this suite's Group 13 tests a PRE-DEPLOY SOURCE-STORE EDIT to
# orchestrate-build-dispatch.sh itself (the task that carries concurrent-sibling territory into
# base-mode dispatch briefs). mode=source-store here is a hard correctness requirement: resolving
# deploy-tree-first would silently validate the OLD, undeployed-against `.claude/scripts/` copy
# and report a false green on a source-store regression in the exact file under test.
# TRIAGE_CLASSIFY and CONT_LIB below are NOT under test by this task and keep the ordinary
# deploy-tree-first preference.
SUT="$(common_test_resolve_subject "orchestrate-build-dispatch.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/orchestrate-build-dispatch.sh" \
  "$SCRIPT_DIR/../orchestrate-build-dispatch.sh")" || exit 2
common_test_declare_subject "$SUT"
TRIAGE_CLASSIFY="$(common_test_resolve_subject "orchestrate-triage-classify.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/orchestrate-triage-classify.sh" \
  "$SCRIPT_DIR/../orchestrate-triage-classify.sh")" || exit 2
common_test_declare_subject "$TRIAGE_CLASSIFY"
CONT_LIB="$(common_test_resolve_subject "continuation-pointer-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/continuation-pointer-lib.sh" \
  "$SCRIPT_DIR/../lib/continuation-pointer-lib.sh")" || exit 2
common_test_declare_subject "$CONT_LIB"
# Not under test by this task (ordinary deploy-tree-first preference, same as
# TRIAGE_CLASSIFY/CONT_LIB above) -- used only by Group 18 to prove the revision_sentinel line
# this task added is per-cycle-STABLE under cycle_plan_dispatch_hash()'s own real normalizer.
CYCLE_PLAN_SRC="$(common_test_resolve_subject "orchestrate-cycle-plan.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/orchestrate-cycle-plan.sh" \
  "$SCRIPT_DIR/../orchestrate-cycle-plan.sh")" || exit 2
common_test_declare_subject "$CYCLE_PLAN_SRC"

PASSED=0
FAILED=0


common_test_workdir_init

FIXTURE="$WORKDIR/fixture-repo"
TASK_NUM=999
PADDED="999"
PROJECT="fixture_task"
TASK_DIR_REL="specs/${PADDED}_${PROJECT}"

# ─── Fixture repo construction ──────────────────────────────────────────────────────────────────
# Only the three SKILL_REPO_ROOT-qualified collaborator scripts need fixture stubs (see the
# ISOLATION CONTRACT above); skill-base.sh, manifest-routing-lib.sh, and continuation-pointer-lib.sh
# are the SUT's own real, unmodified neighbors and are never copied into the fixture.
build_fixture() {
  mkdir -p "$FIXTURE/.claude/scripts" "$FIXTURE/${TASK_DIR_REL}/plans" "$FIXTURE/${TASK_DIR_REL}/reports"

  cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "researched",
      "description": "Fixture task description for orchestrate-build-dispatch.sh test suite -- exercises every gatherer.",
      "next_artifact_number": 2,
      "artifacts": [
        {"type": "report", "path": "${TASK_DIR_REL}/reports/01_fixture-report.md", "summary": "fixture report"}
      ]
    }
  ]
}
EOF

  printf '# Fixture report\n' > "$FIXTURE/${TASK_DIR_REL}/reports/01_fixture-report.md"
  printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md"

  # STUB: sapience-retrieve.sh -- unconditionally emits a marker, ignoring its 3 positional args.
  # Deterministic stand-in for the real Sapience vault, whose contents this suite must not depend on.
  cat > "$FIXTURE/.claude/scripts/sapience-retrieve.sh" <<'EOF'
#!/usr/bin/env bash
echo "<memory-context>"
echo "STUB_MEMORY_CONTENT"
echo "</memory-context>"
EOF
  chmod +x "$FIXTURE/.claude/scripts/sapience-retrieve.sh"

  # STUB: literature-lit-flag-resolve.sh -- echoes $STUB_LIT_DIRECTIVE (default GLOBAL_MISSING)
  # to stdout and a fixed rationale to stderr, matching the real script's output contract
  # (directive on stdout, rationale on stderr) without depending on a real Literature corpus.
  cat > "$FIXTURE/.claude/scripts/literature-lit-flag-resolve.sh" <<'EOF'
#!/usr/bin/env bash
while [ "$#" -gt 0 ]; do
  case "$1" in
    --lit-flag|--orchestrator-mode|--query) shift 2 ;;
    *) shift ;;
  esac
done
echo "Rationale: stub rationale (directive=${STUB_LIT_DIRECTIVE:-GLOBAL_MISSING})" >&2
echo "${STUB_LIT_DIRECTIVE:-GLOBAL_MISSING}"
EOF
  chmod +x "$FIXTURE/.claude/scripts/literature-lit-flag-resolve.sh"

  # STUB: literature-briefing-invoke.sh -- unconditionally emits a marker, ignoring --query/--global.
  cat > "$FIXTURE/.claude/scripts/literature-briefing-invoke.sh" <<'EOF'
#!/usr/bin/env bash
echo "<literature-briefing>"
echo "STUB_LIT_CONTENT"
echo "</literature-briefing>"
EOF
  chmod +x "$FIXTURE/.claude/scripts/literature-briefing-invoke.sh"
}

build_fixture

# ─── run_sut: invoke the SUT against the fixture, capturing stdout/stderr/exit separately ──────
# Usage: run_sut <phase> [extra SUT args...]
# Populates: LAST_STDOUT, LAST_STDERR, LAST_EXIT, LAST_DISPATCH_FILE
run_sut() {
  local phase="$1"; shift
  local stdout_file stderr_file
  stdout_file="$(mktemp)"
  stderr_file="$(mktemp)"
  SKILL_REPO_ROOT="$FIXTURE" bash "$SUT" "$TASK_NUM" "$phase" --session sess_test_fixture "$@" \
    >"$stdout_file" 2>"$stderr_file"
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
  LAST_DISPATCH_FILE=""
  if [ "$LAST_EXIT" -eq 0 ]; then
    LAST_DISPATCH_FILE="$(echo "$LAST_STDOUT" | jq -r '.dispatch_file // empty' 2>/dev/null)"
  fi
}

assert_contains() {
  local haystack="$1" needle="$2" label="$3"
  if printf '%s' "$haystack" | grep -qF -- "$needle"; then
    common_test_pass "$label"
  else
    common_test_fail "$label (expected to find: $needle)"
  fi
}

assert_not_contains() {
  local haystack="$1" needle="$2" label="$3"
  if printf '%s' "$haystack" | grep -qF -- "$needle"; then
    common_test_fail "$label (unexpectedly found: $needle)"
  else
    common_test_pass "$label"
  fi
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 1: Parity -- research phase, --clean (memory suppressed), no --lit, no --hard
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 1: research phase parity (--clean, no --lit, no --hard)"
run_sut research --clean --seq 1 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -n "$LAST_DISPATCH_FILE" ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  common_test_pass "research: SUT exits 0 and dispatch file exists"
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "task_number: 999" "research: task_number present"
  assert_contains "$content" "phase: research" "research: phase present"
  assert_contains "$content" "task_type: general" "research: task_type present"
  assert_contains "$content" "Fixture task description for orchestrate-build-dispatch.sh test suite" "research: description present"
  assert_contains "$content" "dispatch_seq: 1" "research: dispatch_seq present"
  assert_contains "$content" "dispatch_start_ts: 1234567890" "research: dispatch_start_ts present (caller-supplied, recorded not generated)"
  assert_contains "$content" "artifact_number: 2" "research: artifact_number (mode=current, next_artifact_number=2)"
  assert_contains "$content" "artifact_padded: 02" "research: artifact_padded present"
  assert_contains "$content" "output_dir: ${TASK_DIR_REL}/reports/" "research: output_dir present"
  assert_contains "$content" "handoff_path:" "research: handoff_path present"
  assert_contains "$content" "## Issue Log" "research: Issue Log section present (unconditional)"
  assert_contains "$content" "issue-record.sh --task-dir" "research: Issue Log call form references issue-record.sh with --task-dir"
  assert_contains "$content" "--task-dir \"${FIXTURE}/${TASK_DIR_REL}\"" "research: Issue Log --task-dir is the resolved absolute task directory, not a placeholder"
  assert_contains "$content" "kind: win" "research: Issue Log states wins are recordable"
  assert_contains "$content" "context/formats/issue-log.md" "research: Issue Log points at the format doc"
  assert_not_contains "$content" "design-record defect or ambiguity" "research: Issue Log does not inline the 18-class seed enum"
  assert_contains "$content" "user-decision-contract.md" "research: user-decision contract reference always present"
  assert_not_contains "$content" "<memory-context>" "research --clean: memory block suppressed"
  assert_not_contains "$content" "<literature-briefing>" "research (no --lit): lit block suppressed"
  assert_not_contains "$content" "<hard-mode-contracts>" "research (no --hard): hard-contracts block suppressed"
  assert_not_contains "$content" "Reasoning-depth guidance" "research (no --fast/--hard): effort note suppressed"
  assert_not_contains "$content" "revision_sentinel" "research: revision_sentinel line absent (implement-only)"
  if echo "$LAST_STDOUT" | jq -e '.model == ""' >/dev/null 2>&1; then
    common_test_pass "research: model is empty string (never the literal \"null\") when --model unset"
  else
    common_test_fail "research: model field wrong shape: $LAST_STDOUT"
  fi
else
  common_test_fail "research: SUT did not exit 0 / dispatch file missing (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 2: Parity -- research phase, memory ON (no --clean), --lit ON (SUBINDEX_PRESENT stub),
# --fast, --model opus
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 2: research phase, memory+lit+effort+model all active"
STUB_LIT_DIRECTIVE="SUBINDEX_PRESENT" run_sut research --seq 2 --lit --fast --model opus --focus "test focus"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "<memory-context>" "research (not --clean): memory block present"
  assert_contains "$content" "STUB_MEMORY_CONTENT" "research: memory block carries stub content"
  assert_contains "$content" "<literature-briefing>" "research (--lit, SUBINDEX_PRESENT): lit block present"
  assert_contains "$content" "STUB_LIT_CONTENT" "research: lit block carries stub content"
  assert_contains "$content" "Reasoning-depth guidance: this dispatch runs in --fast mode." "research (--fast): effort note present"
  assert_contains "$content" "User focus: test focus" "research: focus_prompt threaded into prompt text"
  if echo "$LAST_STDOUT" | jq -e '.model == "opus"' >/dev/null 2>&1; then
    common_test_pass "research: --model opus passes through unchanged"
  else
    common_test_fail "research: model pass-through wrong: $LAST_STDOUT"
  fi
else
  common_test_fail "research (memory+lit+effort+model): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 3: Headless assertion -- AUTONOMOUS_GLOBAL directive never attempts an interactive prompt
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 3: headless lit resolution (AUTONOMOUS_GLOBAL, orchestrator_mode always true)"
STUB_LIT_DIRECTIVE="AUTONOMOUS_GLOBAL" run_sut research --clean --seq 3 --lit
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  common_test_pass "research (AUTONOMOUS_GLOBAL): SUT completes without attempting an interactive prompt"
  assert_contains "$LAST_STDERR" "[lit:auto]" "research (AUTONOMOUS_GLOBAL): [lit:auto] notice emitted, not a prompt"
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "<literature-briefing>" "research (AUTONOMOUS_GLOBAL): lit block still injected via the deterministic default"
else
  common_test_fail "research (AUTONOMOUS_GLOBAL): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# GLOBAL_MISSING: no literature available at all -- must degrade to empty lit_context with a
# visible (non-prompting) notice, never a crash.
STUB_LIT_DIRECTIVE="GLOBAL_MISSING" run_sut research --clean --seq 3b --lit
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  common_test_pass "research (GLOBAL_MISSING): SUT completes cleanly, no crash"
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "<literature-briefing>" "research (GLOBAL_MISSING): lit block stays empty (no empty tag pair emitted)"
else
  common_test_fail "research (GLOBAL_MISSING): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 4: Parity -- plan phase (mode=prev artifact round, research_artifact path)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 4: plan phase parity"
run_sut plan --clean --seq 4
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "artifact_number: 1" "plan: artifact_number (mode=prev, next_artifact_number-1=1)"
  assert_contains "$content" "output_dir: ${TASK_DIR_REL}/plans/" "plan: output_dir present"
  assert_contains "$content" "research_artifact: ${TASK_DIR_REL}/reports/01_fixture-report.md" "plan: research_artifact path resolved from state.json"
  assert_contains "$content" "## Issue Log" "plan: Issue Log section present (unconditional)"
  assert_contains "$content" "context/formats/issue-log.md" "plan: Issue Log points at the format doc"
  assert_not_contains "$content" "revision_sentinel" "plan: revision_sentinel line absent (implement-only)"
else
  common_test_fail "plan: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 5: Parity -- implement phase, no continuation, no territory
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 5: implement phase parity (no continuation, no territory)"
run_sut implement --clean --seq 5
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "plan_path: ${TASK_DIR_REL}/plans/01_fixture-plan.md" "implement: plan_path resolved (sort -V, latest)"
  assert_contains "$content" "revision_sentinel: ${FIXTURE}/${TASK_DIR_REL}/.plan-revised.json" "implement: revision_sentinel line present with the expected absolute path"
  assert_contains "$content" "context/patterns/plan-revision-notification.md" "implement: revision_sentinel pointer prose names the pattern file"
  assert_contains "$content" "## Continuation" "implement: continuation section present"
  if grep -A4 "## Continuation" "$LAST_DISPATCH_FILE" | grep -q "^null$"; then
    common_test_pass "implement: continuation is null when no handoff file exists"
  else
    common_test_fail "implement: expected null continuation, got: $(grep -A4 '## Continuation' "$LAST_DISPATCH_FILE")"
  fi
  assert_not_contains "$content" "## Territory" "implement (no --territory): territory section absent"
  assert_contains "$content" "## Issue Log" "implement: Issue Log section present (unconditional)"
  assert_contains "$content" "context/formats/issue-log.md" "implement: Issue Log points at the format doc"
else
  common_test_fail "implement (no continuation): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 6: Parity -- implement phase, continuation present (both accepted forms), --hard +
# --territory (territory.md appended, phase mission's hard_contracts_block)
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 6: implement phase, continuation (flat form) + --hard + --territory"
cat > "$FIXTURE/${TASK_DIR_REL}/.orchestrator-handoff.json" <<'EOF'
{"continuation_path": "/abs/path/to/predecessor-handoff.json", "blockers": []}
EOF
territory_json='{"owned_files":"phase 1 files","read_only_files":[],"forbidden_files":[],"concurrency_note":"test"}'
run_sut implement --seq 6 --hard --clean --territory "$territory_json"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "/abs/path/to/predecessor-handoff.json" "implement: continuation (flat form) resolved and normalized"
  assert_contains "$content" '"orchestrator_mode":true' "implement: continuation normalized to {handoff_path, orchestrator_mode: true}"
  assert_contains "$content" "## Territory" "implement (--territory): territory section present"
  assert_contains "$content" "phase 1 files" "implement: territory JSON carried through opaque, not reconstructed"
  assert_contains "$content" "<hard-mode-contracts>" "implement (--hard): hard-contracts block present"
  assert_contains "$content" "context/contracts/territory.md" "implement (--hard, territory set): territory.md appended to core_contracts"
  assert_contains "$content" "context/contracts/anti-analysis.md" "implement (--hard): anti-analysis.md present (core_contracts baseline)"
  assert_contains "$content" "context/contracts/recovery.md" "implement (--hard): recovery.md present (core_contracts baseline)"
else
  common_test_fail "implement (continuation flat + hard + territory): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

common_test_info "Group 6b: implement phase, continuation (deprecated nested form)"
cat > "$FIXTURE/${TASK_DIR_REL}/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": {"handoff_path": "/abs/path/to/nested-handoff.json"}, "blockers": []}
EOF
run_sut implement --clean --seq 6b
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "/abs/path/to/nested-handoff.json" "implement: continuation (deprecated nested form) still accepted"
else
  common_test_fail "implement (continuation nested form): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
rm -f "$FIXTURE/${TASK_DIR_REL}/.orchestrator-handoff.json"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 6c: --phase-number (hard mode's per-phase dispatch, H1) -- Phase Mission section, and
# absence from every base-mode / no-flag call.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 6c: --phase-number adds a Phase Mission section; absent without the flag"
cat > "$FIXTURE/${TASK_DIR_REL}/.orchestrator-handoff.json" <<'EOF'
{"status": "partial", "phases_completed": 2, "phases_total": 5, "blockers": []}
EOF
run_sut implement --seq 6c --hard --clean --phase-number 3
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Phase Mission" "phase-number: Phase Mission section present"
  assert_contains "$content" "Implement phase 3 only" "phase-number: mission names the exact phase number"
  assert_contains "$content" "PHASES COMPLETED: 2 of 5" "phase-number: phases_completed/phases_total read from the handoff"
else
  common_test_fail "phase-number: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# No handoff at all (first cycle for this task) -- defaults to 0 of 0, matching single-task
# Stage 4's H1 branch's own defaults.
rm -f "$FIXTURE/${TASK_DIR_REL}/.orchestrator-handoff.json"
run_sut implement --seq 6c2 --hard --clean --phase-number 1
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "PHASES COMPLETED: 0 of 0" "phase-number: absent handoff defaults phases_completed/phases_total to 0/0"
else
  common_test_fail "phase-number (no handoff): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Base-mode / no-flag call: never emits a Phase Mission section.
run_sut implement --seq 6c3 --clean
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "## Phase Mission" "phase-number: absent from a call with no --phase-number"
else
  common_test_fail "phase-number (absent flag): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
rm -f "$FIXTURE/${TASK_DIR_REL}/.orchestrator-handoff.json"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 7: Anti-drift -- the continuation-pointer resolution is a SHARED helper, not two
# independently hand-copied jq expressions. Structural check: both this SUT and
# orchestrate-triage-classify.sh source the same library file (scripts/lib/continuation-pointer-lib.sh)
# rather than each carrying their own inline jq.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 7: anti-drift -- shared continuation-pointer-lib.sh, not hand-copied jq"
if grep -q "continuation-pointer-lib.sh" "$SUT"; then
  common_test_pass "orchestrate-build-dispatch.sh sources the shared continuation-pointer-lib.sh"
else
  common_test_fail "orchestrate-build-dispatch.sh does not reference continuation-pointer-lib.sh -- drift risk"
fi
if grep -q "continuation-pointer-lib.sh" "$TRIAGE_CLASSIFY"; then
  common_test_pass "orchestrate-triage-classify.sh sources the shared continuation-pointer-lib.sh"
else
  common_test_fail "orchestrate-triage-classify.sh does not reference continuation-pointer-lib.sh -- drift risk"
fi
# shellcheck disable=SC1090
source "$CONT_LIB"
tmp_handoff="$(mktemp)"
echo '{"continuation_path": "/x/y.json", "blockers": []}' > "$tmp_handoff"
lib_result="$(resolve_continuation_pointer "$tmp_handoff")"
if [ "$lib_result" = '{"handoff_path":"/x/y.json","orchestrator_mode":true}' ]; then
  common_test_pass "shared helper resolve_continuation_pointer normalizes the flat form correctly (single implementation both scripts call)"
else
  common_test_fail "shared helper resolve_continuation_pointer returned unexpected shape: $lib_result"
fi
rm -f "$tmp_handoff"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 8: Negative -- --model unset never emits the literal string "null"
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 8: negative -- model emptiness, not the string null"
run_sut research --clean --seq 8
if echo "$LAST_STDOUT" | jq -e '.model == "" and (.model != "null")' >/dev/null 2>&1; then
  common_test_pass "model field is empty string, never the literal \"null\", when --model is unset"
else
  common_test_fail "model field shape wrong: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 9: --compare -- the dispatch file's Identity section gains a single `compare_flag: true`
# line ONLY when --compare is passed; a no-flag dispatch file is byte-identical to one built
# without this flag's support at all.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 9: --compare emits compare_flag: true ONLY when passed (byte-identity otherwise)"
run_sut implement --clean --seq 9 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_no_compare="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_no_compare" "compare_flag:" "implement (no --compare): compare_flag line absent"
  cp "$LAST_DISPATCH_FILE" "$WORKDIR/dispatch-no-compare.md"
else
  common_test_fail "implement (no --compare): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut implement --clean --seq 9 --dispatch-start-ts 1234567890 --compare
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_compare="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_compare" "- compare_flag: true" "implement (--compare): compare_flag: true line present"
  if diff -q "$WORKDIR/dispatch-no-compare.md" "$LAST_DISPATCH_FILE" >/dev/null 2>&1; then
    common_test_fail "implement (--compare): expected a diff against the no-flag dispatch file, got none"
  else
    diff_line_count="$(diff "$WORKDIR/dispatch-no-compare.md" "$LAST_DISPATCH_FILE" | grep -c '^>')"
    if [ "$diff_line_count" -eq 1 ]; then
      common_test_pass "implement (--compare): differs from the no-flag dispatch file by exactly one added line"
    else
      common_test_fail "implement (--compare): expected exactly 1 added line vs. no-flag dispatch file, got $diff_line_count"
    fi
  fi
else
  common_test_fail "implement (--compare): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# The SUT itself is phase-agnostic for --compare (it just records whatever it was told) --
# implement-only scoping is a CALLER-side decision (orchestrate-cycle-plan.sh only ever passes
# --compare to this script for an implement-phase candidate; SKILL.md's own single-task dispatch
# sites only add --compare at the three implement dispatch sites). So an explicit --compare
# passed directly to the SUT for phase=research DOES emit the line -- that scoping is exercised
# in orchestrate-cycle-plan.sh's own test suite, not here.
run_sut research --clean --seq 9 --compare
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_research_compare="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_research_compare" "- compare_flag: true" "research (--compare passed explicitly): SUT itself is phase-agnostic and still records compare_flag: true (implement-only scoping is a caller-side decision, tested in orchestrate-cycle-plan.sh's own suite)"
else
  common_test_fail "research (--compare): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 10: .decisions.json read path -- absent (byte-identical), present-and-empty (no section),
# present-with-entries (## Prior Decisions section emitted, content faithful).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 10: .decisions.json read path"

DECISIONS_FILE="$FIXTURE/${TASK_DIR_REL}/.decisions.json"

# Case A: absent file -- byte-identical to a dispatch built before this feature existed (no
# .decisions.json ever written in this fixture up to this point).
rm -f "$DECISIONS_FILE"
run_sut implement --clean --seq 10 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_absent="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_absent" "## Prior Decisions" "decisions absent: no Prior Decisions section"
  cp "$LAST_DISPATCH_FILE" "$WORKDIR/dispatch-no-decisions.md"
else
  common_test_fail "decisions absent: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case B: present-and-empty file -- still no section, and still byte-identical to the absent case
# (an empty array is not a reason to change the rendered dispatch file at all).
echo '[]' > "$DECISIONS_FILE"
run_sut implement --clean --seq 10 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_empty="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_empty" "## Prior Decisions" "decisions present-and-empty: no Prior Decisions section"
  if diff -q "$WORKDIR/dispatch-no-decisions.md" "$LAST_DISPATCH_FILE" >/dev/null 2>&1; then
    common_test_pass "decisions present-and-empty: byte-identical to the absent-file dispatch"
  else
    common_test_fail "decisions present-and-empty: expected byte-identical output to the absent-file dispatch, got a diff"
  fi
else
  common_test_fail "decisions present-and-empty: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case C: present-with-entries -- ## Prior Decisions section emitted, content faithful to the
# question/answer/cycle/timestamp fields.
cat > "$DECISIONS_FILE" <<'EOF'
[
  {
    "question": "Which logging backend should the new metrics pipeline use?",
    "answer": "Use the existing structured-logging module; do not add a new dependency.",
    "cycle": 3,
    "timestamp": "2026-09-08T04:00:00Z"
  }
]
EOF
run_sut implement --clean --seq 10 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_entries="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_entries" "## Prior Decisions" "decisions present-with-entries: Prior Decisions section present"
  assert_contains "$content_entries" "Which logging backend should the new metrics pipeline use?" "decisions present-with-entries: question text present"
  assert_contains "$content_entries" "Use the existing structured-logging module" "decisions present-with-entries: answer text present"
  assert_contains "$content_entries" "cycle 3" "decisions present-with-entries: cycle number present"
  assert_contains "$content_entries" "2026-09-08T04:00:00Z" "decisions present-with-entries: timestamp present"
  # VERIFY item 4: this fixture's entry carries only the four legacy fields (no
  # description_fingerprint) -- it must render without error and UNMARKED, pinned by an explicit
  # negative assertion rather than merely implied by the absence of a failure.
  assert_not_contains "$content_entries" "POTENTIALLY SUPERSEDED" "VERIFY item 4: an entry lacking description_fingerprint renders unmarked"
else
  common_test_fail "decisions present-with-entries: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# VERIFY item 1: an entry whose description_fingerprint matches the fixture's CURRENT description
# renders with no marker and today's unconditional intro -- diff -q identical to the Case C
# (no-fingerprint) dispatch above, since a matching fingerprint and an absent fingerprint are
# observably identical outcomes (Decision 4: a render where every entry matches, or carries no
# field, emits the unconditional three-line intro byte for byte).
fixture_description="Fixture task description for orchestrate-build-dispatch.sh test suite -- exercises every gatherer."
matching_fp="$(printf '%s' "$fixture_description" | sha256sum | awk '{print $1}')"
cat > "$DECISIONS_FILE" <<EOF
[
  {
    "question": "Which logging backend should the new metrics pipeline use?",
    "answer": "Use the existing structured-logging module; do not add a new dependency.",
    "cycle": 3,
    "timestamp": "2026-09-08T04:00:00Z",
    "description_fingerprint": "${matching_fp}"
  }
]
EOF
run_sut implement --clean --seq 10 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_matching="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_matching" "POTENTIALLY SUPERSEDED" "VERIFY item 1: matching-fingerprint entry renders with no marker"
  assert_contains "$content_matching" "Treat these as settled — do not" "VERIFY item 1: unconditional intro present"
  if diff -q <(printf '%s\n' "$content_entries") <(printf '%s\n' "$content_matching") >/dev/null 2>&1; then
    common_test_pass "VERIFY item 1: matching-fingerprint dispatch is diff -q identical to the no-fingerprint (Case C) dispatch"
  else
    common_test_fail "VERIFY item 1: expected byte-identical rendering to Case C, got a diff"
  fi
else
  common_test_fail "VERIFY item 1: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# VERIFY item 2: an entry's description_fingerprint was computed against an EARLIER description;
# the fixture's state.json description is then changed (simulating an operator description edit
# after the decision was answered). The earlier entry renders marked POTENTIALLY SUPERSEDED, the
# section intro switches to the conditional form, the entry's own
# question/answer/cycle/timestamp text stays fully present (NON-GOAL: nothing suppressed), and a
# SECOND entry whose fingerprint matches the new current description is NOT marked.
earlier_fp="$matching_fp"
new_description="Fixture task description for orchestrate-build-dispatch.sh test suite -- exercises every gatherer. SCOPE WIDENED, operator decision."
changed_fp="$(printf '%s' "$new_description" | sha256sum | awk '{print $1}')"
cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "researched",
      "description": "${new_description}",
      "next_artifact_number": 2,
      "artifacts": [
        {"type": "report", "path": "${TASK_DIR_REL}/reports/01_fixture-report.md", "summary": "fixture report"}
      ]
    }
  ]
}
EOF
cat > "$DECISIONS_FILE" <<EOF
[
  {
    "question": "Which logging backend should the new metrics pipeline use?",
    "answer": "Use the existing structured-logging module; do not add a new dependency.",
    "cycle": 3,
    "timestamp": "2026-09-08T04:00:00Z",
    "description_fingerprint": "${earlier_fp}"
  },
  {
    "question": "Should the markdown corpus be included in scope?",
    "answer": "Yes, keep it in scope going forward.",
    "cycle": 5,
    "timestamp": "2026-09-09T04:00:00Z",
    "description_fingerprint": "${changed_fp}"
  }
]
EOF
run_sut implement --clean --seq 10 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_mismatch="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_mismatch" "POTENTIALLY SUPERSEDED" "VERIFY item 2: mismatching entry renders with the marker"
  assert_contains "$content_mismatch" "Treat an **unmarked** answer as" "VERIFY item 2: conditional intro fires"
  assert_contains "$content_mismatch" "Which logging backend should the new metrics pipeline use?" "VERIFY item 2: mismatched entry's question text still fully present"
  assert_contains "$content_mismatch" "Use the existing structured-logging module" "VERIFY item 2: mismatched entry's answer text still fully present"
  assert_contains "$content_mismatch" "cycle 3" "VERIFY item 2: mismatched entry's cycle still fully present"
  assert_contains "$content_mismatch" "Should the markdown corpus be included in scope?" "VERIFY item 2: matching second entry's question text present"
  assert_contains "$content_mismatch" "Yes, keep it in scope going forward." "VERIFY item 2: matching second entry's answer text present"
  # Count only the PER-ENTRY marker line, not the section's own conditional intro prose (which
  # also contains the substring "POTENTIALLY SUPERSEDED" once, unconditionally, whenever
  # any_superseded is true) -- "since this answer was recorded" is unique to the per-entry line.
  marker_count="$(grep -c "since this answer was recorded" "$LAST_DISPATCH_FILE")"
  if [ "$marker_count" -eq 1 ]; then
    common_test_pass "VERIFY item 2: exactly one per-entry POTENTIALLY SUPERSEDED marker (the matching second entry is unmarked)"
  else
    common_test_fail "VERIFY item 2: expected exactly 1 per-entry marker occurrence, got $marker_count"
  fi
else
  common_test_fail "VERIFY item 2: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Restore the original single-description fixture state for any suite appended after this one
# (same restore convention Group 11 uses after its own state.json mutation).
build_fixture
rm -f "$DECISIONS_FILE"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 10b: optional `obligation` field rendering -- an entry carrying it gets an inline
# `Obligation: ...` line and the receiving-agent instruction is emitted exactly once; an entry
# without it renders exactly as Group 10 already pinned; the two features (obligation,
# POTENTIALLY SUPERSEDED) coexist without interfering with each other or with the existing
# heading/preamble wording.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 10b: optional obligation field rendering"

# Case A: a single entry carrying `obligation` (no description_fingerprint) renders the
# Obligation line verbatim and the receiving-agent instruction exactly once.
cat > "$DECISIONS_FILE" <<'EOF'
[
  {
    "question": "Phase 2 needs a result Phase 4 is supposed to produce. Merge or reorder?",
    "answer": "Reorder: run Phase 4 before Phase 2.",
    "cycle": 5,
    "timestamp": "2026-09-09T12:00:00Z",
    "obligation": "Phase 2's constancy obligation is discharged once Phase 4 runs first."
  }
]
EOF
run_sut implement --clean --seq 10 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_obligation="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_obligation" "Obligation: Phase 2's constancy obligation is discharged once Phase 4 runs first." \
    "obligation-rendering: Obligation line renders the field's text verbatim"
  instruction_count="$(grep -c "verify the route actually" "$LAST_DISPATCH_FILE")"
  if [ "$instruction_count" -eq 1 ]; then
    common_test_pass "obligation-rendering: receiving-agent instruction appears exactly once"
  else
    common_test_fail "obligation-rendering: expected exactly 1 instruction occurrence, got $instruction_count"
  fi
  assert_contains "$content_obligation" "do NOT re-ask the original question above" "obligation-rendering: instruction forbids re-asking"
else
  common_test_fail "obligation-rendering: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case B: a decisions file whose entries all lack `obligation` renders byte-identical to the
# plain legacy-entry dispatch Group 10 Case C already captured in $content_entries (same fixture
# state, same entry shape -- re-running produces the identical document), and the
# receiving-agent instruction is absent -- same byte-identical-diff technique Group 10 Case B
# already uses against the absent-file dispatch, applied here to the no-obligation case.
cat > "$DECISIONS_FILE" <<'EOF'
[
  {
    "question": "Which logging backend should the new metrics pipeline use?",
    "answer": "Use the existing structured-logging module; do not add a new dependency.",
    "cycle": 3,
    "timestamp": "2026-09-08T04:00:00Z"
  }
]
EOF
run_sut implement --clean --seq 10 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_no_obligation="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_no_obligation" "Obligation:" "obligation-omission: no Obligation line when the field is absent"
  assert_not_contains "$content_no_obligation" "verify the route actually" "obligation-omission: receiving-agent instruction absent"
  if diff -q <(printf '%s\n' "$content_entries") <(printf '%s\n' "$content_no_obligation") >/dev/null 2>&1; then
    common_test_pass "obligation-omission: byte-identical to Group 10 Case C's pre-obligation-feature rendering"
  else
    common_test_fail "obligation-omission: expected byte-identical rendering to Group 10 Case C, got a diff"
  fi
else
  common_test_fail "obligation-omission: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case C: obligation and POTENTIALLY SUPERSEDED coexist without interfering, and the existing
# heading string / both preamble forms still render verbatim alongside an obligation-bearing
# entry. Three entries: a plain legacy entry (unmarked, no obligation), an obligation-only entry
# (no fingerprint, unmarked), and an obligation entry whose fingerprint mismatches the CURRENT
# description (marked POTENTIALLY SUPERSEDED as well as carrying its Obligation line).
coexist_mismatch_fp="0000000000000000000000000000000000000000000000000000000000000000"
cat > "$DECISIONS_FILE" <<EOF
[
  {
    "question": "Plain legacy question with no optional fields",
    "answer": "Plain legacy answer",
    "cycle": 1,
    "timestamp": "2026-09-08T04:00:00Z"
  },
  {
    "question": "Obligation-only question, no fingerprint",
    "answer": "Obligation-only answer",
    "cycle": 2,
    "timestamp": "2026-09-08T05:00:00Z",
    "obligation": "Obligation-only text, unmarked."
  },
  {
    "question": "Obligation question with a mismatching fingerprint",
    "answer": "Obligation-and-superseded answer",
    "cycle": 3,
    "timestamp": "2026-09-08T06:00:00Z",
    "description_fingerprint": "${coexist_mismatch_fp}",
    "obligation": "Obligation-and-superseded text, marked."
  }
]
EOF
run_sut implement --clean --seq 10 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_coexist="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_coexist" "## Prior Decisions" "coexistence: heading string unchanged"
  assert_contains "$content_coexist" "Treat an **unmarked** answer as" "coexistence: conditional (superseded-variant) preamble fires verbatim"
  assert_contains "$content_coexist" "Obligation: Obligation-only text, unmarked." "coexistence: obligation-only entry renders its Obligation line"
  assert_contains "$content_coexist" "Obligation: Obligation-and-superseded text, marked." "coexistence: obligation-and-superseded entry renders its Obligation line"
  assert_contains "$content_coexist" "POTENTIALLY SUPERSEDED" "coexistence: the mismatching entry still renders the marker alongside its Obligation line"
  instruction_count_coexist="$(grep -c "verify the route actually" "$LAST_DISPATCH_FILE")"
  if [ "$instruction_count_coexist" -eq 1 ]; then
    common_test_pass "coexistence: receiving-agent instruction appears exactly once even with two obligation-bearing entries"
  else
    common_test_fail "coexistence: expected exactly 1 instruction occurrence, got $instruction_count_coexist"
  fi
else
  common_test_fail "coexistence: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Regression fixture, polarity one (the cited incident shape): a recorded answer whose route does
# not discharge its stated obligation, in a task directory that already holds a plan whose own
# findings state the contrary dependency. This pins what the chosen mechanism actually surfaces
# -- the dispatch file carries the named obligation and the verify-before-you-start instruction,
# so the receiving agent is handed both the claim and the duty to check it. It does NOT, and
# cannot, prove the composer adjudicates the claim -- the composer deliberately does not; see
# "Owner ruling -- split by capability" in context/formats/report-format.md. This case protects
# the propagation path only.
cat > "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md" <<'EOF'
# Fixture plan

### Phase 1: Fixture phase [NOT STARTED]

**Finding**: Phase A's own obligation requires a constancy property that is itself Phase C's
goal, while Phase C derives its result from Phases A and B -- the three phases are mutually
circular as decomposed. This finding was recorded before any route was chosen.
EOF
cat > "$DECISIONS_FILE" <<'EOF'
[
  {
    "question": "Phase A and Phase C appear circular. Merge the phases, or run Phase C before Phase A?",
    "answer": "Run Phase C before Phase A.",
    "cycle": 2,
    "timestamp": "2026-09-08T07:00:00Z",
    "obligation": "Running Phase C first discharges Phase A's constancy obligation."
  }
]
EOF
run_sut implement --clean --seq 10 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_regression1="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_regression1" "Obligation: Running Phase C first discharges Phase A's constancy obligation." \
    "regression polarity one: the dispatch carries the route's named obligation verbatim"
  assert_contains "$content_regression1" "verify the route actually" "regression polarity one: the dispatch carries the verify-before-you-start instruction"
  assert_contains "$content_regression1" "do NOT re-ask the original question above" "regression polarity one: the dispatch forbids re-asking, directing a NEW question instead"
else
  common_test_fail "regression polarity one: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
# Restore the fixture plan to its original content for any suite appended after this one.
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md"

# Regression fixture, polarity two (the mirror shape): this polarity -- an option set presented as
# open when its alternatives are already structurally excluded by the task's own artifacts --
# never reaches .decisions.json at all (it is caught, if at all, before any question is raised),
# so no schema-side fixture in THIS suite can express it. The durable carrier is the contract
# prose itself; this is a structural assertion over that file, not a dispatch-rendering case.
contract_file_for_mirror_polarity="$REPO_ROOT/agent-system/extensions/core/context/standards/user-decision-contract.md"
if [ -f "$contract_file_for_mirror_polarity" ]; then
  contract_text="$(cat "$contract_file_for_mirror_polarity")"
  assert_contains "$contract_text" "mirror-polarity self-check" "regression polarity two: user-decision-contract.md states the proposal-time structural-exclusion self-check"
  assert_contains "$contract_text" "structurally excluded" "regression polarity two: the self-check names structural exclusion by the task's own artifacts"
else
  common_test_fail "regression polarity two: $contract_file_for_mirror_polarity not found"
fi

# Restore the original single-description fixture state for any suite appended after this one.
build_fixture
rm -f "$DECISIONS_FILE"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 11: Phase 5 (artifact-based admission) -- the plan branch's existing_plan_path/
# revision_reason rendering (reviser-agent.md's own Stage 1/2 field names), and a pin test that
# a plan dispatch names the NEWEST report after several research rounds (same-type artifact
# supersession -- context/reference/state-management-schema.md's "Artifacts Are Append-Only"
# section -- means the state.json artifacts array holds exactly one report entry at a time, so
# this pins that `.[0].path` already resolves correctly by construction; change code only if
# this fails).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 11: existing_plan_path/revision_reason rendering, newest-report pin"

# Case A: plan phase WITH an existing plan (the fixture's default state already seeds
# ${TASK_DIR_REL}/plans/01_fixture-plan.md) -- both new lines render, using the exact field
# names agents/reviser-agent.md's own Stage 1 expects.
run_sut plan --clean --seq 11
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "existing_plan_path: ${TASK_DIR_REL}/plans/01_fixture-plan.md" "plan (existing plan present): existing_plan_path renders with the newest plan's path"
  assert_contains "$content" "revision_reason: forced --plan round" "plan (existing plan present): revision_reason renders"
else
  common_test_fail "plan (existing plan present): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case B: plan phase with NO existing plan -- neither line renders (the ordinary planner-agent
# path stays byte-for-byte unchanged). Temporarily relocate the fixture's plan file.
mv "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md" "$WORKDIR/01_fixture-plan.md.setaside"
run_sut plan --clean --seq 11
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "existing_plan_path" "plan (no plan present): existing_plan_path line absent"
  assert_not_contains "$content" "revision_reason" "plan (no plan present): revision_reason line absent"
else
  common_test_fail "plan (no plan present): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
mv "$WORKDIR/01_fixture-plan.md.setaside" "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md"

# Case C: newest-report pin -- simulate the state AFTER a second research round under real
# same-type supersession semantics (the round-1 report's artifact entry is REMOVED, not merely
# appended alongside): state.json's artifacts array holds ONLY the round-2 report. A plan
# dispatch must name round-2's path, not round-1's.
printf '# Fixture report round 2\n' > "$FIXTURE/${TASK_DIR_REL}/reports/02_fixture-report-round2.md"
cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "researched",
      "description": "Fixture task description for orchestrate-build-dispatch.sh test suite -- exercises every gatherer.",
      "next_artifact_number": 3,
      "artifacts": [
        {"type": "report", "path": "${TASK_DIR_REL}/reports/02_fixture-report-round2.md", "summary": "fixture report round 2"}
      ]
    }
  ]
}
EOF
run_sut plan --clean --seq 11
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "research_artifact: ${TASK_DIR_REL}/reports/02_fixture-report-round2.md" "plan dispatch after two research rounds names the NEWEST report (round 2, not round 1)"
  assert_not_contains "$content" "01_fixture-report.md" "plan dispatch after two research rounds does NOT name the superseded round-1 report"
else
  common_test_fail "newest-report pin: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
# Restore the original single-report fixture state for any suite appended after this one.
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 12: <deploy-freshness-context> injection -- present for a stale fixture extension, absent
# (byte-identical to a clean build) when nothing is stale. Reuses the SAME
# skill_deploy_freshness_stale_names helper skill-base.sh's skill_preflight_update calls (see
# that function's own Group 4b coverage in test-skill-base-lifecycle.sh); this suite is under
# test for the SEPARATE injection/gating logic in orchestrate-build-dispatch.sh's own Stage 3.5,
# not the underlying comparison algorithm again.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 12: <deploy-freshness-context> injection (stale vs. clean)"

# build_stale_extensions_json <fixture_root>: fabricates a `.claude-extensions.json` at the
# fixture root recording a "fixtureext" entry whose source_dir/source_git_head pair is
# genuinely STALE (a throwaway one-file scratch git repo advanced past the recorded head) --
# same shape as test-deploy-freshness.sh's own STALE case, reimplemented locally here.
build_stale_extensions_json() {
  local fixture_root="$1"
  local src_repo="$WORKDIR/g12-source-repo"
  rm -rf "$src_repo"
  mkdir -p "$src_repo"
  git init -q "$src_repo"
  git -C "$src_repo" config user.email "test@example.com"
  git -C "$src_repo" config user.name "Test"
  echo "v1" > "$src_repo/f.txt"
  git -C "$src_repo" add f.txt
  git -C "$src_repo" commit -q -m "initial"
  local head_v1
  head_v1="$(git -C "$src_repo" log -1 --format=%H -- f.txt)"
  cat > "$fixture_root/.claude-extensions.json" <<EOF
{"version":"1.0.0","extensions":{"fixtureext":{"version":"1.0.0","source_dir":"${src_repo}","source_git_head":"${head_v1}"}}}
EOF
  echo "v2" > "$src_repo/f.txt"
  git -C "$src_repo" add f.txt
  git -C "$src_repo" commit -q -m "v2 -- makes the recorded head stale"
}

# Case A: a stale extension present -> block appears, names the extension, states the
# partial-staleness caveat and the redeploy-not-hand-patch remedy.
build_stale_extensions_json "$FIXTURE"
run_sut implement --clean --seq 12
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "<deploy-freshness-context>" "stale fixture: <deploy-freshness-context> block present"
  assert_contains "$content" "fixtureext" "stale fixture: block names the stale extension"
  assert_contains "$content" "does NOT mean the tree is current" "stale fixture: partial-staleness caveat present"
  assert_contains "$content" "Do NOT hand-patch" "stale fixture: hand-patch prohibition present"
  assert_contains "$content" "deploy-headless.sh" "stale fixture: redeploy remedy present"
else
  common_test_fail "Group 12 stale case: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
# Snapshot the CONTENT to a separate file -- both run_sut calls in this group use the same
# task/seq, so the dispatch file path itself is reused and overwritten by the next call; only a
# copy of the bytes survives the second run_sut invocation below.
STALE_DISPATCH_FILE="$WORKDIR/g12-stale-dispatch.md"
cp "$LAST_DISPATCH_FILE" "$STALE_DISPATCH_FILE"

# Case B: no .claude-extensions.json at all -> block absent, and the rest of the dispatch file is
# byte-identical to the stale-case build modulo exactly the freshness block (proves the injection
# is a pure addition, not a reformatting of anything else).
rm -f "$FIXTURE/.claude-extensions.json"
run_sut implement --clean --seq 12
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "<deploy-freshness-context>" "clean fixture: <deploy-freshness-context> block absent"
  if diff -q \
      <(sed -E 's/dispatch_seq: [0-9]+//' "$STALE_DISPATCH_FILE") \
      <(sed -E 's/dispatch_seq: [0-9]+//' "$LAST_DISPATCH_FILE") \
      >/dev/null 2>&1; then
    common_test_fail "clean fixture: dispatch file unexpectedly byte-identical to the stale one (the block never rendered any content in either case -- fixture broken)"
  else
    diff_line_count=$(diff <(sed -E 's/dispatch_seq: [0-9]+//' "$STALE_DISPATCH_FILE") <(sed -E 's/dispatch_seq: [0-9]+//' "$LAST_DISPATCH_FILE") | grep -c '^[<>]')
    if [ "$diff_line_count" -eq 7 ]; then
      common_test_pass "clean fixture: differs from the stale build by EXACTLY the 6-line injected block plus its blank-line separator (7 changed lines), nothing else"
    else
      common_test_fail "clean fixture: expected exactly 7 changed lines vs. the stale build (the block + separator), got $diff_line_count -- see $STALE_DISPATCH_FILE vs $LAST_DISPATCH_FILE"
    fi
  fi
else
  common_test_fail "Group 12 clean case: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Restore the original single-report fixture state (no .claude-extensions.json) for any suite
# appended after this one, and clean up the scratch source repo.
rm -rf "$WORKDIR/g12-source-repo"
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 13: base-mode --territory pointer (the task that carries concurrent-sibling territory
# into base-mode dispatch briefs) -- ## Territory + the territory.md pointer render in base mode
# (which never sees <hard-mode-contracts> at all), the pointer is likewise present for a hard-mode
# NON-implement phase (research/plan), the pointer is ABSENT for the one case where the contract
# is already pulled in elsewhere (hard_mode=true AND phase=implement), and a call with no
# --territory at all stays byte-identical to a pre-this-feature build (no pointer, no section).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 13: base-mode --territory pointer to context/contracts/territory.md"

sibling_territory_json='{"concurrent_siblings":[{"task_number":42,"phase":"implement","file_scope":null,"scope_declared":false,"scope_granularity":"undeclared","entries":[],"note":"No file_scope declared for this task -- it may touch any file in the repository."}],"concurrency_note":"test sibling note"}'

# Case A: base mode (no --hard), --territory set -- ## Territory present, pointer present,
# <hard-mode-contracts> absent (base mode never renders it, --hard was not passed at all).
run_sut implement --seq 13a --clean --territory "$sibling_territory_json"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Territory" "Case A (base mode, --territory): territory section present"
  assert_contains "$content" '"concurrent_siblings"' "Case A: sibling payload carried through opaque"
  assert_contains "$content" "Read context/contracts/territory.md (Cross-Task Territory section) before editing any file." "Case A: territory.md pointer present"
  assert_not_contains "$content" "<hard-mode-contracts>" "Case A: <hard-mode-contracts> absent in base mode"
else
  common_test_fail "Case A: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case B: hard mode, research phase, --territory set -- hard_contracts_block IS rendered (research
# has its own core_contracts list) but that list never includes territory.md (only the implement
# branch conditionally appends it), so the pointer must still appear here.
run_sut research --seq 13b --clean --hard --territory "$sibling_territory_json"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Territory" "Case B (hard mode, research, --territory): territory section present"
  assert_contains "$content" "<hard-mode-contracts>" "Case B: hard-contracts block present (research's own core_contracts)"
  assert_contains "$content" "Read context/contracts/territory.md (Cross-Task Territory section) before editing any file." "Case B: pointer present (research's core_contracts never lists territory.md)"
else
  common_test_fail "Case B: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case C: hard mode, implement phase, --territory set -- the ONE case where territory.md is
# already pulled in via core_contracts/<hard-mode-contracts>; the standalone pointer sentence must
# be absent (never duplicated).
run_sut implement --seq 13c --clean --hard --territory "$sibling_territory_json"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Territory" "Case C (hard mode, implement, --territory): territory section present"
  assert_contains "$content" "<hard-mode-contracts>" "Case C: hard-contracts block present"
  assert_contains "$content" "context/contracts/territory.md" "Case C: territory.md listed via core_contracts"
  assert_not_contains "$content" "Read context/contracts/territory.md (Cross-Task Territory section) before editing any file." "Case C: standalone pointer sentence absent (already covered by core_contracts)"
else
  common_test_fail "Case C: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case D (regression guard): no --territory at all -- byte-identical to Group 5's no-territory
# case; neither the section nor the pointer ever appears.
run_sut implement --seq 13d --clean
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "## Territory" "Case D (no --territory): territory section absent"
  assert_not_contains "$content" "context/contracts/territory.md" "Case D (no --territory): no territory.md reference anywhere"
else
  common_test_fail "Case D: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 14: wait-discipline pointer present in every dispatch -- the "## Wait Discipline" section
# (pointing at both context/patterns/external-process-wait.md and
# context/patterns/bounded-build-waiter.md) is UNCONDITIONAL, like "## User-Decision
# Contract": it must appear across the full base/--hard x research/plan/implement matrix, exactly
# once per dispatch file, and ahead of "## User-Decision Contract".
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 14: wait-discipline pointer present in every dispatch"

# Base mode: research, plan, implement.
run_sut research --clean --seq 14a
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Wait Discipline" "base research: Wait Discipline section present"
  assert_contains "$content" "context/patterns/external-process-wait.md" "base research: pointer to external-process-wait.md present"
  assert_contains "$content" "context/patterns/bounded-build-waiter.md" "base research: pointer to bounded-build-waiter.md present"
else
  common_test_fail "base research: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut plan --clean --seq 14b
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Wait Discipline" "base plan: Wait Discipline section present"
  assert_contains "$content" "context/patterns/external-process-wait.md" "base plan: pointer to external-process-wait.md present"
  assert_contains "$content" "context/patterns/bounded-build-waiter.md" "base plan: pointer to bounded-build-waiter.md present"
else
  common_test_fail "base plan: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut implement --clean --seq 14c
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Wait Discipline" "base implement: Wait Discipline section present"
  assert_contains "$content" "context/patterns/external-process-wait.md" "base implement: pointer to external-process-wait.md present"
  assert_contains "$content" "context/patterns/bounded-build-waiter.md" "base implement: pointer to bounded-build-waiter.md present"
else
  common_test_fail "base implement: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Hard mode: research, plan, implement.
run_sut research --clean --hard --seq 14d
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Wait Discipline" "hard research: Wait Discipline section present"
  assert_contains "$content" "context/patterns/external-process-wait.md" "hard research: pointer to external-process-wait.md present"
  assert_contains "$content" "context/patterns/bounded-build-waiter.md" "hard research: pointer to bounded-build-waiter.md present"
else
  common_test_fail "hard research: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut plan --clean --hard --seq 14e
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Wait Discipline" "hard plan: Wait Discipline section present"
  assert_contains "$content" "context/patterns/external-process-wait.md" "hard plan: pointer to external-process-wait.md present"
  assert_contains "$content" "context/patterns/bounded-build-waiter.md" "hard plan: pointer to bounded-build-waiter.md present"
else
  common_test_fail "hard plan: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut implement --clean --hard --seq 14f
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Wait Discipline" "hard implement: Wait Discipline section present"
  assert_contains "$content" "context/patterns/external-process-wait.md" "hard implement: pointer to external-process-wait.md present"
  assert_contains "$content" "context/patterns/bounded-build-waiter.md" "hard implement: pointer to bounded-build-waiter.md present"

  # Single-occurrence guard: the pointer must never be double-emitted (e.g. via a future
  # hard_contracts_block addition), even in the one mode/phase combination with the richest set
  # of conditionally-rendered sections.
  occurrence_count="$(grep -c "context/patterns/external-process-wait.md" "$LAST_DISPATCH_FILE")"
  if [ "$occurrence_count" -eq 1 ]; then
    common_test_pass "hard implement: external-process-wait.md pointer appears exactly once"
  else
    common_test_fail "hard implement: expected exactly 1 occurrence of the pointer, got $occurrence_count"
  fi

  bbw_occurrence_count="$(grep -c "context/patterns/bounded-build-waiter.md" "$LAST_DISPATCH_FILE")"
  if [ "$bbw_occurrence_count" -eq 1 ]; then
    common_test_pass "hard implement: bounded-build-waiter.md pointer appears exactly once"
  else
    common_test_fail "hard implement: expected exactly 1 occurrence of the pointer, got $bbw_occurrence_count"
  fi

  # Ordering guard: "## Wait Discipline" precedes "## User-Decision Contract" (both are
  # unconditional; Wait Discipline is written immediately before User-Decision Contract in the
  # SUT's write block).
  wait_line="$(grep -n "^## Wait Discipline$" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)"
  decision_line="$(grep -n "^## User-Decision Contract$" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)"
  if [ -n "$wait_line" ] && [ -n "$decision_line" ] && [ "$wait_line" -lt "$decision_line" ]; then
    common_test_pass "hard implement: Wait Discipline section precedes User-Decision Contract"
  else
    common_test_fail "hard implement: expected Wait Discipline ($wait_line) before User-Decision Contract ($decision_line)"
  fi
else
  common_test_fail "hard implement: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 15: <lean-readiness-context> injection -- absent without a lakefile (byte-identity),
# present (verbatim, before ## Wait Discipline) when a lakefile exists and the probe emits a
# block, present for a NON-lean4 task_type ("formal" -- the regression guard for the actual
# motivating incident this feature exists to fix), and absent (with no build failure) when the
# probe exits non-zero. A STUB probe is used throughout (never the real lean-extension probe),
# so this suite stays independent of lean-mcp-preflight-check.sh's own reachability/registration
# logic, which test-lean-mcp-preflight-check.sh already covers.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 15: <lean-readiness-context> injection (absent/present/non-lean4-task_type/failing-probe)"

LEAN_STUB_MARKER="STUB_LEAN_READINESS_MARKER_G15"

# install_lean_stub_probe BLOCK_OR_EMPTY EXIT_CODE -- deploys a stub lean-mcp-preflight-check.sh
# at the fixture's .claude/scripts/. On `--dispatch-block`, prints BLOCK_OR_EMPTY (verbatim, or
# nothing when empty) and exits EXIT_CODE. Signature-compatible with the real probe (accepts and
# ignores the 5 positional lifecycle-hook args alongside the flag).
install_lean_stub_probe() {
  local block="$1" exit_code="$2"
  mkdir -p "$FIXTURE/.claude/scripts"
  {
    echo '#!/usr/bin/env bash'
    echo 'for _a in "$@"; do'
    echo '  if [ "$_a" = "--dispatch-block" ]; then'
    if [ -n "$block" ]; then
      echo "    cat <<'STUB_BLOCK_EOF'"
      printf '%s\n' "$block"
      echo 'STUB_BLOCK_EOF'
    fi
    echo "    exit $exit_code"
    echo '  fi'
    echo 'done'
    echo "exit $exit_code"
  } > "$FIXTURE/.claude/scripts/lean-mcp-preflight-check.sh"
  chmod +x "$FIXTURE/.claude/scripts/lean-mcp-preflight-check.sh"
}

LEAN_STUB_BLOCK="<lean-readiness-context>
${LEAN_STUB_MARKER}
</lean-readiness-context>"

# Case 1 (absent): no lakefile at the fixture root at all -- the probe's own lakefile gate
# (and, with no stub installed yet, its own absence) both independently guarantee no block.
# This is the byte-identity guarantee: a non-Lean dispatch build is unaffected.
run_sut implement --seq 15
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "<lean-readiness-context>" "Case 1 (no lakefile): <lean-readiness-context> block absent"
else
  common_test_fail "Group 15 Case 1: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case 2 (present): a lakefile exists and the stub probe emits a known block on --dispatch-block.
# Asserts the block is present VERBATIM and positioned before "## Wait Discipline".
touch "$FIXTURE/lakefile.lean"
install_lean_stub_probe "$LEAN_STUB_BLOCK" 0
run_sut implement --seq 15
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "$LEAN_STUB_BLOCK" "Case 2 (lakefile + stub probe): block present verbatim"
  readiness_line=$(grep -n "<lean-readiness-context>" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)
  wait_line=$(grep -n "^## Wait Discipline" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)
  if [ -n "$readiness_line" ] && [ -n "$wait_line" ] && [ "$readiness_line" -lt "$wait_line" ]; then
    common_test_pass "Case 2: <lean-readiness-context> ($readiness_line) precedes ## Wait Discipline ($wait_line)"
  else
    common_test_fail "Case 2: expected <lean-readiness-context> before ## Wait Discipline; got readiness_line=$readiness_line wait_line=$wait_line"
  fi
else
  common_test_fail "Group 15 Case 2: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case 3 (non-lean4 task_type, "formal"): the SAME lakefile + stub probe from Case 2, but the
# fixture task's task_type is temporarily switched to "formal" -- the exact motivating incident
# (a hooks.preflight registration keyed on task_type cannot reach this; the unconditional call
# from orchestrate-build-dispatch.sh, gated only by the probe's own lakefile detection, can).
cp "$FIXTURE/specs/state.json" "$WORKDIR/g15-state-backup.json"
tmp_state=$(mktemp)
jq '.active_projects[0].task_type = "formal"' "$FIXTURE/specs/state.json" > "$tmp_state"
mv "$tmp_state" "$FIXTURE/specs/state.json"
run_sut implement --seq 15
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "$LEAN_STUB_BLOCK" "Case 3 (task_type=formal): block present -- regression guard for the motivating incident"
else
  common_test_fail "Group 15 Case 3: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
cp "$WORKDIR/g15-state-backup.json" "$FIXTURE/specs/state.json"

# Case 4 (failing probe): the stub now exits non-zero and prints nothing. Must produce no block
# AND no dispatch-build failure (exit 0, dispatch file still written) -- the WARN-never-BLOCK
# contract holding even when the probe itself is broken.
install_lean_stub_probe "" 1
run_sut implement --seq 15
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "<lean-readiness-context>" "Case 4 (failing probe, exit 1): block absent"
  common_test_pass "Case 4 (failing probe, exit 1): dispatch build still exits 0 (WARN-never-BLOCK contract holds even for a broken probe)"
else
  common_test_fail "Group 15 Case 4: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR) -- a failing probe must never break the dispatch build"
fi

# Restore the original fixture state (no lakefile, no probe script, original task_type) for any
# suite appended after this one.
rm -f "$FIXTURE/lakefile.lean" "$FIXTURE/.claude/scripts/lean-mcp-preflight-check.sh"
rm -f "$WORKDIR/g15-state-backup.json"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 16: the two-cycle push-consent non-inheritance test (context/standards/
# push-consent-relay.md's ".decisions.json Replay Hazard" section, proven executable). $FIXTURE
# itself has no git repo of its own (it exists only to drive the dispatch-builder SUT -- see the
# ISOLATION CONTRACT at the top of this file), so this group uses TWO deliberately separate
# harnesses: $FIXTURE for the dispatch-text half (via run_sut, as every other group here), and a
# throwaway git repo + bare remote for the guard half (hooks/guard-git-push.sh has no dependency
# on dispatch files at all -- that decoupling is exactly the property under test).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 16: two-cycle push-consent non-inheritance"

GUARD_HOOK="$SCRIPT_DIR/../../hooks/guard-git-push.sh"

# Cycle N: record the push Q&A in .decisions.json, exactly as Move 4's batched relay would after
# a push-class user_decision was answered YES (per push-consent-relay.md, the answer text is
# informational -- "the user was told to run /please push ..." -- never an authorization).
cat > "$DECISIONS_FILE" <<'EOF'
[
  {
    "question": "This task's sanctioned endpoint is pushing feature-x to origin (a1b2c3d, 3 commits ahead, no force). May I request authorization?",
    "answer": "Grant via /please push origin feature-x (a1b2c3d, 3 commits ahead, no force)",
    "cycle": 1,
    "timestamp": "2026-09-29T23:54:31Z"
  }
]
EOF

# Cycle N+1: build the next dispatch for the same task and confirm the push Q&A is rendered
# verbatim into "## Prior Decisions" -- this IS the inheritance the hazard describes; the test
# proves it is harmless, not that it doesn't happen.
run_sut implement --clean --seq 16 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g16="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_g16" "## Prior Decisions" "two-cycle: cycle N+1 dispatch renders Prior Decisions"
  assert_contains "$content_g16" "Grant via /please push origin feature-x" "two-cycle: the exact /please line the human was told is rendered verbatim into cycle N+1's dispatch"
else
  common_test_fail "two-cycle: SUT did not exit 0 building cycle N+1's dispatch (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Now prove that inheriting this text grants nothing: a fresh git repo + bare remote, matching
# the exact (remote, ref) the relayed text names, with NO grant file (cycle N's "push" never
# actually happened -- the human never typed /please, which is the common and safe outcome this
# hazard must not silently break). guard-git-push.sh must block, because it never reads
# .decisions.json or any dispatch file at all -- it only ever consults specs/.push-grant/.
G16_REPO="$WORKDIR/g16-repo"
G16_BARE="$WORKDIR/g16-bare.git"
rm -rf "$G16_REPO" "$G16_BARE"
git init -q --bare "$G16_BARE"
git init -q "$G16_REPO"
git -C "$G16_REPO" config user.email "test@example.com"
git -C "$G16_REPO" config user.name "Test Suite"
git -C "$G16_REPO" config init.defaultBranch master
echo "line one" > "$G16_REPO/tracked.txt"
git -C "$G16_REPO" add tracked.txt
git -C "$G16_REPO" commit -q -m "initial commit"
git -C "$G16_REPO" remote add origin "$G16_BARE"
git -C "$G16_REPO" checkout -q -b feature-x

export PUSH_GRANT_KEY_PATH="$WORKDIR/g16-push-grant.key"
export PUSH_GRANT_DIR="specs/.push-grant"

if [ -d "${G16_REPO}/specs/.push-grant" ] && [ -n "$(find "${G16_REPO}/specs/.push-grant" -maxdepth 1 -name 'grant-*.kv' 2>/dev/null)" ]; then
  common_test_fail "two-cycle: a grant file unexpectedly exists before any mint was performed"
else
  common_test_pass "two-cycle: no grant file exists in cycle N+1's state (cycle N's push never happened)"
fi

g16_code="$( ( cd "$G16_REPO" && jq -n --arg c "git push origin feature-x" '{tool_name:"Bash", tool_input:{command:$c}}' | bash "$GUARD_HOOK" ) >/dev/null 2>/dev/null; echo $? )"
if [ "$g16_code" -eq 2 ]; then
  common_test_pass "two-cycle: guard-git-push.sh blocks the exact push the inherited Prior Decisions text names -- the inherited text authorizes nothing"
else
  common_test_fail "two-cycle: expected exit 2 (blocked), got $g16_code -- the inherited decision text would otherwise be standing authorization, exactly the forbidden inference"
fi

# Sanity: the SAME (remote, ref) DOES succeed once a real /please mint happens, proving the
# block above is the grant check (not some unrelated failure masking a vacuous pass).
#
# MINT_HOOK is a deliberately optional, existence-guarded reference into the git extension
# (please-grant.sh moved there), resolved via common_test_resolve_subject's "deploy-tree-first"
# mode -- same mechanism GUARD_HOOK's own sibling push-grant-lib.sh dependency resolves through
# elsewhere in this suite -- so MINT_HOOK and GUARD_HOOK agree on deployed-vs-source-store under
# CORE_TEST_SUBJECT_MODE instead of MINT_HOOK silently preferring the deployed copy regardless:
# a stale deployed please-grant.sh/push-grant-lib.sh minting a grant that GUARD_HOOK's own
# (possibly source-store) push-grant-lib.sh copy then fails to verify is a cross-version
# mismatch this sub-check must not manufacture, not a real refusal. When NEITHER candidate
# resolves (the extension is not loaded/present), this core suite must degrade to a
# common_test_info SKIP of only this one non-vacuity sub-check -- never common_test_fail, and
# never skipping the guard-blocks-the-push assertion above, which depends on nothing that moved.
G16_EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || G16_EXT_ROOT="$REPO_ROOT/agent-system/extensions"
MINT_HOOK="$(common_test_resolve_subject "hooks/please-grant.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/hooks/please-grant.sh" \
  "$G16_EXT_ROOT/git/hooks/please-grant.sh" 2>/dev/null)" || MINT_HOOK=""
[ -n "$MINT_HOOK" ] && common_test_declare_subject "$MINT_HOOK"
if [ -z "$MINT_HOOK" ]; then
  common_test_info "two-cycle: non-vacuity check SKIPPED -- please-grant.sh not found at the deployed path or under the git extension's source-store tree (the git extension appears absent)"
else
  ( cd "$G16_REPO" && jq -n --arg p "/please push origin feature-x" '{prompt:$p}' | bash "$MINT_HOOK" ) >/dev/null 2>&1
  g16_code_minted="$( ( cd "$G16_REPO" && jq -n --arg c "git push origin feature-x" '{tool_name:"Bash", tool_input:{command:$c}}' | bash "$GUARD_HOOK" ) >/dev/null 2>/dev/null; echo $? )"
  if [ "$g16_code_minted" -eq 0 ]; then
    common_test_pass "two-cycle: non-vacuity check -- the SAME push succeeds once a real /please mint happens"
  else
    common_test_fail "two-cycle: non-vacuity check failed -- expected exit 0 after a real mint, got $g16_code_minted"
  fi
fi

unset PUSH_GRANT_KEY_PATH PUSH_GRANT_DIR
rm -rf "$G16_REPO" "$G16_BARE" "$WORKDIR/g16-push-grant.key"
rm -f "$DECISIONS_FILE"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 17: --gate -- modelled on Group 9's --compare group. The dispatch file's Identity section
# gains a single `gate_flag: true` line ONLY when --gate is passed; a no-flag dispatch file is
# byte-identical to one built without this flag's support at all. Also pins the SUT's deliberate
# phase-agnosticism: it records whatever it is told, and implement-only scoping is the caller's
# job (asserted in orchestrate-cycle-plan.sh's own suite, not here).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 17: --gate emits gate_flag: true ONLY when passed (byte-identity otherwise)"
run_sut implement --clean --seq 17 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_no_gate="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_no_gate" "gate_flag:" "implement (no --gate): gate_flag line absent"
  cp "$LAST_DISPATCH_FILE" "$WORKDIR/dispatch-no-gate.md"
else
  common_test_fail "implement (no --gate): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut implement --clean --seq 17 --dispatch-start-ts 1234567890 --gate
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_gate="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_gate" "- gate_flag: true" "implement (--gate): gate_flag: true line present"
  if diff -q "$WORKDIR/dispatch-no-gate.md" "$LAST_DISPATCH_FILE" >/dev/null 2>&1; then
    common_test_fail "implement (--gate): expected a diff against the no-flag dispatch file, got none"
  else
    gate_diff_line_count="$(diff "$WORKDIR/dispatch-no-gate.md" "$LAST_DISPATCH_FILE" | grep -c '^>')"
    if [ "$gate_diff_line_count" -eq 1 ]; then
      common_test_pass "implement (--gate): differs from the no-flag dispatch file by exactly one added line"
    else
      common_test_fail "implement (--gate): expected exactly 1 added line vs. no-flag dispatch file, got $gate_diff_line_count"
    fi
  fi
else
  common_test_fail "implement (--gate): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# The SUT itself is phase-agnostic for --gate, exactly as for --compare: implement-only scoping
# is a CALLER-side decision (orchestrate-cycle-plan.sh only ever passes --gate for an
# implement-phase candidate). So an explicit --gate passed directly to the SUT for phase=research
# DOES emit the line -- that scoping is exercised in orchestrate-cycle-plan.sh's own suite.
run_sut research --clean --seq 17 --gate
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_research_gate="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_research_gate" "- gate_flag: true" "research (--gate passed explicitly): SUT itself is phase-agnostic and still records gate_flag: true (implement-only scoping is a caller-side decision, tested in orchestrate-cycle-plan.sh's own suite)"
else
  common_test_fail "research (--gate): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# --gate composes with --compare without interference: both lines present, and the two-flag
# dispatch differs from the no-flag one by exactly two added lines.
run_sut implement --clean --seq 17 --dispatch-start-ts 1234567890 --compare --gate
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_both="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_both" "- compare_flag: true" "implement (--compare --gate): compare_flag: true present"
  assert_contains "$content_both" "- gate_flag: true" "implement (--compare --gate): gate_flag: true present"
  both_diff_line_count="$(diff "$WORKDIR/dispatch-no-gate.md" "$LAST_DISPATCH_FILE" | grep -c '^>')"
  if [ "$both_diff_line_count" -eq 2 ]; then
    common_test_pass "implement (--compare --gate): differs from the no-flag dispatch file by exactly two added lines"
  else
    common_test_fail "implement (--compare --gate): expected exactly 2 added lines vs. no-flag dispatch file, got $both_diff_line_count"
  fi
else
  common_test_fail "implement (--compare --gate): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

rm -f "$WORKDIR/dispatch-no-gate.md"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 18: revision_sentinel hash-stability -- the implement dispatch body must NOT gain any
# per-cycle-varying content from this task's addition, proven against cycle_plan_dispatch_hash()'s
# OWN REAL normalizer (byte-extracted from orchestrate-cycle-plan.sh, same idiom as that script's
# own test suite's Group 27 Case A), never a hand-reimplemented stand-in.
#
# Scope of this pin, stated so a future reader cannot read it as a freeze on any new static
# section: it forbids content whose VALUE VARIES between the two builds compared below (i.e.
# per-cycle-varying or plan-file-DERIVED content -- mtime/size/sha/date-derived strings, or
# anything that changes when the plan file's own content changes). It does NOT forbid adding a
# new section whose content is fixed with respect to the plan file and the two builds' differing
# dispatch_seq/dispatch_start_ts -- such a block is byte-identical in both compared bodies and so
# cannot move the hash. A block gated solely on $phase (held fixed at "implement" across both of
# this group's builds) is exactly that case.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 18: revision_sentinel hash-stability across a plan edit"
g18_hash_fn=$(sed -n '/^cycle_plan_dispatch_hash() {/,/^}/p' "$CYCLE_PLAN_SRC")
if [ -n "$g18_hash_fn" ]; then
  common_test_pass "Group 18: cycle_plan_dispatch_hash() found in orchestrate-cycle-plan.sh"
else
  common_test_fail "Group 18: could not extract cycle_plan_dispatch_hash() from $CYCLE_PLAN_SRC"
fi

run_sut implement --clean --seq 18 --dispatch-start-ts 1111111111
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  g18_f1="$WORKDIR/g18-dispatch-1.md"
  cp "$LAST_DISPATCH_FILE" "$g18_f1"
else
  common_test_fail "Group 18: first implement build did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Edit the plan file's content between the two builds -- the hazard this task's design note
# guards against is a varying line DERIVED FROM the plan file (content/mtime/size/hash), not the
# plan file's content changing per se; this edit proves the dispatch body is insensitive to it.
echo "### Phase 2: Added between builds [NOT STARTED]" >> "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md"

run_sut implement --clean --seq 19 --dispatch-start-ts 2222222222
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  g18_f2="$WORKDIR/g18-dispatch-2.md"
  cp "$LAST_DISPATCH_FILE" "$g18_f2"
else
  common_test_fail "Group 18: second implement build did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

if [ -n "${g18_f1:-}" ] && [ -n "${g18_f2:-}" ] && [ -n "$g18_hash_fn" ]; then
  g18_h1=$(bash -c "$g18_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g18_f1")
  g18_h2=$(bash -c "$g18_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g18_f2")
  if [ -n "$g18_h1" ] && [ "$g18_h1" = "$g18_h2" ]; then
    common_test_pass "Group 18: implement dispatch hashes equal across a plan-content edit and differing dispatch_seq/dispatch_start_ts (revision_sentinel added no per-cycle-varying content)"
  else
    common_test_fail "Group 18: implement dispatch hashes differ (h1=$g18_h1 h2=$g18_h2) -- revision_sentinel or its pointer prose may have introduced per-cycle-varying content"
  fi
  if grep -nE 'mtime|sha256|date \+%s|stat ' "$g18_f1" >/dev/null 2>&1; then
    common_test_fail "Group 18: implement dispatch body contains mtime/sha256/date/stat-derived content"
  else
    common_test_pass "Group 18: implement dispatch body contains no mtime/sha256/date/stat-derived content"
  fi
else
  common_test_fail "Group 18: could not compute hashes (missing a build or the extracted function)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 19: --batch-gate-deferral -- flag absent yields a dispatch file byte-identical to a
# pre-flag build; flag present on implement emits the "## Batch Gate Deferral" section,
# positioned immediately after "## Description" and ahead of "## Plan"/"## Phase Mission" (so a
# reader working top-down meets the verification-scoping constraint before the plan body and
# phase mission it narrows); flag present on research/plan emits nothing -- the SUT's emission
# guard is now the EXPLICIT conjunction `[ "$phase" = "implement" ] && [ "$batch_gate_deferral_flag"
# = "true" ]` (no longer block-nesting, since the section was hoisted out of the
# `if [ "$phase" = "implement" ]` block it used to sit inside), so non-implement phases never
# emit the section even though the flag itself is phase-agnostic at the CLI layer.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 19: --batch-gate-deferral emits '## Batch Gate Deferral' ONLY on implement (byte-identity otherwise)"
run_sut implement --clean --seq 19 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_no_bgd="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_no_bgd" "Batch Gate Deferral" "implement (no --batch-gate-deferral): section absent"
  cp "$LAST_DISPATCH_FILE" "$WORKDIR/dispatch-no-bgd.md"
else
  common_test_fail "implement (no --batch-gate-deferral): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Default fixture carries NEITHER narrowing-invocation candidate (no
# .claude/scripts/verify-touched.sh, no .claude/scripts/verify-deploy.sh) -- this run therefore
# exercises the DEGRADATION path (neither candidate resolves). The two assertions this replaces
# (bare "run-all.sh" / "--only-gate" substring checks) are too weak to detect the resolved-path
# fix either way, because the degraded wording below does not even mention those invocations --
# see the resolved-path positive case further below for the real regression coverage.
run_sut implement --clean --seq 19 --dispatch-start-ts 1234567890 --batch-gate-deferral
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_bgd="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_bgd" "## Batch Gate Deferral" "implement (--batch-gate-deferral, no resolvable candidate): section heading present"
  assert_contains "$content_bgd" "COMPLETE gate set" "implement (--batch-gate-deferral, no resolvable candidate): degrades to stating the full gate set as such"
  assert_not_contains "$content_bgd" "agent-system/extensions/core/scripts/" "implement (--batch-gate-deferral, no resolvable candidate): never prints the bare source-store path when it cannot resolve"
  assert_not_contains "$content_bgd" "CHEAP PROBE:" "implement (--batch-gate-deferral, no resolvable candidate): CHEAP PROBE paragraph absent in degradation branch"
  assert_not_contains "$content_bgd" "NO ADDITIONAL FULL SWEEP:" "implement (--batch-gate-deferral, no resolvable candidate): NO ADDITIONAL FULL SWEEP paragraph absent in degradation branch"
  if diff -q "$WORKDIR/dispatch-no-bgd.md" "$LAST_DISPATCH_FILE" >/dev/null 2>&1; then
    common_test_fail "implement (--batch-gate-deferral): expected a diff against the no-flag dispatch file, got none"
  else
    common_test_pass "implement (--batch-gate-deferral): differs from the no-flag dispatch file"
  fi
else
  common_test_fail "implement (--batch-gate-deferral): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Resolved-path positive case: install stub files at the DEPLOYED-mirror candidate paths
# (.claude/scripts/verify-touched.sh, .claude/scripts/verify-deploy.sh) and confirm the emitted
# directive interpolates those resolved, deployed paths rather than the bare, unresolvable
# "agent-system/extensions/core/scripts/..." string a deploy-target repository never carries.
mkdir -p "$FIXTURE/.claude/scripts"
: > "$FIXTURE/.claude/scripts/verify-touched.sh"
: > "$FIXTURE/.claude/scripts/verify-deploy.sh"
run_sut implement --clean --seq 19 --dispatch-start-ts 1234567890 --batch-gate-deferral
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_bgd_resolved="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_bgd_resolved" "${FIXTURE}/.claude/scripts/verify-touched.sh" "implement (--batch-gate-deferral, deployed candidates present): names the resolved deployed verify-touched.sh path"
  assert_contains "$content_bgd_resolved" "${FIXTURE}/.claude/scripts/verify-deploy.sh --only-gate N[,M...] --skip-unchanged" "implement (--batch-gate-deferral, deployed candidates present): names the resolved deployed verify-deploy.sh path with the --skip-unchanged cheap probe"
  verify_touched_line="$(printf '%s\n' "$content_bgd_resolved" | grep -F -- "verify-touched.sh" | head -1 || true)"
  if [ -n "$verify_touched_line" ] && ! printf '%s' "$verify_touched_line" | grep -qF -- "--skip-unchanged"; then
    common_test_pass "implement (--batch-gate-deferral, deployed candidates present): verify-touched.sh invocation stays unflagged"
  else
    common_test_fail "implement (--batch-gate-deferral, deployed candidates present): verify-touched.sh invocation line missing or must never carry --skip-unchanged (unparsed flag) (line='$verify_touched_line')"
  fi
  assert_not_contains "$content_bgd_resolved" "agent-system/extensions/core/scripts/" "implement (--batch-gate-deferral, deployed candidates present): does not also print the bare source-store path"
  assert_contains "$content_bgd_resolved" "CHEAP PROBE:" "implement (--batch-gate-deferral, deployed candidates present): CHEAP PROBE paragraph present"
  assert_contains "$content_bgd_resolved" "NO ADDITIONAL FULL SWEEP:" "implement (--batch-gate-deferral, deployed candidates present): NO ADDITIONAL FULL SWEEP paragraph present"
  assert_contains "$content_bgd_resolved" "<PATH...>" "implement (--batch-gate-deferral, deployed candidates present): names explicit PATH... arguments for verify-touched.sh"
  assert_contains "$content_bgd_resolved" "THIS PHASE'S OWN touched" "implement (--batch-gate-deferral, deployed candidates present): instructs appending this phase's own touched paths"
  assert_not_contains "$content_bgd_resolved" "no arguments" "implement (--batch-gate-deferral, deployed candidates present): no longer carries the literal 'no arguments' phrasing"
  assert_contains "$content_bgd_resolved" "NO APPLICABLE NARROWING FORM:" "implement (--batch-gate-deferral, deployed candidates present): fallback clause present even with no project_gates declared"
  assert_not_contains "$content_bgd_resolved" "DECLARED PROJECT GATE" "implement (--batch-gate-deferral, no project_gates declared): no third form emitted when none is declared"
else
  common_test_fail "implement (--batch-gate-deferral, deployed candidates present): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# project_gates declared positive case: plant a well-formed `verification_scope.project_gates`
# entry in $FIXTURE/.claude-extensions.json (the deployed verify-touched.sh/verify-deploy.sh
# stubs from the case above are still present) and confirm the directive names that entry's
# command and input_corpus as a third narrowing form, while the fallback clause still appears
# (it is unconditional, not contingent on whether a declaration resolves).
cat > "$FIXTURE/.claude-extensions.json" <<'EOF'
{"verification_scope": {"project_gates": [
  {"name": "lean-build", "command": "lake build", "input_corpus": ["FormalSystem"], "accepts_paths": false}
]}}
EOF
run_sut implement --clean --seq 19 --dispatch-start-ts 1234567890 --batch-gate-deferral
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_bgd_pg="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_bgd_pg" "DECLARED PROJECT GATE(S):" "implement (--batch-gate-deferral, project_gates declared): third-form heading present"
  assert_contains "$content_bgd_pg" "lean-build" "implement (--batch-gate-deferral, project_gates declared): names the declared entry's name"
  assert_contains "$content_bgd_pg" "lake build" "implement (--batch-gate-deferral, project_gates declared): names the declared entry's command"
  assert_contains "$content_bgd_pg" "FormalSystem" "implement (--batch-gate-deferral, project_gates declared): names the declared entry's input_corpus"
  assert_contains "$content_bgd_pg" "Does not accept path arguments" "implement (--batch-gate-deferral, project_gates declared): accepts_paths: false renders the DETACHED instruction"
  assert_contains "$content_bgd_pg" "NO APPLICABLE NARROWING FORM:" "implement (--batch-gate-deferral, project_gates declared): fallback clause still present alongside the third form"
else
  common_test_fail "implement (--batch-gate-deferral, project_gates declared): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Restore the fixture to its original shape (no narrowing-invocation candidates, no
# .claude-extensions.json) so later groups are unaffected by these stub files.
rm -f "$FIXTURE/.claude/scripts/verify-touched.sh" "$FIXTURE/.claude/scripts/verify-deploy.sh" "$FIXTURE/.claude-extensions.json"

# Full-tier phase-scan cases: the directive's wording must name every phase of $plan_path
# declaring `**Verification Tier**: full`, not only the plan's literal final phase, and must
# never assert the old "FINAL phase" claim (which is false whenever a `full` phase is NOT the
# last one in the file). Each case below writes a custom fixture plan, runs the SUT, and
# restores the default single-phase fixture plan afterward -- same pattern as Group 11's Case
# B/C plan-swap-and-restore above.

# Case: intermediate phase declares full (Phase 2 of 3) -- the directive must name Phase 2 by
# number, not claim the final phase (Phase 3, which declares `local`) is the constrained one.
cat > "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md" <<'EOF'
# Fixture plan

### Phase 1: First phase [NOT STARTED]

**Verification Tier**: local

### Phase 2: Intermediate full-tier phase [NOT STARTED]

**Verification Tier**: full

### Phase 3: Final phase [NOT STARTED]

**Verification Tier**: local
EOF
run_sut implement --clean --seq 19intermediate --dispatch-start-ts 1234567890 --batch-gate-deferral
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_bgd_intermediate="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_bgd_intermediate" "Phase 2 of the plan declares" "intermediate full-tier phase: names Phase 2 by number"
  assert_not_contains "$content_bgd_intermediate" "FINAL phase" "intermediate full-tier phase: never asserts the old FINAL-phase claim"
else
  common_test_fail "intermediate full-tier phase: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case: several phases declare full (Phases 2 and 4) -- ONE block names both, in file order.
cat > "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md" <<'EOF'
# Fixture plan

### Phase 1: First phase [NOT STARTED]

**Verification Tier**: local

### Phase 2: Second phase [NOT STARTED]

**Verification Tier**: full

### Phase 3: Third phase [NOT STARTED]

**Verification Tier**: local

### Phase 4: Fourth phase [NOT STARTED]

**Verification Tier**: full
EOF
run_sut implement --clean --seq 19multi --dispatch-start-ts 1234567890 --batch-gate-deferral
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_bgd_multi="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_bgd_multi" "Phases 2, 4 of the plan declare" "multi-phase full tier: names Phases 2 and 4 together in one block"
  assert_not_contains "$content_bgd_multi" "FINAL phase" "multi-phase full tier: never asserts the old FINAL-phase claim"
  bgd_block_count="$(printf '%s\n' "$content_bgd_multi" | grep -cF '## Batch Gate Deferral')"
  if [ "$bgd_block_count" -eq 1 ]; then
    common_test_pass "multi-phase full tier: exactly one '## Batch Gate Deferral' block (never one per phase)"
  else
    common_test_fail "multi-phase full tier: expected exactly one '## Batch Gate Deferral' block, found $bgd_block_count"
  fi
else
  common_test_fail "multi-phase full tier: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case: no full declaration anywhere -- numberless degrade wording, no false final-phase claim.
cat > "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md" <<'EOF'
# Fixture plan

### Phase 1: Only phase [NOT STARTED]

**Verification Tier**: local
EOF
run_sut implement --clean --seq 19nofull --dispatch-start-ts 1234567890 --batch-gate-deferral
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_bgd_nofull="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_bgd_nofull" "Every phase of the plan that declares" "no full declaration: numberless degrade wording present"
  assert_not_contains "$content_bgd_nofull" "FINAL phase" "no full declaration: never asserts the old FINAL-phase claim"
else
  common_test_fail "no full declaration: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case: missing plan file entirely -- same numberless degrade wording (the scan's own absent-file
# branch), never a crash and never a false final-phase assertion.
mv "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md" "$WORKDIR/01_fixture-plan.md.setaside-19"
run_sut implement --clean --seq 19missingplan --dispatch-start-ts 1234567890 --batch-gate-deferral
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_bgd_missing="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_bgd_missing" "Every phase of the plan that declares" "missing plan file: numberless degrade wording present"
  assert_not_contains "$content_bgd_missing" "FINAL phase" "missing plan file: never asserts the old FINAL-phase claim"
else
  common_test_fail "missing plan file: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
mv "$WORKDIR/01_fixture-plan.md.setaside-19" "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md"

# Restore the default single-phase fixture plan for any group appended after this one.
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md"

# research/plan: the SUT's emission guard is the explicit conjunction
# `[ "$phase" = "implement" ] && [ "$batch_gate_deferral_flag" = "true" ]` (unlike
# --gate/--compare, which are phase-agnostic Identity-section lines) -- so the flag is a silent
# no-op on research and plan, by construction of that conjunct, not by any caller-side scoping.
run_sut research --clean --seq 19 --batch-gate-deferral
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_research_bgd="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_research_bgd" "Batch Gate Deferral" "research (--batch-gate-deferral passed explicitly): section absent (flag is implement-only by construction, not by caller-side scoping)"
else
  common_test_fail "research (--batch-gate-deferral): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut plan --clean --seq 19 --batch-gate-deferral
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_plan_bgd="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_plan_bgd" "Batch Gate Deferral" "plan (--batch-gate-deferral passed explicitly): section absent (flag is implement-only by construction)"
else
  common_test_fail "plan (--batch-gate-deferral): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Position case: build one dispatch carrying all three headings at once (implement, --hard,
# --phase-number, and --batch-gate-deferral) and assert, NUMERICALLY, that the deferral heading
# sits below "## Description" and strictly above both "## Plan" and "## Phase Mission" -- so a
# later reordering back toward the old (post-Plan) siting fails this suite instead of silently
# reintroducing the read-too-late defect. Uses the same `grep -n ... | head -1 | cut -d: -f1`
# positioned-line idiom the hard-mode Wait-Discipline-vs-User-Decision-Contract ordering guard
# above already uses.
run_sut implement --clean --hard --phase-number 3 --seq 19pos --batch-gate-deferral
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  description_line="$(grep -n "^## Description$" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)"
  deferral_line="$(grep -n "^## Batch Gate Deferral$" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)"
  plan_line="$(grep -n "^## Plan$" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)"
  mission_line="$(grep -n "^## Phase Mission$" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)"
  if [ -n "$deferral_line" ] && [ -n "$plan_line" ] && [ "$deferral_line" -lt "$plan_line" ]; then
    common_test_pass "position: Batch Gate Deferral precedes Plan"
  else
    common_test_fail "position: expected Batch Gate Deferral ($deferral_line) before Plan ($plan_line)"
  fi
  if [ -n "$deferral_line" ] && [ -n "$mission_line" ] && [ "$deferral_line" -lt "$mission_line" ]; then
    common_test_pass "position: Batch Gate Deferral precedes Phase Mission"
  else
    common_test_fail "position: expected Batch Gate Deferral ($deferral_line) before Phase Mission ($mission_line)"
  fi
  if [ -n "$description_line" ] && [ -n "$deferral_line" ] && [ "$deferral_line" -gt "$description_line" ]; then
    common_test_pass "position: Batch Gate Deferral follows Description (cannot drift above it)"
  else
    common_test_fail "position: expected Batch Gate Deferral ($deferral_line) after Description ($description_line)"
  fi
else
  common_test_fail "position: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Heading-string case: the exact literal "## Batch Gate Deferral" must still be present in every
# known prose consumer. Resolve each via the suite's existing deploy-first / source-store-fallback
# convention (the same deployed-mirror-then-source-store-tree order the SUT/library resolution
# helper above uses: try the deployed mirror under REPO_ROOT, fall back to the source-store tree
# under SCRIPT_DIR/../..), skipping with an explicit note rather
# than failing when a consumer is genuinely absent from this repository shape.
bgd_consumers=(
  "context/contracts/batch-gate-stage.md"
  "agents/general-implementation-agent.md"
  "context/contracts/phase-closure.md"
  "context/formats/plan-format.md"
  "docs/architecture/orchestrate-state-machine.md"
)
for consumer_rel in "${bgd_consumers[@]}"; do
  consumer_deployed="$REPO_ROOT/.claude/$consumer_rel"
  consumer_source="$SCRIPT_DIR/../../$consumer_rel"
  if [ -f "$consumer_deployed" ]; then
    consumer_path="$consumer_deployed"
  elif [ -f "$consumer_source" ]; then
    consumer_path="$consumer_source"
  else
    consumer_path=""
  fi
  if [ -n "$consumer_path" ]; then
    if grep -qF '## Batch Gate Deferral' "$consumer_path"; then
      common_test_pass "heading-string: $consumer_rel still matches the literal heading"
    else
      common_test_fail "heading-string: $consumer_rel no longer matches the literal '## Batch Gate Deferral' heading"
    fi
  else
    common_test_info "heading-string: $consumer_rel not found in this repository shape (deployed or source-store) -- skipping, not failing"
  fi
done

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 20: artifact-round resolution -- an absent next_artifact_number key plus a pre-supplied,
# linked artifact must derive the round from the highest on-disk MM prefix (max-prefix + 1), not
# default to round 1 and not merely count files. Four cases discriminate the resolution rule:
# Case A/B pin the dispatch-required absent-field scenario for both current and prev mode; Case C
# pins max-prefix over file-count (a sequence gap); Case D pins the self-healing behaviour when
# the stored counter has fallen behind what a prior advance-site `// 1` write left on disk.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 20: artifact-round resolution (absent field, gap, behind-counter)"

# Ground the on-disk scan this group exercises on a known-clean baseline: this function's own
# unconditional normalization reads the ENTIRE reports/plans/summaries tree (unlike the old
# count-based fallback, which only ran when the counter was literally absent, and was masked by
# an explicit next_artifact_number on every fixture build until now), so debris any earlier
# group left behind (e.g. Group 11's reports/02_fixture-report-round2.md, never removed by its
# own closing build_fixture) would otherwise silently inflate this group's max-prefix scan.
# Rebuilding the artifact subdirectories from scratch here makes this group's assertions
# independent of what ran before it, rather than papering over the leak with more rm -f calls.
rm -rf "$FIXTURE/${TASK_DIR_REL}/reports" "$FIXTURE/${TASK_DIR_REL}/plans" "$FIXTURE/${TASK_DIR_REL}/summaries"
build_fixture

# Case A: absent next_artifact_number, pre-supplied reports/01_fixture-report.md (the baseline
# fixture already creates and links this file) -- research (mode=current) must derive round 2.
cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "researched",
      "description": "Fixture task description for orchestrate-build-dispatch.sh test suite -- exercises every gatherer.",
      "artifacts": [
        {"type": "report", "path": "${TASK_DIR_REL}/reports/01_fixture-report.md", "summary": "fixture report"}
      ]
    }
  ]
}
EOF
run_sut research --clean --seq 20
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "artifact_number: 2" "Case A (absent field, 01 present): research derives round 2, not round 1"
else
  common_test_fail "Case A (absent field, 01 present): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case B: same absent-field fixture -- plan (mode=prev) must share the pre-supplied report's
# round (1) rather than minting its own.
run_sut plan --clean --seq 20
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "artifact_number: 1" "Case B (absent field, 01 present): plan derives round 1 (shares research's round)"
else
  common_test_fail "Case B (absent field, 01 present): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case C (max-prefix, not count): additionally create a gap file (03, with 02 absent). A
# count-based derivation would see 2 files and yield 3; max-prefix must yield 4.
printf '# Fixture report gap\n' > "$FIXTURE/${TASK_DIR_REL}/reports/03_fixture-report-gap.md"
run_sut research --clean --seq 20
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "artifact_number: 4" "Case C (gap: 01,03 present): research derives round 4 (max-prefix+1), not round 3 (file count)"
else
  common_test_fail "Case C (gap: 01,03 present): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
rm -f "$FIXTURE/${TASK_DIR_REL}/reports/03_fixture-report-gap.md"

# Case D (self-healing counter): next_artifact_number stored at 1 (behind disk, the exact shape
# a `// 1`-defaulted advance-site write can leave), with reports/02_... present -- plan must
# derive round 2, absorbing the stale counter rather than propagating it.
printf '# Fixture report round 2\n' > "$FIXTURE/${TASK_DIR_REL}/reports/02_fixture-report-round2.md"
cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "researched",
      "description": "Fixture task description for orchestrate-build-dispatch.sh test suite -- exercises every gatherer.",
      "next_artifact_number": 1,
      "artifacts": [
        {"type": "report", "path": "${TASK_DIR_REL}/reports/02_fixture-report-round2.md", "summary": "fixture report round 2"}
      ]
    }
  ]
}
EOF
run_sut plan --clean --seq 20
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "artifact_number: 2" "Case D (counter behind disk: next=1, 02 present): plan derives round 2, self-healing the stale counter"
else
  common_test_fail "Case D (counter behind disk: next=1, 02 present): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
rm -f "$FIXTURE/${TASK_DIR_REL}/reports/02_fixture-report-round2.md"

# Restore the original single-report fixture state for any suite appended after this one.
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 21: --pending-gate-finding -- flag absent yields no "## Outstanding Gate Finding" section
# (byte-identical to a pre-flag build); flag present emits the section with the finding text
# verbatim, on EVERY phase (unlike --batch-gate-deferral, this flag's emission in the SUT is NOT
# nested inside the `if [ "$phase" = "implement" ]` block, since orchestrate-cycle-plan.sh threads
# it in once per dispatched task regardless of phase -- see that flag's own header comment in the
# SUT for why).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 21: --pending-gate-finding emits '## Outstanding Gate Finding' (byte-identity when absent, phase-agnostic when present)"

run_sut implement --clean --seq 21 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_no_pgf="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_no_pgf" "Outstanding Gate Finding" "implement (no --pending-gate-finding): section absent"
  cp "$LAST_DISPATCH_FILE" "$WORKDIR/dispatch-no-pgf.md"
else
  common_test_fail "implement (no --pending-gate-finding): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

PGF_TEXT="FINDING gate20 context/foo.md exceeds its declared ceiling"
run_sut implement --clean --seq 21 --dispatch-start-ts 1234567890 --pending-gate-finding "$PGF_TEXT"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_pgf="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_pgf" "## Outstanding Gate Finding" "implement (--pending-gate-finding): section heading present"
  assert_contains "$content_pgf" "$PGF_TEXT" "implement (--pending-gate-finding): finding text rendered verbatim"
  assert_contains "$content_pgf" "must be closed" "implement (--pending-gate-finding): section states the finding must be closed before completion"
  if diff -q "$WORKDIR/dispatch-no-pgf.md" "$LAST_DISPATCH_FILE" >/dev/null 2>&1; then
    common_test_fail "implement (--pending-gate-finding): expected a diff against the no-flag dispatch file, got none"
  else
    common_test_pass "implement (--pending-gate-finding): differs from the no-flag dispatch file"
  fi
else
  common_test_fail "implement (--pending-gate-finding): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# research/plan: unlike --batch-gate-deferral, this flag's section is NOT scoped to implement by
# construction in the SUT -- it renders on every phase, since the real caller only ever threads
# it for a task that is itself being re-dispatched (any phase a self-attributed finding could in
# principle attach to), and the SUT itself makes no phase assumption about it.
run_sut research --clean --seq 21 --pending-gate-finding "$PGF_TEXT"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_research_pgf="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_research_pgf" "## Outstanding Gate Finding" "research (--pending-gate-finding): section present (phase-agnostic)"
  assert_contains "$content_research_pgf" "$PGF_TEXT" "research (--pending-gate-finding): finding text rendered verbatim"
else
  common_test_fail "research (--pending-gate-finding): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut plan --clean --seq 21 --pending-gate-finding "$PGF_TEXT"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_plan_pgf="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_plan_pgf" "## Outstanding Gate Finding" "plan (--pending-gate-finding): section present (phase-agnostic)"
  assert_contains "$content_plan_pgf" "$PGF_TEXT" "plan (--pending-gate-finding): finding text rendered verbatim"
else
  common_test_fail "plan (--pending-gate-finding): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 22: '## Premise Re-Validation' block (the Carried-Figure Discipline convention's "The
# premise a dispatch acts on" subsection, composer-emits half) -- emitted ONLY when a prior
# dispatch artifact already exists in the task directory AND the description carries at least
# one of the six trigger-class lexical signatures; byte-identical (no section at all) otherwise.
#
# NOTE: this comment and the assertion labels below deliberately never spell the literal
# filename "report-dash-format-dot-md" (its real hyphenated form, written out in full here only
# this once as prose rather than as the literal string, so this very sentence does not itself
# retrigger the thing it describes) -- suite_selection_select's reference stratum is a bare
# `grep -l -F` for a basename across every test-*.sh file (see suite-selection-lib.sh), so a
# comment merely NAMING that file would itself wrongly map this suite as "covering" it, inflating
# the Tier Justification measurement for every other phase in this plan that touches it.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 22: Premise Re-Validation block (prior-artifact-gated, lexical extraction only)"

PGF_DESC="Dispatch premise: gate20 is currently failing at current_eager=67088 B against baseline 66100 B, and the context-budget suite is failing 2 of 13 cases. Treat this as settled and never re-measure it."
cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "researched",
      "description": "${PGF_DESC}",
      "next_artifact_number": 2,
      "artifacts": [
        {"type": "report", "path": "${TASK_DIR_REL}/reports/01_fixture-report.md", "summary": "fixture report"}
      ]
    }
  ]
}
EOF

# (a) WITH a prior artifact (build_fixture's own reports/01_fixture-report.md and
# plans/01_fixture-plan.md are already present) -- the block must render, naming both prior
# artifact paths and the extracted lexical-trigger lines, with no adjudication of its own.
run_sut implement --clean --seq 22 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_pgf_with="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_pgf_with" "## Premise Re-Validation" "(a) WITH prior artifact: section present"
  assert_contains "$content_pgf_with" "${TASK_DIR_REL}/reports/01_fixture-report.md" "(a) WITH prior artifact: lists the prior report path"
  assert_contains "$content_pgf_with" "${TASK_DIR_REL}/plans/01_fixture-plan.md" "(a) WITH prior artifact: lists the prior plan path"
  assert_contains "$content_pgf_with" "67088 B" "(a) WITH prior artifact: extracted numeric-unit claim present"
  assert_contains "$content_pgf_with" "2 of 13" "(a) WITH prior artifact: extracted N-of-M ratio claim present"
  assert_contains "$content_pgf_with" "never" "(a) WITH prior artifact: extracted hard always/never/cannot/is-required claim present"
  assert_contains "$content_pgf_with" "The premise a dispatch acts on" "(a) WITH prior artifact: points at the Carried-Figure Discipline subsection by name"
  assert_not_contains "$content_pgf_with" "contradict" "(a) WITH prior artifact: never adjudicates -- no judgment language of its own beyond the pointer"
else
  common_test_fail "(a) WITH prior artifact: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (b) WITHOUT any prior artifact -- same trigger-laden description, but reports/ and plans/ are
# emptied first. The block must be completely absent (byte-identical to a dispatch built before
# this feature existed), proving the obligation does no work on a task's first dispatch.
rm -f "$FIXTURE/${TASK_DIR_REL}/reports"/*.md "$FIXTURE/${TASK_DIR_REL}/plans"/*.md
run_sut implement --clean --seq 22 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_pgf_without="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_pgf_without" "## Premise Re-Validation" "(b) WITHOUT prior artifact: section absent despite trigger-laden description"
  # "67088 B" still legitimately appears via the unconditional "## Description" echo above --
  # that is not this check's business; what matters is that NO SECOND copy of it is emitted
  # inside a "## Premise Re-Validation" block, which the section-absence assertion above already
  # establishes.
else
  common_test_fail "(b) WITHOUT prior artifact: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (c) WITH a prior artifact restored, but a description carrying NONE of the six trigger-class
# shapes -- the block must stay absent even though a prior artifact exists, because there is
# nothing lexically worth re-validating.
printf '# Fixture report\n' > "$FIXTURE/${TASK_DIR_REL}/reports/01_fixture-report.md"
printf '# Fixture plan\n\n### Phase 1: Fixture phase [NOT STARTED]\n' > "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md"
build_fixture
run_sut implement --clean --seq 22 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_pgf_notrigger="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_pgf_notrigger" "## Premise Re-Validation" "(c) prior artifact present, no trigger-class text: section absent"
else
  common_test_fail "(c) prior artifact present, no trigger-class text: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Restore the original single-description fixture state for symmetry with the other groups'
# own restore convention, even though no group is appended after this one today.
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 23: sapience_notes_instruction block -- phase=implement AND sapience-remember.sh present
# emits "## Sapience Notes"; any other combination (phase=research/plan, or sapience-remember.sh
# absent) is byte-identical to a dispatch built before this feature existed. Unlike
# memory_context, this block is NOT suppressed by --clean (case (b)).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 23: sapience_notes_instruction block (phase + presence gating)"

# (a) phase=implement, sapience-remember.sh present, no --clean -- the block is emitted.
printf '#!/usr/bin/env bash\nexit 0\n' > "$FIXTURE/.claude/scripts/sapience-remember.sh"
chmod +x "$FIXTURE/.claude/scripts/sapience-remember.sh"
run_sut implement --seq 23a --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_sapn_present="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_sapn_present" "## Sapience Notes" "(a) phase=implement, script present, no --clean: block present"
  assert_contains "$content_sapn_present" "sapience_notes" "(a) phase=implement, script present, no --clean: names the sapience_notes field"
else
  common_test_fail "(a) phase=implement, script present, no --clean: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (b) phase=implement, sapience-remember.sh present, WITH --clean -- the block is STILL emitted:
# --clean suppresses memory_context (retrieval), never this emission instruction.
run_sut implement --clean --seq 23b --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_sapn_clean="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_sapn_clean" "## Sapience Notes" "(b) phase=implement, script present, --clean: block still present (not suppressed by --clean)"
else
  common_test_fail "(b) phase=implement, script present, --clean: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (c) phase=research, sapience-remember.sh present -- the block is absent (phase-gated).
run_sut research --clean --seq 23c
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_sapn_research="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_sapn_research" "## Sapience Notes" "(c) phase=research, script present: block absent (phase-gated)"
else
  common_test_fail "(c) phase=research, script present: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (d) phase=plan, sapience-remember.sh present -- the block is absent (phase-gated).
run_sut plan --clean --seq 23d
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_sapn_plan="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_sapn_plan" "## Sapience Notes" "(d) phase=plan, script present: block absent (phase-gated)"
else
  common_test_fail "(d) phase=plan, script present: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (e) phase=implement, sapience-remember.sh ABSENT -- the block is absent (presence-gated). An
# unloaded sapience extension must never produce a dangling instruction naming a script that
# cannot run.
rm -f "$FIXTURE/.claude/scripts/sapience-remember.sh"
run_sut implement --clean --seq 23e --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_sapn_absent="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_sapn_absent" "## Sapience Notes" "(e) phase=implement, script absent: block absent (presence-gated)"
else
  common_test_fail "(e) phase=implement, script absent: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Restore fixture state for symmetry with other groups' own restore convention (sapience-
# remember.sh was already removed in (e) above; build_fixture never creates it).
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 24: deploy_ordering_instruction -- "## Deploy Ordering" emitted into every implement-phase
# dispatch body and no other phase's, not suppressed (or produced) by --clean either way, and a
# hash-stability companion pin proving the block is byte-identical across a plan-content edit
# (never DERIVED from the plan file), reusing Group 18's own cycle_plan_dispatch_hash()
# extraction rather than a hand-reimplemented stand-in.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 24: deploy_ordering_instruction block (phase gating, --clean non-suppression, hash stability)"

# (a) phase=implement: block present, and both halves of the rule are present -- a future reword
# that drops either half (the BEFORE requirement or the no-trailing-edit consequence) fails here.
run_sut implement --seq 24a --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_dplo="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_dplo" "## Deploy Ordering" "(a) phase=implement: block present"
  assert_contains "$content_dplo" "must land BEFORE this" "(a) phase=implement: names the precede-the-deploy half of the rule"
  assert_contains "$content_dplo" "A source edit landing after the deploy re-stales the tree" "(a) phase=implement: names the no-trailing-edit consequence half of the rule"
else
  common_test_fail "(a) phase=implement: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (b) phase=research: block absent (phase-gated).
run_sut research --clean --seq 24b
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_dplo_research="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_dplo_research" "## Deploy Ordering" "(b) phase=research: block absent (phase-gated)"
else
  common_test_fail "(b) phase=research: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (c) phase=plan: block absent (phase-gated).
run_sut plan --clean --seq 24c
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_dplo_plan="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_dplo_plan" "## Deploy Ordering" "(c) phase=plan: block absent (phase-gated)"
else
  common_test_fail "(c) phase=plan: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (d) phase=implement --clean: the block is STILL emitted -- --clean suppresses memory_context
# (retrieval), never this emission instruction. Matches sapience_notes_instruction's own (b)
# precedent.
run_sut implement --clean --seq 24d --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_dplo_noclean="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_dplo_noclean" "## Deploy Ordering" "(d) phase=implement --clean: block still present (not suppressed by --clean)"
else
  common_test_fail "(d) phase=implement --clean: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (e) hash-stability companion pin -- same harness as Group 18: build two implement dispatches
# with the plan file edited between them and differing dispatch_seq/dispatch_start_ts, and assert
# the digests EQUAL with the new block present. This is the mechanical proof that
# deploy_ordering_instruction is not plan-derived, not an assertion taken on faith.
if [ -n "$g18_hash_fn" ]; then
  run_sut implement --clean --seq 2401 --dispatch-start-ts 3333333333
  if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
    g24_f1="$WORKDIR/g24-dispatch-1.md"
    cp "$LAST_DISPATCH_FILE" "$g24_f1"
  else
    common_test_fail "(e) hash-stability: first implement build did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
  fi

  echo "### Phase 3: Added between Group 24 builds [NOT STARTED]" >> "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md"

  run_sut implement --clean --seq 2402 --dispatch-start-ts 4444444444
  if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
    g24_f2="$WORKDIR/g24-dispatch-2.md"
    cp "$LAST_DISPATCH_FILE" "$g24_f2"
  else
    common_test_fail "(e) hash-stability: second implement build did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
  fi

  if [ -n "${g24_f1:-}" ] && [ -n "${g24_f2:-}" ]; then
    g24_h1=$(bash -c "$g18_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g24_f1")
    g24_h2=$(bash -c "$g18_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g24_f2")
    if [ -n "$g24_h1" ] && [ "$g24_h1" = "$g24_h2" ]; then
      common_test_pass "(e) hash-stability: implement dispatch hashes equal across a plan-content edit with deploy_ordering_instruction present (block is not plan-derived)"
    else
      common_test_fail "(e) hash-stability: implement dispatch hashes differ (h1=$g24_h1 h2=$g24_h2) -- deploy_ordering_instruction may have introduced per-cycle-varying content"
    fi
  else
    common_test_fail "(e) hash-stability: could not compute hashes (missing a build)"
  fi

  # (f) re-assert no mtime/sha256/date/stat-derived content in an implement body carrying the new
  # block.
  if [ -n "${g24_f1:-}" ]; then
    if grep -nE 'mtime|sha256|date \+%s|stat ' "$g24_f1" >/dev/null 2>&1; then
      common_test_fail "(f) implement dispatch body (with deploy_ordering_instruction) contains mtime/sha256/date/stat-derived content"
    else
      common_test_pass "(f) implement dispatch body (with deploy_ordering_instruction) contains no mtime/sha256/date/stat-derived content"
    fi
  else
    common_test_fail "(f) could not check for mtime/sha256/date/stat-derived content (missing build)"
  fi
else
  common_test_fail "Group 24: cycle_plan_dispatch_hash() extraction unavailable (g18_hash_fn empty) -- cannot run hash-stability companion pin"
fi

# Restore fixture state (case (e) appended to the fixture plan file).
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 25: resolve-on-compose (task-lookup-lib.sh's task_lookup_resolve_text) -- a citation in
# $description to a since-archived task's live specs/{NNN}_{SLUG}/ path resolves to its
# specs/archive/{NNN}_{SLUG}/ location in the composed "## Description" (and "User focus:") text;
# an unresolvable citation carries the inline marker; an active task's own citation is emitted
# byte-identical; and description_fingerprint (computed against the RAW description) is
# unaffected -- resolution must never reach it (Decision: "Resolve into a SEPARATE variable
# consumed only at the emission point").
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 25: resolve-on-compose (archived-citation resolution, unresolved marker, active byte-identity, --focus, fingerprint negative control)"

G25_ARCHIVED_PADDED="560"
G25_ARCHIVED_SLUG="g25_archived_fixture"
mkdir -p "$FIXTURE/specs/archive/${G25_ARCHIVED_PADDED}_${G25_ARCHIVED_SLUG}/reports"
echo "archived fixture report" > "$FIXTURE/specs/archive/${G25_ARCHIVED_PADDED}_${G25_ARCHIVED_SLUG}/reports/01_archived.md"
G25_ARCHIVED_LIVE_CITATION="specs/${G25_ARCHIVED_PADDED}_${G25_ARCHIVED_SLUG}/reports/01_archived.md"
G25_ARCHIVED_RESOLVED="specs/archive/${G25_ARCHIVED_PADDED}_${G25_ARCHIVED_SLUG}/reports/01_archived.md"
G25_NONEXISTENT_PATH="specs/777_g25_nonexistent_fixture/reports/01_missing.md"
G25_MARKER='[UNRESOLVED PRIOR-ART PATH: not found under specs/ or specs/archive/]'
G25_ACTIVE_CITATION="${TASK_DIR_REL}/reports/01_fixture-report.md"

G25_DESC="See ${G25_ARCHIVED_LIVE_CITATION} and ${G25_NONEXISTENT_PATH} and ${G25_ACTIVE_CITATION} for context."
cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "researched",
      "description": "${G25_DESC}",
      "next_artifact_number": 2,
      "artifacts": [
        {"type": "report", "path": "${TASK_DIR_REL}/reports/01_fixture-report.md", "summary": "fixture report"}
      ]
    }
  ]
}
EOF
rm -f "$DECISIONS_FILE"

run_sut implement --clean --seq 25 --dispatch-start-ts 1234567890 --focus "See ${G25_ARCHIVED_LIVE_CITATION} too."
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g25="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_g25" "$G25_ARCHIVED_RESOLVED" "(a) archived task's live-path citation resolves to its specs/archive/... location in ## Description"
  assert_not_contains "$content_g25" "${G25_ARCHIVED_LIVE_CITATION} ${G25_MARKER}" "(a) resolved citation is not ALSO marked unresolved"
  assert_contains "$content_g25" "${G25_NONEXISTENT_PATH} ${G25_MARKER}" "(b) unresolvable citation carries the inline marker in ## Description"
  assert_contains "$content_g25" "$G25_ACTIVE_CITATION" "(c) active task's own citation present (byte-identical form)"
  assert_contains "$content_g25" "User focus: See ${G25_ARCHIVED_RESOLVED} too." "(d) --focus line resolves the same archived citation"
else
  common_test_fail "Group 25: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (e) negative control: description_fingerprint is a sha256 of the RAW $description (with the
# archived citation still embedded, unresolved). An entry carrying that exact fingerprint must
# render with NO "POTENTIALLY SUPERSEDED" marker -- if resolution had leaked into the fingerprint
# computation, the SUT's internally-computed digest would differ from the one computed here
# against the raw text, and the marker would wrongly appear.
g25_fp="$(printf '%s' "$G25_DESC" | sha256sum | awk '{print $1}')"
cat > "$DECISIONS_FILE" <<EOF
[
  {
    "question": "Any question",
    "answer": "Any answer",
    "cycle": 1,
    "timestamp": "2026-01-01T00:00:00Z",
    "description_fingerprint": "${g25_fp}"
  }
]
EOF
run_sut implement --clean --seq 2501 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g25_fp="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_g25_fp" "POTENTIALLY SUPERSEDED" "(e) negative control: fingerprint computed from the RAW description (archived citation unresolved) matches -- resolution never reached description_fingerprint"
else
  common_test_fail "(e) negative control: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Restore fixture state (this group added an archive/ fixture directory, a decisions file, and a
# custom description).
rm -f "$DECISIONS_FILE"
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 26: ## Recorded Starting Position -- the composer additionally states the task record's
# own recorded `created` timestamp and its age at this run's start, flagged as not independently
# re-verified, gated on a present-and-parseable `created` and degrading to nothing otherwise
# (byte-identical with every one of this suite's other 88 fixtures, none of which set `created`).
#
# The age's reference epoch is the per-RUN-stable epoch embedded in $session_id, never
# $dispatch_start_ts -- case (e) below is the mechanical proof, using the SAME REAL normalizer
# extracted at Group 18 ($g18_hash_fn, byte-extracted from orchestrate-cycle-plan.sh), that two
# implement builds differing in --seq/--dispatch-start-ts but sharing one conforming --session
# hash EQUAL with the block present. Case (f) is the negative control case (e) alone cannot
# supply: without it, an implementation that silently never renders an age at all would also
# satisfy case (e) trivially.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 26: ## Recorded Starting Position (created-based age, session_id-derived reference epoch, hash-stability pin)"

# Extracts just the "## Recorded Starting Position" section's own text (heading through the
# blank line before the next "## " heading) from a dispatch file's full content, passed as $1.
# The MUST-NOT vocabulary checks below must be scoped to this block alone: the dispatch body's
# OTHER, pre-existing sections (e.g. "## Deploy Ordering"'s "re-stales the tree") legitimately
# contain the substring "stale" for unrelated reasons, so checking the whole body would false-fail
# on content this task's own block never wrote.
g26_extract_block() {
  printf '%s\n' "$1" | sed -n '/^## Recorded Starting Position$/,/^## /p' | sed '$d'
}

G26_CREATED="2026-01-01T00:00:00Z"
G26_CREATED_EPOCH="$(date -u -d "$G26_CREATED" +%s 2>/dev/null)"
G26_SESSION_EPOCH=$(( G26_CREATED_EPOCH + 500000 ))
G26_SESSION="sess_${G26_SESSION_EPOCH}_g26fixture"
G26_EXPECTED_DAYS=$(( (G26_SESSION_EPOCH - G26_CREATED_EPOCH) / 86400 ))

g26_write_state() {
  local desc="$1" created_field="$2"
  cat > "$FIXTURE/specs/state.json" <<EOF
{
  "active_projects": [
    {
      "project_number": ${TASK_NUM},
      "project_name": "${PROJECT}",
      "task_type": "general",
      "status": "researched",
      "description": "${desc}",
      "next_artifact_number": 2${created_field},
      "artifacts": [
        {"type": "report", "path": "${TASK_DIR_REL}/reports/01_fixture-report.md", "summary": "fixture report"}
      ]
    }
  ]
}
EOF
}

# (a) created present and parseable, session_id conforming: both lines present, with the exact
# whole-day figure the two fixed epochs imply (computed above, never hardcoded by hand).
g26_write_state "Group 26 fixture (a): created present, session_id conforms." ",
      \"created\": \"${G26_CREATED}\""
run_sut implement --clean --seq 2600 --dispatch-start-ts 1234567890 --session "$G26_SESSION"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g26a="$(cat "$LAST_DISPATCH_FILE")"
  block_g26a="$(g26_extract_block "$content_g26a")"
  assert_contains "$content_g26a" "## Recorded Starting Position" "(a) heading present when created is parseable and session_id conforms"
  assert_contains "$content_g26a" "- recorded_at: ${G26_CREATED} (epoch ${G26_CREATED_EPOCH})" "(a) recorded_at line carries the ISO value and its epoch"
  assert_contains "$content_g26a" "- age_at_run_start: ${G26_EXPECTED_DAYS} days" "(a) age_at_run_start carries the exact whole-day figure the two fixed epochs imply"
  assert_contains "$content_g26a" "The premise a dispatch acts on" "(a) caveat names the owning subsection by name"
  # Scoped to this block's OWN text, not the whole dispatch body -- a sibling section
  # ("## Deploy Ordering") legitimately contains the substring "stale" ("re-stales the tree") for
  # reasons unrelated to this block, so checking the whole body here would false-fail.
  assert_not_contains "$block_g26a" "contradict" "(a) block contains no adjudication vocabulary: contradict"
  assert_not_contains "$block_g26a" "stale" "(a) block contains no adjudication vocabulary: stale"
  assert_not_contains "$block_g26a" "superseded" "(a) block contains no adjudication vocabulary: superseded"
else
  common_test_fail "Group 26 (a): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (b) created absent: restore the default fixture (no `created` key at all) and assert the
# heading is completely absent -- byte-identity with pre-feature output for all 88 existing
# fixtures.
build_fixture
run_sut implement --clean --seq 2601 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g26b="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_g26b" "## Recorded Starting Position" "(b) heading absent when created is absent (byte-identity with pre-feature output)"
else
  common_test_fail "Group 26 (b): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (c) created present but malformed (a string `date -u -d` cannot parse): heading absent AND the
# SUT still exits 0 -- a fail-soft path that turns into a non-zero exit is the regression this
# case exists for.
g26_write_state "Group 26 fixture (c): created present but malformed." ",
      \"created\": \"not-a-real-timestamp\""
run_sut implement --clean --seq 2602 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "(c) SUT exits 0 when created is malformed (fail-soft path)"
  if [ -f "$LAST_DISPATCH_FILE" ]; then
    content_g26c="$(cat "$LAST_DISPATCH_FILE")"
    assert_not_contains "$content_g26c" "## Recorded Starting Position" "(c) heading absent when created is malformed"
  else
    common_test_fail "Group 26 (c): dispatch file missing despite exit 0"
  fi
else
  common_test_fail "Group 26 (c): SUT did not exit 0 on malformed created (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (d) created parseable, session_id non-conforming (keep run_sut's own hardcoded
# sess_test_fixture, whose second field is not numeric): heading IS present and recorded_at IS
# present, but age_at_run_start is absent (D3: the age clause degrades independently).
g26_write_state "Group 26 fixture (d): created present, session_id does not conform." ",
      \"created\": \"${G26_CREATED}\""
run_sut implement --clean --seq 2603 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g26d="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_g26d" "## Recorded Starting Position" "(d) heading present with parseable created even when session_id does not conform"
  assert_contains "$content_g26d" "- recorded_at: ${G26_CREATED} (epoch ${G26_CREATED_EPOCH})" "(d) recorded_at line present"
  assert_not_contains "$content_g26d" "age_at_run_start" "(d) age_at_run_start line absent when session_id does not conform (D3)"
else
  common_test_fail "Group 26 (d): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (e) hash-stability companion pin -- reuse Group 18's harness: build two implement dispatches
# WITH THE BLOCK PRESENT (case (a)'s fixture), differing in --seq and --dispatch-start-ts but
# sharing one conforming --session, and assert the two cycle_plan_dispatch_hash() digests are
# EQUAL. Also re-assert no mtime/sha256/date/stat-derived content, matching Groups 18(f)/24(f).
g26_write_state "Group 26 fixture (e): created present, session_id conforms (hash-stability pin)." ",
      \"created\": \"${G26_CREATED}\""
if [ -n "$g18_hash_fn" ]; then
  run_sut implement --clean --seq 2604 --dispatch-start-ts 3333333333 --session "$G26_SESSION"
  if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
    g26e_f1="$WORKDIR/g26-dispatch-1.md"
    cp "$LAST_DISPATCH_FILE" "$g26e_f1"
  else
    common_test_fail "(e) hash-stability: first implement build did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
  fi

  run_sut implement --clean --seq 2605 --dispatch-start-ts 4444444444 --session "$G26_SESSION"
  if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
    g26e_f2="$WORKDIR/g26-dispatch-2.md"
    cp "$LAST_DISPATCH_FILE" "$g26e_f2"
  else
    common_test_fail "(e) hash-stability: second implement build did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
  fi

  if [ -n "${g26e_f1:-}" ] && [ -n "${g26e_f2:-}" ]; then
    g26e_h1=$(bash -c "$g18_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g26e_f1")
    g26e_h2=$(bash -c "$g18_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g26e_f2")
    if [ -n "$g26e_h1" ] && [ "$g26e_h1" = "$g26e_h2" ]; then
      common_test_pass "(e) hash-stability: implement dispatch hashes equal across differing --seq/--dispatch-start-ts with Recorded Starting Position present (age derives from session_id, not dispatch_start_ts)"
    else
      common_test_fail "(e) hash-stability: implement dispatch hashes differ (h1=$g26e_h1 h2=$g26e_h2) -- Recorded Starting Position may have introduced per-cycle-varying content"
    fi
  else
    common_test_fail "(e) hash-stability: could not compute hashes (missing a build)"
  fi

  if [ -n "${g26e_f1:-}" ]; then
    if grep -nE 'mtime|sha256|date \+%s|stat ' "$g26e_f1" >/dev/null 2>&1; then
      common_test_fail "(e) implement dispatch body (with Recorded Starting Position) contains mtime/sha256/date/stat-derived content"
    else
      common_test_pass "(e) implement dispatch body (with Recorded Starting Position) contains no mtime/sha256/date/stat-derived content"
    fi
  else
    common_test_fail "(e) could not check for mtime/sha256/date/stat-derived content (missing build)"
  fi
else
  common_test_fail "Group 26 (e): cycle_plan_dispatch_hash() extraction unavailable (g18_hash_fn empty) -- cannot run hash-stability companion pin"
fi

# (f) negative control for D1: build two dispatches with the SAME --seq and --dispatch-start-ts
# but DIFFERENT conforming session ids whose epochs differ by more than a day, and assert the two
# digests DIFFER. Without this, case (e) alone is also satisfied by an implementation that
# silently emits no age at all.
G26_SESSION_B_EPOCH=$(( G26_SESSION_EPOCH + 200000 ))
G26_SESSION_B="sess_${G26_SESSION_B_EPOCH}_g26fixtureb"
if [ -n "$g18_hash_fn" ]; then
  run_sut implement --clean --seq 2606 --dispatch-start-ts 5555555555 --session "$G26_SESSION"
  if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
    g26f_f1="$WORKDIR/g26-dispatch-f1.md"
    cp "$LAST_DISPATCH_FILE" "$g26f_f1"
  else
    common_test_fail "(f) negative control: first implement build did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
  fi

  run_sut implement --clean --seq 2606 --dispatch-start-ts 5555555555 --session "$G26_SESSION_B"
  if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
    g26f_f2="$WORKDIR/g26-dispatch-f2.md"
    cp "$LAST_DISPATCH_FILE" "$g26f_f2"
  else
    common_test_fail "(f) negative control: second implement build did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
  fi

  if [ -n "${g26f_f1:-}" ] && [ -n "${g26f_f2:-}" ]; then
    g26f_h1=$(bash -c "$g18_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g26f_f1")
    g26f_h2=$(bash -c "$g18_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g26f_f2")
    if [ -n "$g26f_h1" ] && [ "$g26f_h1" != "$g26f_h2" ]; then
      common_test_pass "(f) negative control: implement dispatch hashes differ across differing session epochs with --seq/--dispatch-start-ts held fixed"
    else
      common_test_fail "(f) negative control: hashes equal (h1=$g26f_h1 h2=$g26f_h2) -- the age clause may not be rendering at all"
    fi
  else
    common_test_fail "(f) negative control: could not compute hashes (missing a build)"
  fi
else
  common_test_fail "Group 26 (f): cycle_plan_dispatch_hash() extraction unavailable (g18_hash_fn empty) -- cannot run negative control"
fi

# Restore fixture state (this group set `created` and swapped descriptions repeatedly).
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 27: ## Dispatch Freshness Precheck -- unconditional (research/plan/implement alike, no
# flag gates it), the three positional arguments correctly interpolated, and hash-stable across
# differing dispatch_seq (proving the strip-pattern extension to cycle_plan_dispatch_hash() keeps
# the IDENTICAL DISPATCH HALT live rather than going inert again, the same regression class
# documented in that function's own header comment).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 27: ## Dispatch Freshness Precheck (unconditional, interpolated, hash-stable)"

run_sut research --clean --seq 27a
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Dispatch Freshness Precheck" "research: precheck section present"
  assert_contains "$content" "context/contracts/dispatch-freshness-precheck.md" "research: pointer to dispatch-freshness-precheck.md present"
  assert_contains "$content" "orchestrate-check-dispatch-fresh.sh \"$FIXTURE/${TASK_DIR_REL}\" 27a 999" "research: command interpolated with task_dir_abs, dispatch_seq, task_number"
else
  common_test_fail "(a) research: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut plan --clean --seq 27b
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Dispatch Freshness Precheck" "plan: precheck section present"
  assert_contains "$content" "orchestrate-check-dispatch-fresh.sh \"$FIXTURE/${TASK_DIR_REL}\" 27b 999" "plan: command interpolated"
else
  common_test_fail "(b) plan: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut implement --clean --seq 27c
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "## Dispatch Freshness Precheck" "implement: precheck section present"
  assert_contains "$content" "orchestrate-check-dispatch-fresh.sh \"$FIXTURE/${TASK_DIR_REL}\" 27c 999" "implement: command interpolated"

  # Ordering guard: the section sits immediately after "## Identity" and ahead of
  # "## Description", mirroring the plan's own placement instruction.
  identity_line="$(grep -n "^## Identity$" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)"
  precheck_line="$(grep -n "^## Dispatch Freshness Precheck$" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)"
  description_line="$(grep -n "^## Description$" "$LAST_DISPATCH_FILE" | head -1 | cut -d: -f1)"
  if [ -n "$identity_line" ] && [ -n "$precheck_line" ] && [ -n "$description_line" ] \
    && [ "$identity_line" -lt "$precheck_line" ] && [ "$precheck_line" -lt "$description_line" ]; then
    common_test_pass "implement: precheck section sits between Identity and Description"
  else
    common_test_fail "implement: expected Identity ($identity_line) < Precheck ($precheck_line) < Description ($description_line)"
  fi

  # Single-occurrence guard.
  precheck_occurrence_count="$(grep -c "## Dispatch Freshness Precheck" "$LAST_DISPATCH_FILE")"
  if [ "$precheck_occurrence_count" -eq 1 ]; then
    common_test_pass "implement: precheck section appears exactly once"
  else
    common_test_fail "implement: expected exactly 1 occurrence, got $precheck_occurrence_count"
  fi
else
  common_test_fail "(c) implement: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# (d) hash-stability companion pin -- same harness as Group 18/24/26: build two implement
# dispatches with the plan file edited and dispatch_seq/dispatch_start_ts differing between them,
# and assert the digests EQUAL -- the mechanical proof that cycle_plan_dispatch_hash()'s strip
# pattern was correctly extended to cover this section's interpolated command line.
if [ -n "$g18_hash_fn" ]; then
  run_sut implement --clean --seq 2701 --dispatch-start-ts 6666666666
  if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
    g27_f1="$WORKDIR/g27-dispatch-1.md"
    cp "$LAST_DISPATCH_FILE" "$g27_f1"
  else
    common_test_fail "(d) hash-stability: first implement build did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
  fi

  echo "### Phase 4: Added between Group 27 builds [NOT STARTED]" >> "$FIXTURE/${TASK_DIR_REL}/plans/01_fixture-plan.md"

  run_sut implement --clean --seq 2702 --dispatch-start-ts 7777777777
  if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
    g27_f2="$WORKDIR/g27-dispatch-2.md"
    cp "$LAST_DISPATCH_FILE" "$g27_f2"
  else
    common_test_fail "(d) hash-stability: second implement build did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
  fi

  if [ -n "${g27_f1:-}" ] && [ -n "${g27_f2:-}" ]; then
    g27_h1=$(bash -c "$g18_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f1")
    g27_h2=$(bash -c "$g18_hash_fn"$'\n''cycle_plan_dispatch_hash "$1"' _ "$g27_f2")
    if [ -n "$g27_h1" ] && [ "$g27_h1" = "$g27_h2" ]; then
      common_test_pass "(d) hash-stability: implement dispatch hashes equal across differing dispatch_seq with the precheck section present (strip pattern correctly extended)"
    else
      common_test_fail "(d) hash-stability: implement dispatch hashes differ (h1=$g27_h1 h2=$g27_h2) -- the precheck command line's strip pattern may be missing or wrong"
    fi
  else
    common_test_fail "(d) hash-stability: could not compute hashes (missing a build)"
  fi
else
  common_test_fail "Group 27 (d): cycle_plan_dispatch_hash() extraction unavailable (g18_hash_fn empty) -- cannot run hash-stability pin"
fi

# Restore fixture state (this group appended a phase to the plan file).
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 28: --dirty-warning -- flag absent yields no "## Dirty Tree Warning" section, byte-
# identical to a pre-flag build; flag present (a compact-JSON warning object, matching
# scripts/lib/batch-admission-lib.sh's own shape) emits the section via
# batch_admission_dirty_warning_render's `dispatch` audience: the do-not-stage sentence, every
# named path, and (when present) the /meta suggestion block. Phase-agnostic, like
# --pending-gate-finding: orchestrate-cycle-plan.sh threads it once per dispatched task
# regardless of phase.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 28: --dirty-warning emits '## Dirty Tree Warning' (byte-identity when absent, dispatch-audience render when present)"

run_sut implement --clean --seq 28 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_no_dw="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content_no_dw" "Dirty Tree Warning" "implement (no --dirty-warning): section absent"
  cp "$LAST_DISPATCH_FILE" "$WORKDIR/dispatch-no-dw.md"
else
  common_test_fail "implement (no --dirty-warning): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Also pin the explicit-null and empty-string forms as equivalent to absence (the same
# empty-value-skips-flag convention every other flag in this file follows).
run_sut implement --clean --seq 28 --dispatch-start-ts 1234567890 --dirty-warning "null"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  assert_not_contains "$(cat "$LAST_DISPATCH_FILE")" "Dirty Tree Warning" "implement (--dirty-warning null): section absent"
else
  common_test_fail "implement (--dirty-warning null): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

DW_JSON='{"computed_at":"2026-12-06T00:00:00Z","first_cycle":true,"replayed":false,"count":1,"state_territory":["specs",".claude-extensions.json",".memory"],"paths":[{"path":"src/leftover.txt","cause":{"layer1":"unknown","layer1_remedy":"No specific shape matched this path; inspect it directly before relying on any automatic remedy.","layer2_writer":"","layer2_suggestion":"","layer3_commit":""}}]}'
run_sut implement --clean --seq 28 --dispatch-start-ts 1234567890 --dirty-warning "$DW_JSON"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_dw="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_dw" "## Dirty Tree Warning" "implement (--dirty-warning): section heading present"
  assert_contains "$content_dw" "src/leftover.txt" "implement (--dirty-warning): names the dirty path"
  assert_contains "$content_dw" "did not create them" "implement (--dirty-warning): states the dispatch did not create the dirt"
  assert_contains "$content_dw" "must never stage" "implement (--dirty-warning): states this dispatch's commits must never stage them"
  if diff -q "$WORKDIR/dispatch-no-dw.md" "$LAST_DISPATCH_FILE" >/dev/null 2>&1; then
    common_test_fail "implement (--dirty-warning): expected a diff against the no-flag dispatch file, got none"
  else
    common_test_pass "implement (--dirty-warning): differs from the no-flag dispatch file"
  fi
else
  common_test_fail "implement (--dirty-warning): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# A layer-2-attributed path additionally renders the /meta suggestion block.
DW_JSON_L2='{"computed_at":"2026-12-06T00:00:00Z","first_cycle":true,"replayed":false,"count":1,"state_territory":["specs",".claude-extensions.json",".memory"],"paths":[{"path":".slice-plans/plan1.json","cause":{"layer1":"slice-plan-dir","layer1_remedy":"This is the declared slice_plan_dir; commit the division plan here, or discard it, before relying on a clean primary tree.","layer2_writer":"/slice --plan (STEP 4a)","layer2_suggestion":"SUGGESTED FOLLOW-UP: file a /meta task in the global source store ($CLAUDE_AGENT_GLOBAL_ROOT, default ~/.config/nvim) so /slice --plan (STEP 4a) commits its own output at agent-system/extensions/git/commands/slice.md instead of leaving it uncommitted.","layer3_commit":""}}]}'
run_sut implement --clean --seq 28 --dispatch-start-ts 1234567890 --dirty-warning "$DW_JSON_L2"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_dw_l2="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_dw_l2" ".slice-plans/plan1.json" "implement (--dirty-warning, layer-2 attributed): names the path"
  assert_contains "$content_dw_l2" "SUGGESTED FOLLOW-UP" "implement (--dirty-warning, layer-2 attributed): renders the /meta suggestion block"
  assert_contains "$content_dw_l2" "agent-system/extensions/git/commands/slice.md" "implement (--dirty-warning, layer-2 attributed): suggestion names the writer's source-store path"
else
  common_test_fail "implement (--dirty-warning, layer-2 attributed): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# research/plan: phase-agnostic, like --pending-gate-finding.
run_sut research --clean --seq 28 --dirty-warning "$DW_JSON"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  assert_contains "$(cat "$LAST_DISPATCH_FILE")" "## Dirty Tree Warning" "research (--dirty-warning): section present (phase-agnostic)"
else
  common_test_fail "research (--dirty-warning): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut plan --clean --seq 28 --dirty-warning "$DW_JSON"
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  assert_contains "$(cat "$LAST_DISPATCH_FILE")" "## Dirty Tree Warning" "plan (--dirty-warning): section present (phase-agnostic)"
else
  common_test_fail "plan (--dirty-warning): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Restore fixture state.
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 29: --spec-from-report ('## Spec (No Plan)', report resolution, byte-identity when absent) and --plan-tier (light/phased, byte-identity when absent, rejected unrecognised value)"

run_sut implement --clean --seq 29
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g29_noflag="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_g29_noflag" "## Plan" "implement (no --spec-from-report): '## Plan' section present"
  assert_not_contains "$content_g29_noflag" "## Spec (No Plan)" "implement (no --spec-from-report): '## Spec (No Plan)' absent"
else
  common_test_fail "implement (no --spec-from-report): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut implement --clean --seq 29 --spec-from-report
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g29_spec="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_g29_spec" "## Spec (No Plan)" "implement (--spec-from-report): '## Spec (No Plan)' section present"
  assert_not_contains "$content_g29_spec" "## Plan" "implement (--spec-from-report): '## Plan' section absent"
  assert_contains "$content_g29_spec" "spec_report_path: ${TASK_DIR_REL}/reports/01_fixture-report.md" "implement (--spec-from-report): resolves the report path from state.json artifacts[]"
  assert_not_contains "$content_g29_spec" "- plan_path:" "implement (--spec-from-report): no plan_path line"
  assert_contains "$content_g29_spec" "implement_direct" "implement (--spec-from-report): names the accepted implement_direct verdict"
  assert_contains "$content_g29_spec" '```json' "implement (--spec-from-report): Continuation json body still present (shared, not plan-specific)"
else
  common_test_fail "implement (--spec-from-report): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut plan --clean --seq 29
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  assert_not_contains "$(cat "$LAST_DISPATCH_FILE")" "plan_tier" "plan (no --plan-tier): plan_tier line absent"
else
  common_test_fail "plan (no --plan-tier): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut plan --clean --seq 29 --plan-tier light
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  assert_contains "$(cat "$LAST_DISPATCH_FILE")" "- plan_tier: light" "plan (--plan-tier light): plan_tier line present with the right value"
else
  common_test_fail "plan (--plan-tier light): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut plan --clean --seq 29 --plan-tier phased
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  assert_contains "$(cat "$LAST_DISPATCH_FILE")" "- plan_tier: phased" "plan (--plan-tier phased): plan_tier line present with the right value"
else
  common_test_fail "plan (--plan-tier phased): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

bad_tier_out="$(SKILL_REPO_ROOT="$FIXTURE" bash "$SUT" "$TASK_NUM" plan --session sess_test_fixture --seq 29 --plan-tier bogus 2>&1)"
bad_tier_rc=$?
if [ "$bad_tier_rc" -eq 2 ] && echo "$bad_tier_out" | grep -q "must be 'light' or 'phased'"; then
  common_test_pass "plan (--plan-tier bogus): rejected loudly (exit 2) naming the valid values, never silently ignored"
else
  common_test_fail "plan (--plan-tier bogus): expected exit 2 naming the valid values, got exit=$bad_tier_rc output=$bad_tier_out"
fi

# Restore fixture state.
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 30: --spec-from-description ('## Spec (No Plan — Description)', description resolution, byte-identity when absent, mutual exclusion with --spec-from-report)"

run_sut implement --clean --seq 30
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g30_noflag="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_g30_noflag" "## Plan" "implement (no --spec-from-description): '## Plan' section present"
  assert_not_contains "$content_g30_noflag" "## Spec (No Plan — Description)" "implement (no --spec-from-description): '## Spec (No Plan — Description)' absent"
  assert_not_contains "$content_g30_noflag" "## Spec (No Plan)" "implement (no --spec-from-description): '## Spec (No Plan)' absent"
else
  common_test_fail "implement (no --spec-from-description): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

run_sut implement --clean --seq 30 --spec-from-description
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g30_spec="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_g30_spec" "## Spec (No Plan — Description)" "implement (--spec-from-description): '## Spec (No Plan — Description)' section present"
  assert_not_contains "$content_g30_spec" "## Plan" "implement (--spec-from-description): '## Plan' section absent"
  assert_not_contains "$content_g30_spec" "## Spec (No Plan)" "implement (--spec-from-description): the report-backed section name is absent (distinct section)"
  assert_contains "$content_g30_spec" "Fixture task description for orchestrate-build-dispatch.sh test suite" "implement (--spec-from-description): renders the resolved task description verbatim"
  assert_not_contains "$content_g30_spec" "- plan_path:" "implement (--spec-from-description): no plan_path line"
  assert_not_contains "$content_g30_spec" "spec_report_path:" "implement (--spec-from-description): no spec_report_path line"
  assert_contains "$content_g30_spec" "NO RESEARCH ROUND" "implement (--spec-from-description): carries the unvalidated-premise sentence"
  assert_contains "$content_g30_spec" "premise re-validation" "implement (--spec-from-description): carries the premise-re-validation obligation"
  assert_contains "$content_g30_spec" '```json' "implement (--spec-from-description): Continuation json body still present (shared, not plan-specific)"
else
  common_test_fail "implement (--spec-from-description): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Byte-identity when absent: a build at the SAME seq with neither spec flag is unaffected by
# --spec-from-description's mere existence -- re-run the no-flag case and diff against the first
# no-flag capture above.
run_sut implement --clean --seq 30
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g30_noflag2="$(cat "$LAST_DISPATCH_FILE")"
  if [ "$content_g30_noflag2" = "$content_g30_noflag" ]; then
    common_test_pass "implement (no --spec-from-description, repeated): byte-identical to the first no-flag build"
  else
    common_test_fail "implement (no --spec-from-description, repeated): diverged from the first no-flag build"
  fi
else
  common_test_fail "implement (no --spec-from-description, repeated): SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Mutual exclusion: both spec flags together exit non-zero, never silently picking one.
both_spec_out="$(SKILL_REPO_ROOT="$FIXTURE" bash "$SUT" "$TASK_NUM" implement --session sess_test_fixture --seq 30 --spec-from-report --spec-from-description 2>&1)"
both_spec_rc=$?
if [ "$both_spec_rc" -ne 0 ] && echo "$both_spec_out" | grep -q "mutually exclusive"; then
  common_test_pass "implement (--spec-from-report + --spec-from-description together): rejected loudly (non-zero exit) naming mutual exclusion"
else
  common_test_fail "implement (--spec-from-report + --spec-from-description together): expected a non-zero exit naming mutual exclusion, got exit=$both_spec_rc output=$both_spec_out"
fi

# Restore fixture state.
build_fixture

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 31: <solver-cloud-context> injection -- gated via routing_lookup_flat "solver_cloud"
# "$task_type" (the flat one-level ladder, same as hard_contracts_block). A declared task type
# with a readable policy (ceiling + shape) receives the block; an UNDECLARED task type with the
# SAME manifest/policy receives nothing (regression guard that gating is real, not
# unconditional like lean_readiness_context); a declared type with NO readable policy (the lib
# absent) receives nothing (absent-safe, matching every other Stage 3.5 output's degrade-to-
# empty contract); and --offload-ceiling N overrides the policy's own ceiling for exactly one
# invocation, never replacing the shape. STUB policy-lib throughout (never the real solver
# extension), so this suite stays independent of solver-offload-policy-lib.sh's own real
# file-reading logic, which test-solver-offload-policy.sh already covers.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
#
# Cases 5-8 cover the three-branch render keyed on the policy's default_solve_site: a resolved
# `cloud` site states where solving BELONGS (and its over-ceiling arm refuses a local solve as
# the remedy); an UNRESOLVED site renders byte-identically to the pre-change build; and
# `--solve-local` wins over any policy site while still obeying the routing gate.
common_test_info "Group 31: <solver-cloud-context> injection (declared/undeclared task_type, absent policy, --offload-ceiling override, default_solve_site branches, --solve-local)"

# install_solver_cloud_manifest TASK_TYPE -- declares solver_cloud for exactly TASK_TYPE in a
# fixture solver extension manifest at the fixture's own .claude/extensions/solver/manifest.json
# (the deployed-tree location routing_lookup_flat's default ROUTE_MANIFEST_ROOT resolves
# against, with CWD at SKILL_REPO_ROOT -- the same mechanism Group 15's lean stub relies on).
install_solver_cloud_manifest() {
  local tt="$1"
  mkdir -p "$FIXTURE/.claude/extensions/solver"
  cat > "$FIXTURE/.claude/extensions/solver/manifest.json" <<EOF
{"name": "solver", "solver_cloud": {"${tt}": ["solver"]}}
EOF
}
remove_solver_cloud_manifest() {
  rm -rf "$FIXTURE/.claude/extensions/solver"
}

# install_solver_stub_policy_lib CEILING_OR_EMPTY SHAPE_JSON_OR_EMPTY [SITE_OR_EMPTY] -- deploys
# a stub solver-offload-policy-lib.sh at the fixture's .claude/scripts/lib/. Each of
# solver_offload_ceiling_usd/solver_offload_default_shape/solver_offload_default_solve_site
# echoes its OWN given literal value and returns 0, or (when given empty) returns 1 with no
# output -- signature-compatible with the real reader's absent-safe contract, without depending
# on a real policy file on disk.
#
# The third parameter defaults to EMPTY, which emits a solver_offload_default_solve_site that
# returns 1 -- the unresolved-site branch. Omitting it therefore reproduces a pre-change build
# exactly, which is what lets the existing cases below stay unchanged and what the byte-identity
# case asserts against.
install_solver_stub_policy_lib() {
  local ceiling="$1" shape="$2" site="${3:-}"
  mkdir -p "$FIXTURE/.claude/scripts/lib"
  {
    echo '#!/usr/bin/env bash'
    if [ -n "$ceiling" ]; then
      echo "solver_offload_ceiling_usd() { echo '${ceiling}'; return 0; }"
    else
      echo 'solver_offload_ceiling_usd() { return 1; }'
    fi
    if [ -n "$shape" ]; then
      echo "solver_offload_default_shape() { echo '${shape}'; return 0; }"
    else
      echo 'solver_offload_default_shape() { return 1; }'
    fi
    if [ -n "$site" ]; then
      echo "solver_offload_default_solve_site() { echo '${site}'; return 0; }"
    else
      echo 'solver_offload_default_solve_site() { return 1; }'
    fi
  } > "$FIXTURE/.claude/scripts/lib/solver-offload-policy-lib.sh"
  chmod +x "$FIXTURE/.claude/scripts/lib/solver-offload-policy-lib.sh"
}

# extract_solver_cloud_block FILE -- echoes exactly the <solver-cloud-context> ...
# </solver-cloud-context> region of a built dispatch file, for a byte comparison rather than a
# substring match.
extract_solver_cloud_block() {
  sed -n '/^<solver-cloud-context>$/,/^<\/solver-cloud-context>$/p' "$1"
}
remove_solver_stub_policy_lib() {
  rm -f "$FIXTURE/.claude/scripts/lib/solver-offload-policy-lib.sh"
}

STUB_SHAPE='{"provider":"hetzner","server_type":"ccx43","location":"hel1"}'

# Case 1 (declared type + readable policy): task_type stays "general" by default in the
# fixture -- switch it to "solver" (the declared type) for this case.
cp "$FIXTURE/specs/state.json" "$WORKDIR/g31-state-backup.json"
tmp_state=$(mktemp)
jq '.active_projects[0].task_type = "solver"' "$FIXTURE/specs/state.json" > "$tmp_state"
mv "$tmp_state" "$FIXTURE/specs/state.json"
install_solver_cloud_manifest "solver"
install_solver_stub_policy_lib "5.00" "$STUB_SHAPE"

run_sut implement --seq 31
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "<solver-cloud-context>" "Case 1 (declared type, readable policy): block present"
  assert_contains "$content" "up to \$5.00" "Case 1: states the standing ceiling"
  assert_contains "$content" "the standing policy file" "Case 1: attributes the ceiling to the standing policy file"
  assert_contains "$content" "hetzner ccx43/hel1" "Case 1: states the default shape"
else
  common_test_fail "Group 31 Case 1: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case 2 (undeclared type, SAME manifest/policy): switch task_type to "general" (not declared
# for solver_cloud in the fixture manifest) -- block must be absent. This is the gating
# regression guard: unlike lean_readiness_context (unconditional), this injection is NOT
# unconditional, so an undeclared type with an otherwise-fully-satisfied policy must still see
# nothing.
tmp_state=$(mktemp)
jq '.active_projects[0].task_type = "general"' "$FIXTURE/specs/state.json" > "$tmp_state"
mv "$tmp_state" "$FIXTURE/specs/state.json"
run_sut implement --seq 31
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "<solver-cloud-context>" "Case 2 (undeclared type): block absent despite a fully-readable policy"
else
  common_test_fail "Group 31 Case 2: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case 3 (declared type, NO readable policy -- the lib itself absent): block absent, no build
# failure (the WARN-never-BLOCK / degrade-to-empty contract every other Stage 3.5 output holds).
tmp_state=$(mktemp)
jq '.active_projects[0].task_type = "solver"' "$FIXTURE/specs/state.json" > "$tmp_state"
mv "$tmp_state" "$FIXTURE/specs/state.json"
remove_solver_stub_policy_lib
run_sut implement --seq 31
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "<solver-cloud-context>" "Case 3 (declared type, no policy lib): block absent"
  common_test_pass "Case 3: dispatch build still exits 0 (an absent policy file offloads nothing, never a build failure)"
else
  common_test_fail "Group 31 Case 3: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR) -- an absent policy must never break the dispatch build"
fi

# Case 4 (--offload-ceiling override, this invocation only): restore the policy lib (ceiling
# 5.00), then pass --offload-ceiling 2.50 -- the rendered block must show 2.50 and attribute it
# to the override, never 5.00 / "the standing policy file". The shape is unaffected (the
# override replaces only the ceiling, never the default_shape).
install_solver_stub_policy_lib "5.00" "$STUB_SHAPE"
run_sut implement --seq 31 --offload-ceiling 2.50
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "<solver-cloud-context>" "Case 4 (--offload-ceiling): block present"
  assert_contains "$content" "up to \$2.50" "Case 4: states the OVERRIDE ceiling, not the standing one"
  assert_contains "$content" "--offload-ceiling (this invocation only)" "Case 4: attributes the ceiling to the per-invocation override"
  assert_not_contains "$content" "up to \$5.00" "Case 4: the standing ceiling's own value is NOT rendered once overridden"
  assert_contains "$content" "hetzner ccx43/hel1" "Case 4: the default shape is unaffected by the ceiling override"
else
  common_test_fail "Group 31 Case 4: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ─── default_solve_site branches (Cases 5-8) ───────────────────────────────────────────────────
# The render is three branches in descending precedence: --solve-local given; the policy's
# default_solve_site resolved; otherwise unresolved-and-byte-identical-to-before.

# Case 5 (site=cloud, no flag): the block states where solving BELONGS, not that a machine
# *can* run it; it names the both-places failure; and its over-ceiling arm explicitly refuses a
# local solve as the remedy, as does its plan-phase sentence.
install_solver_stub_policy_lib "5.00" "$STUB_SHAPE" "cloud"
run_sut implement --seq 31
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "belongs on a rented machine" "Case 5 (site=cloud): solving is stated to BELONG on the rented machine"
  assert_contains "$content" "not a choice to weigh" "Case 5: the site is stated as policy, not as agent discretion"
  assert_contains "$content" "solves in BOTH places is a failure" "Case 5: a double solve is named as a failure"
  assert_contains "$content" "do NOT offload on your own say-so" "Case 5: the over-ceiling arm still refuses to offload unilaterally"
  assert_contains "$content" "solver-offload-ledger.sh record-candidate" "Case 5: recording the candidate stays mandatory"
  assert_contains "$content" "you never choose a local solve" "Case 5: no arm of the ladder lets an agent solve here"
  assert_contains "$content" "leave the solve owed and recorded" "Case 5: an obstacle leaves the solve owed rather than local"
  assert_contains "$content" "A plan phase that sites its solving here has no effect" "Case 5: a plan's local annotation does not override a resolved cloud site"
  assert_contains "$content" "judge the cost of the whole group, never of one check" "Case 5: cost is judged for the grouped work"
  assert_not_contains "$content" "fall back to a local solve" "Case 5: the local fallback is not offered"
  assert_contains "$content" "blocking user_decision" "Case 5: the over-ceiling arm can still park and ask when the local run is judged unaffordable or unsafe"
  assert_not_contains "$content" "a rented machine can run it instead of this one" "Case 5: the permissive pre-change wording is gone once a site resolves"
else
  common_test_fail "Group 31 Case 5: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case 5b (site=local, no flag): a plan phase may override a resolved LOCAL site. The resolved
# cloud arm says the opposite (Case 5), since a plan may not bring solving back here.
install_solver_stub_policy_lib "5.00" "$STUB_SHAPE" "local"
run_sut implement --seq 31
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "belongs on THIS machine" "Case 5b (site=local): solving is stated to belong on this machine"
  assert_contains "$content" "A plan phase may override this resolved site" "Case 5b: the precedence sentence renders in the resolved-local arm too"
else
  common_test_fail "Group 31 Case 5b: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case 6 (ABSENT site, no flag): BYTE-IDENTICAL to the pre-change render. This is a byte
# comparison of the whole block against a fixture captured from the pre-change script at the
# task's starting commit -- deliberately NOT assert_contains, because the existing Case 1
# fragment checks would pass straight through a wording drift in this branch, which is exactly
# the guarantee ("absent -> unchanged") that must not be allowed to erode.
PRECHANGE_SOLVER_BLOCK="${WORKDIR}/g31-prechange-solver-block.txt"
cat > "$PRECHANGE_SOLVER_BLOCK" <<'PRECHANGE_EOF'
<solver-cloud-context>
Cloud offload exists for this build: a rented machine can run it instead of this one.
Standing authorization: up to $5.00 for one run, from the standing policy file.
Default shape: hetzner ccx43/hel1.
Under this ceiling: offload (solver-offload-run.sh) and report what it cost in your own artifact/summary -- an ordinary agent decision, no user_decision needed.
Over this ceiling: do NOT offload. Record the candidate (solver-offload-ledger.sh record-candidate) and return a blocking user_decision naming the exact target and estimate -- it parks and surfaces at the next turn boundary. See context/project/solver/domain/offload-authorization.md for the full ladder.
</solver-cloud-context>
PRECHANGE_EOF
install_solver_stub_policy_lib "5.00" "$STUB_SHAPE" ""
run_sut implement --seq 31
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  extract_solver_cloud_block "$LAST_DISPATCH_FILE" > "${WORKDIR}/g31-actual-solver-block.txt"
  if cmp -s "$PRECHANGE_SOLVER_BLOCK" "${WORKDIR}/g31-actual-solver-block.txt"; then
    common_test_pass "Case 6 (site unresolved, no flag): the rendered block is BYTE-IDENTICAL to the pre-change render"
  else
    common_test_fail "Case 6 (site unresolved, no flag): rendered block is NOT byte-identical to the pre-change render" \
      "$(diff "$PRECHANGE_SOLVER_BLOCK" "${WORKDIR}/g31-actual-solver-block.txt" 2>&1 | head -20)"
  fi
else
  common_test_fail "Group 31 Case 6: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case 7 (--solve-local over a site=cloud policy): the flag wins over the policy site, the local
# solve is attributed to the explicit ask, and the shape is untouched.
install_solver_stub_policy_lib "5.00" "$STUB_SHAPE" "cloud"
run_sut implement --seq 31 --solve-local
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "Solving stays on THIS machine" "Case 7 (--solve-local over site=cloud): the flag wins over the policy site"
  assert_contains "$content" "explicitly asked for" "Case 7: the local solve is attributed to the explicit ask"
  assert_contains "$content" "ASKED FOR rather than fallen back to" "Case 7: the artifact is instructed to distinguish the asked-for case from a silent fallback"
  assert_contains "$content" "this invocation only, no sticky state" "Case 7: the flag is stated to carry no sticky state"
  assert_not_contains "$content" "belongs on a rented machine" "Case 7: the cloud mandate wording is NOT also rendered (one branch, never both)"
  assert_contains "$content" "hetzner ccx43/hel1" "Case 7: the default shape is unaffected by the flag"
else
  common_test_fail "Group 31 Case 7: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# ─── --sibling-cloud-targets advisory (Cases 9-12) ──────────────────────────────────────────────
# The advisory is appended INSIDE the existing <solver-cloud-context> block, never outside it,
# and is absent whenever the flag itself is absent/empty/unparseable (Case 6 above already pins
# that the unresolved-site branch stays byte-identical with no flag given at all -- these cases
# exercise the flag's OWN positive-content render, back on the declared-type + readable-policy
# setup Case 1/4 used). Sibling identifiers below are fixture numbers for this suite only, never
# a citation of a real orchestrator task -- labels say "sibling #N", matching this file's own
# "candidate #N" convention, per rules/no-task-references-in-deliverables.md.
install_solver_stub_policy_lib "5.00" "$STUB_SHAPE"

# Case 9 (one sibling target): the advisory names the sibling, its repo/package, and its
# target, and decides nothing.
run_sut implement --seq 31 --sibling-cloud-targets '[{"task_number":808,"repo":"sapience-hackathon","package":"LogosAgentSystems","target":"ControlsReach"}]'
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "<solver-cloud-context>" "Case 9 (one sibling target): block present"
  assert_contains "$content" "808:" "Case 9: names the sibling (fixture #808)"
  assert_contains "$content" "sapience-hackathon" "Case 9: names the sibling's declared repo"
  assert_contains "$content" "LogosAgentSystems" "Case 9: names the sibling's declared package"
  assert_contains "$content" "ControlsReach" "Case 9: names the sibling's declared target"
  assert_contains "$content" "Neither task is obliged to offload" "Case 9: the advisory decides nothing"
  assert_contains "$content" "no-offload-command-decision.md" "Case 9: cites the standing implicit-decision ruling by filename"
else
  common_test_fail "Group 31 Case 9: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case 10 (several entries, no shared repo+package): each sibling is named, with neither
# emphasized -- confirms the advisory does not spuriously claim a shared-machine opportunity
# when none exists.
run_sut implement --seq 31 --sibling-cloud-targets '[{"task_number":808,"repo":"repoA","package":"PackageA","target":"TargetA"},{"task_number":826,"repo":"repoB","package":"PackageB","target":"TargetB"}]'
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "808:" "Case 10 (different repos): names the first sibling (fixture #808)"
  assert_contains "$content" "826:" "Case 10: names the second sibling (fixture #826)"
  assert_not_contains "$content" "same repo and package" "Case 10: no shared-machine emphasis when repos/packages differ"
else
  common_test_fail "Group 31 Case 10: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case 11 (same-repo/same-package pair): two DISTINCT siblings declaring the SAME repo and
# package get the shared-machine emphasis -- the one case that can actually share a single
# rented machine's provision via solver-offload-run.sh's own repeated --target support.
run_sut implement --seq 31 --sibling-cloud-targets '[{"task_number":808,"repo":"sapience-hackathon","package":"LogosAgentSystems","target":"ControlsReach"},{"task_number":826,"repo":"sapience-hackathon","package":"LogosAgentSystems","target":"OtherTarget"}]'
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content" "same repo and package" "Case 11 (shared repo+package): the shared-machine emphasis is rendered"
  assert_contains "$content" "808:" "Case 11: names the first sibling (fixture #808)"
  assert_contains "$content" "826:" "Case 11: names the second sibling (fixture #826)"
  assert_contains "$content" "several repeated --target flags" "Case 11: names the multi-target mechanism that lets one provision carry both"
else
  common_test_fail "Group 31 Case 11: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Case 12 (absent-safe degrade): an empty array and an unparseable value both leave the block
# WITHOUT the sibling-advisory section -- byte-identical to a build with no flag at all (Case
# 1/4/9's identical ceiling+shape setup, minus the advisory).
run_sut implement --seq 31 --sibling-cloud-targets '[]'
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "Declared sibling cloud offload targets" "Case 12a (empty array): no advisory section rendered"
else
  common_test_fail "Group 31 Case 12a: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi
run_sut implement --seq 31 --sibling-cloud-targets 'not-json'
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "Declared sibling cloud offload targets" "Case 12b (unparseable value): no advisory section rendered, and the build still exits 0"
else
  common_test_fail "Group 31 Case 12b: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR) -- an unparseable --sibling-cloud-targets value must never break the dispatch build"
fi

# Case 8 (--solve-local on an UNDECLARED task type): still nothing. This re-runs Case 2's gating
# regression guard against the new branch -- the flag must not make the block appear for a task
# type the manifest never declared solver_cloud for.
tmp_state=$(mktemp)
jq '.active_projects[0].task_type = "general"' "$FIXTURE/specs/state.json" > "$tmp_state"
mv "$tmp_state" "$FIXTURE/specs/state.json"
run_sut implement --seq 31 --solve-local
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content="$(cat "$LAST_DISPATCH_FILE")"
  assert_not_contains "$content" "<solver-cloud-context>" "Case 8 (--solve-local, undeclared type): block still absent -- the flag does not bypass the routing gate"
else
  common_test_fail "Group 31 Case 8: SUT did not exit 0 (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

# Restore the original fixture state (no solver manifest, no stub policy lib, original
# task_type) for any suite appended after this one.
remove_solver_cloud_manifest
remove_solver_stub_policy_lib
cp "$WORKDIR/g31-state-backup.json" "$FIXTURE/specs/state.json"
rm -f "$WORKDIR/g31-state-backup.json"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Group 32: the two-cycle solver-offload-authorization non-replay test, modelled directly on
# Group 16's push-consent precedent above, pinning D1's amended design (plan's Decisions
# section): an over-ceiling turn-boundary answer is recorded with --obligation naming the exact
# target and estimate, and cycle N+1's dispatch renders it under "## Prior Decisions" carrying
# BOTH the Obligation: line AND the verify-discharge instruction -- never a standing blank
# cheque silently re-authorizing a LATER, different estimate for the same task.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Group 32: two-cycle solver-offload-authorization non-replay (Obligation line + verify-discharge instruction)"

# Cycle N: record the over-ceiling Q&A in .decisions.json WITH --obligation, exactly as
# orchestrate-record-decision.sh's documented contract and offload-authorization.md's ladder
# require for this leg (D1's amendment -- never recorded without an obligation).
cat > "$DECISIONS_FILE" <<'EOF'
[
  {
    "question": "Offloading target 'fixture-build' is estimated at $7.00-$9.00, over the $5.00 standing ceiling. Authorize this one run?",
    "answer": "Yes, authorized for this one run at up to $9.00 for target 'fixture-build'.",
    "obligation": "Offload target 'fixture-build' for up to $9.00 and report the actual spend in this cycle's own summary/artifact.",
    "cycle": 1,
    "timestamp": "2026-09-29T23:54:31Z"
  }
]
EOF

# Cycle N+1: build the next dispatch for the same task and confirm BOTH the Obligation line
# (carrying the exact target and estimate, never a bare "trust me") and the verify-discharge
# instruction are rendered -- the mechanism that keeps a one-time answer from reading as a
# standing authorization for a later, different estimate.
run_sut implement --clean --seq 32 --dispatch-start-ts 1234567890
if [ "$LAST_EXIT" -eq 0 ] && [ -f "$LAST_DISPATCH_FILE" ]; then
  content_g32="$(cat "$LAST_DISPATCH_FILE")"
  assert_contains "$content_g32" "## Prior Decisions" "two-cycle (offload): cycle N+1 dispatch renders Prior Decisions"
  assert_contains "$content_g32" "Offload target 'fixture-build' for up to \$9.00" "two-cycle (offload): the Obligation: line carries the exact target and estimate verbatim"
  assert_contains "$content_g32" "Obligation: Offload target 'fixture-build'" "two-cycle (offload): the Obligation: label itself is rendered"
  assert_contains "$content_g32" "verify the route actually" "two-cycle (offload): the verify-discharge instruction is rendered alongside the obligation"
  assert_contains "$content_g32" "do NOT re-ask the original question above" "two-cycle (offload): a non-discharging route is directed to a NEW user_decision, never a replay"
else
  common_test_fail "two-cycle (offload): SUT did not exit 0 building cycle N+1's dispatch (exit=$LAST_EXIT stderr=$LAST_STDERR)"
fi

rm -f "$DECISIONS_FILE"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Summary
# ═══════════════════════════════════════════════════════════════════════════════════════════════
echo ""
echo "========================================"
echo "test-orchestrate-build-dispatch.sh Summary"
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

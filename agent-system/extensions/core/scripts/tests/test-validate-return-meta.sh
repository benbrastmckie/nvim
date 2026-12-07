#!/usr/bin/env bash
# test-validate-return-meta.sh - Fixture suite for validate-return-meta.sh, asserting it enforces
# the strict artifacts-shape contract from context/formats/return-metadata-file.md: bare-string
# artifacts elements FAIL, well-formed object elements PASS, and --fix performs the unambiguous
# repair without ever running implicitly.
#
# Structural model: test-validate-handoff.sh (mktemp -d workdir with an EXIT-trap cleanup,
# mode=source-store subject resolution -- matching that suite's own rationale: this suite
# validates the validator's own logic under active development in the source store --
# pass()/fail()/info() helpers with integer counters, exit 0 all-pass / 1 any-fail / 2
# environment error).
#
# Covers at minimum: a well-formed file (exit 0), a bare-string array (exit 1), a missing file
# (exit 3), an object missing summary (exit 1), a non-resolving path (exit 1), and a --fix
# round-trip that turns a failing file into a passing one.
#
# ISOLATION CONTRACT (never resolves a path against the live specs/ tree): every case that needs
# an existing-on-disk artifact path builds its own scratch fixture repo (build_fixture_repo(),
# modeled on test-skill-base-lifecycle.sh's helper of the same name) under a mktemp -d WORKDIR,
# and invokes the validator with REPO_ROOT pointed at that scratch repo -- never the real repo
# root. This suite has no dependency on any real numbered specs/ directory, so it is immune to a
# /todo archive or a vault renumbering of any task, including its own former self-reference.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (the
# validator script was not found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

VALIDATOR="$(common_test_resolve_subject "validate-return-meta.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/validate-return-meta.sh" \
  "$SCRIPT_DIR/../validate-return-meta.sh")" || exit 2
common_test_declare_subject "$VALIDATOR"

PASSED=0
FAILED=0


common_test_workdir_init

# ─── build_fixture_repo: a scratch repo root under $1, the validator + its lib copied in ───────
# Modeled on test-skill-base-lifecycle.sh's build_fixture_repo() of the same name: a full,
# isolated repo shape so REPO_ROOT can be pointed at it and no path resolves against the real
# repo. lib/*.sh is copied wholesale (not a hand-picked file list) so a future transitive
# dependency of validate-return-meta.sh is carried along automatically.
build_fixture_repo() {
  local root="$1"
  local validator_src_dir
  validator_src_dir="$(dirname "$VALIDATOR")"
  mkdir -p "$root/.claude/scripts/lib" "$root/specs/999_fixture_task/plans"
  cp "$VALIDATOR" "$root/.claude/scripts/validate-return-meta.sh"
  chmod +x "$root/.claude/scripts/validate-return-meta.sh"
  cp "$validator_src_dir"/lib/*.sh "$root/.claude/scripts/lib/" 2>/dev/null || true
  printf '# fixture plan\n\nSynthetic scratch-repo fixture artifact; never resolved against the live specs/ tree.\n' \
    > "$root/specs/999_fixture_task/plans/01_fixture-plan.md"

  # Registered extension-local terminal-status manifests, in the real deployed-tree shape
  # ($root/.claude/extensions/*/manifest.json), so the validator's DEFAULT (non-override) registry
  # resolution exercises the real two-tier mechanism end to end, not an env-var shortcut. Mirrors
  # the four real manifest declarations (core/description_updated, filetypes/converted,
  # founder/consulted, present/assembled).
  mkdir -p "$root/.claude/extensions/core" "$root/.claude/extensions/filetypes" \
    "$root/.claude/extensions/founder" "$root/.claude/extensions/present"
  cat > "$root/.claude/extensions/core/manifest.json" <<'EOF'
{"name": "core", "version": "1.0.0", "description": "fixture",
 "return_meta_terminal_statuses": {"description_updated": "fixture rationale"}}
EOF
  cat > "$root/.claude/extensions/filetypes/manifest.json" <<'EOF'
{"name": "filetypes", "version": "1.0.0", "description": "fixture",
 "return_meta_terminal_statuses": {"converted": "fixture rationale"}}
EOF
  cat > "$root/.claude/extensions/founder/manifest.json" <<'EOF'
{"name": "founder", "version": "1.0.0", "description": "fixture",
 "return_meta_terminal_statuses": {"consulted": "fixture rationale"}}
EOF
  cat > "$root/.claude/extensions/present/manifest.json" <<'EOF'
{"name": "present", "version": "1.0.0", "description": "fixture",
 "return_meta_terminal_statuses": {"assembled": "fixture rationale"}}
EOF
}

FIXTURE_REPO="$WORKDIR/fixture-repo"
build_fixture_repo "$FIXTURE_REPO"
# Repoint VALIDATOR at the scratch copy now that the fixture repo exists, keeping the exit-2
# environment-error branch above intact for the case where no source copy was found at all.
VALIDATOR="$FIXTURE_REPO/.claude/scripts/validate-return-meta.sh"

# A path that resolves on disk relative to REPO_ROOT="$FIXTURE_REPO" ONLY -- a synthetic scratch
# fixture, never a real numbered specs/ task directory. See the ISOLATION CONTRACT note at the
# top of this file.
EXISTING_PATH="specs/999_fixture_task/plans/01_fixture-plan.md"

# ─── assert_exit <name> <expected-exit> <json-content> [extra-args...] ────────────────────────
assert_exit() {
  local name="$1" expected="$2" content="$3"
  shift 3
  local f="$WORKDIR/${name}.json"
  printf '%s' "$content" > "$f"
  local actual
  REPO_ROOT="$FIXTURE_REPO" bash "$VALIDATOR" "$f" "$@" >"$WORKDIR/${name}.out" 2>&1
  actual=$?
  if [[ "$actual" -eq "$expected" ]]; then
    common_test_pass "$name: validator exits $expected as expected"
  else
    common_test_fail "$name: validator exited $actual (expected $expected) -- see $WORKDIR/${name}.out"
  fi
}

# ─── assert_output_contains <name> <substring> ─────────────────────────────────────────────────
# Reads the "$WORKDIR/${name}.out" file assert_exit already wrote for a prior case named <name>,
# asserting <substring> appears somewhere in the captured combined stdout+stderr. Must be called
# after the assert_exit case of the same <name> so the .out file already exists.
assert_output_contains() {
  local name="$1" substring="$2"
  local out_file="$WORKDIR/${name}.out"
  if grep -qF "$substring" "$out_file" 2>/dev/null; then
    common_test_pass "$name: output contains '$substring'"
  else
    common_test_fail "$name: output does NOT contain '$substring' -- see $out_file"
  fi
}

# =====================================================================
# Case 1: well-formed file -> exit 0
# =====================================================================
assert_exit "well-formed" 0 "{
  \"status\": \"implemented\",
  \"artifacts\": [
    {\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"A plan artifact.\"}
  ],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"

# =====================================================================
# Case 2: bare-string array -> exit 1
# =====================================================================
assert_exit "bare-string" 1 "{
  \"status\": \"implemented\",
  \"artifacts\": [\"${EXISTING_PATH}\"],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"

# =====================================================================
# Case 3: missing file -> exit 3
# =====================================================================
MISSING_FILE="$WORKDIR/does-not-exist.json"
REPO_ROOT="$FIXTURE_REPO" bash "$VALIDATOR" "$MISSING_FILE" >"$WORKDIR/missing-file.out" 2>&1
missing_exit=$?
if [[ "$missing_exit" -eq 3 ]]; then
  common_test_pass "missing-file: validator exits 3 as expected"
else
  common_test_fail "missing-file: validator exited $missing_exit (expected 3) -- see $WORKDIR/missing-file.out"
fi

# =====================================================================
# Case 4: object missing summary -> exit 1
# =====================================================================
assert_exit "missing-summary" 1 "{
  \"status\": \"implemented\",
  \"artifacts\": [
    {\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\"}
  ],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"

# =====================================================================
# Case 5: non-resolving path -> exit 1
# =====================================================================
assert_exit "non-resolving-path" 1 '{
  "status": "implemented",
  "artifacts": [
    {"type": "plan", "path": "specs/does_not_exist_9999/nope.md", "summary": "Bad path."}
  ],
  "metadata": {"session_id": "sess_1", "agent_type": "test-agent", "delegation_depth": 1, "delegation_path": ["a", "b"]}
}'

# =====================================================================
# Case 6: completed status rejected explicitly -> exit 1
# =====================================================================
assert_exit "completed-status-rejected" 1 "{
  \"status\": \"completed\",
  \"artifacts\": [
    {\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"A plan artifact.\"}
  ],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"

# =====================================================================
# Case 7: empty artifacts legal for in_progress -> exit 0
# =====================================================================
assert_exit "empty-artifacts-in-progress" 0 '{
  "status": "in_progress",
  "artifacts": [],
  "metadata": {"session_id": "sess_1", "agent_type": "test-agent", "delegation_depth": 1, "delegation_path": ["a", "b"]}
}'

# =====================================================================
# Case 8: empty artifacts illegal for implemented -> exit 1
# =====================================================================
assert_exit "empty-artifacts-implemented" 1 '{
  "status": "implemented",
  "artifacts": [],
  "metadata": {"session_id": "sess_1", "agent_type": "test-agent", "delegation_depth": 1, "delegation_path": ["a", "b"]}
}'

# =====================================================================
# Case 9: missing metadata sub-field -> exit 1
# =====================================================================
assert_exit "missing-metadata-field" 1 "{
  \"status\": \"implemented\",
  \"artifacts\": [
    {\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"A plan artifact.\"}
  ],
  \"metadata\": {\"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"

# =====================================================================
# Case 10: --fix round-trip -- a failing bare-string file becomes passing after --fix
# =====================================================================
FIX_FILE="$WORKDIR/fix-roundtrip.json"
printf '%s' "{
  \"status\": \"implemented\",
  \"artifacts\": [\"${EXISTING_PATH}\"],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}" > "$FIX_FILE"

REPO_ROOT="$FIXTURE_REPO" bash "$VALIDATOR" "$FIX_FILE" >"$WORKDIR/fix-before.out" 2>&1
before_exit=$?
if [[ "$before_exit" -eq 1 ]]; then
  common_test_pass "fix-roundtrip: pre-fix file correctly FAILS (exit 1)"
else
  common_test_fail "fix-roundtrip: pre-fix file exited $before_exit (expected 1) -- see $WORKDIR/fix-before.out"
fi

REPO_ROOT="$FIXTURE_REPO" bash "$VALIDATOR" "$FIX_FILE" --fix >"$WORKDIR/fix-apply.out" 2>&1
fix_apply_exit=$?
if [[ "$fix_apply_exit" -eq 0 ]]; then
  common_test_pass "fix-roundtrip: --fix run itself exits 0 (post-repair re-validation passes)"
else
  common_test_fail "fix-roundtrip: --fix run exited $fix_apply_exit (expected 0) -- see $WORKDIR/fix-apply.out"
fi

# Independently re-validate the now-repaired file without --fix, to confirm the repair persisted
# to disk (not just an in-memory re-check during the --fix invocation itself).
REPO_ROOT="$FIXTURE_REPO" bash "$VALIDATOR" "$FIX_FILE" >"$WORKDIR/fix-after.out" 2>&1
after_exit=$?
if [[ "$after_exit" -eq 0 ]]; then
  common_test_pass "fix-roundtrip: repaired file independently re-validates as PASS (exit 0)"
else
  common_test_fail "fix-roundtrip: repaired file exited $after_exit on independent re-validation (expected 0) -- see $WORKDIR/fix-after.out"
fi

if ! grep -q '"type"' "$FIX_FILE" || grep -q '\["'"$EXISTING_PATH"'"\]' "$FIX_FILE"; then
  common_test_fail "fix-roundtrip: on-disk file does not show the promoted object shape"
else
  common_test_pass "fix-roundtrip: on-disk file shows the promoted object shape"
fi

# =====================================================================
# Case 11: --fix never runs implicitly (a bare-string file without --fix stays a bare string)
# =====================================================================
NOFIX_FILE="$WORKDIR/no-implicit-fix.json"
printf '%s' "{
  \"status\": \"implemented\",
  \"artifacts\": [\"${EXISTING_PATH}\"],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}" > "$NOFIX_FILE"
before_content="$(cat "$NOFIX_FILE")"
REPO_ROOT="$FIXTURE_REPO" bash "$VALIDATOR" "$NOFIX_FILE" >/dev/null 2>&1
after_content="$(cat "$NOFIX_FILE")"
if [[ "$before_content" == "$after_content" ]]; then
  common_test_pass "no-implicit-fix: file is byte-identical after a non---fix validation run"
else
  common_test_fail "no-implicit-fix: file was modified by a validation run that did not pass --fix"
fi

# =====================================================================
# Case 12: the motivating regression -- a bare-string partial_progress alongside status
# "researched" FAILS, with BOTH violation messages firing (type violation + conditional-presence
# violation), since the dispatch calls this out as "two violations in one field".
# =====================================================================
assert_exit "partial-progress-bare-string-regression" 1 "{
  \"status\": \"researched\",
  \"partial_progress\": \"Research complete; report written; metadata finalized\",
  \"artifacts\": [
    {\"type\": \"report\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"A report artifact.\"}
  ],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"
assert_output_contains "partial-progress-bare-string-regression" "partial_progress is a string, not an object"
assert_output_contains "partial-progress-bare-string-regression" "partial_progress is present but status='researched'"

# =====================================================================
# Case 13: a well-formed object under a permitted status ("partial") PASSES
# =====================================================================
assert_exit "partial-progress-well-formed" 0 '{
  "status": "partial",
  "partial_progress": {"stage": "implementing phase 2", "details": "blocked on missing dependency"},
  "artifacts": [],
  "metadata": {"session_id": "sess_1", "agent_type": "test-agent", "delegation_depth": 1, "delegation_path": ["a", "b"]}
}'

# =====================================================================
# Case 14: an object missing "details" under a permitted status ("in_progress") FAILS, naming
# the missing sub-field.
# =====================================================================
assert_exit "partial-progress-missing-details" 1 '{
  "status": "in_progress",
  "partial_progress": {"stage": "researching"},
  "artifacts": [],
  "metadata": {"session_id": "sess_1", "agent_type": "test-agent", "delegation_depth": 1, "delegation_path": ["a", "b"]}
}'
assert_output_contains "partial-progress-missing-details" "partial_progress.details is missing or empty"

# =====================================================================
# Case 15: partial_progress entirely absent stays green for an ordinary success status
# =====================================================================
assert_exit "partial-progress-absent" 0 "{
  \"status\": \"implemented\",
  \"artifacts\": [
    {\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"A plan artifact.\"}
  ],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"

# =====================================================================
# Cases 16-19: each of the four registered extension-local values is accepted (acceptance
# criterion 1), via the real deploy-tree-shaped fixture manifests build_fixture_repo() wrote
# above -- no RETURN_META_EXTENSION_MANIFEST_ROOTS override, exercising the default resolution
# path end to end.
# =====================================================================
assert_exit "registered-description_updated" 0 "{
  \"status\": \"description_updated\",
  \"artifacts\": [],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"reviser-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"

assert_exit "registered-converted" 0 "{
  \"status\": \"converted\",
  \"artifacts\": [
    {\"type\": \"implementation\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"Converted file.\"}
  ],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"document-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"

assert_exit "registered-consulted" 0 "{
  \"status\": \"consulted\",
  \"artifacts\": [
    {\"type\": \"implementation\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"Consultation notes.\"}
  ],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"legal-analysis-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"

assert_exit "registered-assembled" 0 "{
  \"status\": \"assembled\",
  \"artifacts\": [
    {\"type\": \"implementation\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"Assembled deck.\"}
  ],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"pptx-assembly-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"

# =====================================================================
# Case 20: empty artifacts stays legal under a registered value (falls into Check 3's `*)` arm,
# never the researched/planned/implemented non-empty-required arm) -- the exact shape
# description_updated's own emitting surface uses (no plan exists to point at on this path).
# =====================================================================
assert_exit "registered-empty-artifacts-legal" 0 '{
  "status": "description_updated",
  "artifacts": [],
  "metadata": {"session_id": "sess_1", "agent_type": "reviser-agent", "delegation_depth": 1, "delegation_path": ["a", "b"]}
}'

# =====================================================================
# Case 21: an unknown garbage value is still rejected, naming the two-tier repair in its message
# =====================================================================
assert_exit "unknown-garbage-value-rejected" 1 '{
  "status": "frobnicated",
  "artifacts": [],
  "metadata": {"session_id": "sess_1", "agent_type": "test-agent", "delegation_depth": 1, "delegation_path": ["a", "b"]}
}'
assert_output_contains "unknown-garbage-value-rejected" "return_meta_terminal_statuses"

# =====================================================================
# Case 22: "completed" is still rejected even though a different value is registered in this
# fixture repo -- the registry never legalizes "completed" (D5, validator-side barrier).
# =====================================================================
assert_exit "completed-still-rejected-with-registry-present" 1 '{
  "status": "completed",
  "artifacts": [
    {"type": "plan", "path": "specs/999_fixture_task/plans/01_fixture-plan.md", "summary": "x"}
  ],
  "metadata": {"session_id": "sess_1", "agent_type": "test-agent", "delegation_depth": 1, "delegation_path": ["a", "b"]}
}'
assert_output_contains "completed-still-rejected-with-registry-present" "explicitly forbidden"

# =====================================================================
# Cases 23-32: `next` (route verdict) -- every research-set value accepted under phase
# "research", every plan-set value accepted under phase "plan". Non-empty artifacts throughout
# (Check 3 requires non-empty artifacts for status researched/planned/implemented -- unrelated
# to Check 7, but these fixtures must satisfy it to isolate what Check 7 itself is testing).
# =====================================================================
for v in needs_more_research implement_direct light_plan phased_plan divide; do
  assert_exit "next-research-accept-$v" 0 "{
    \"status\": \"researched\",
    \"artifacts\": [{\"type\": \"report\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
    \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"research\"]},
    \"next\": {\"verdict\": \"$v\", \"rationale\": \"fixture rationale\", \"evidence\": []}
  }"
done

for v in research probe revise divide implement; do
  assert_exit "next-plan-accept-$v" 0 "{
    \"status\": \"planned\",
    \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
    \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
    \"next\": {\"verdict\": \"$v\", \"rationale\": \"fixture rationale\", \"evidence\": []}
  }"
done

# =====================================================================
# Cases 33-41: wrong-set rejection -- every value except the shared `divide` member is rejected
# under the OTHER round's phase.
# =====================================================================
for v in needs_more_research implement_direct light_plan phased_plan; do
  assert_exit "next-wrongset-research-under-plan-$v" 1 "{
    \"status\": \"planned\",
    \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
    \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
    \"next\": {\"verdict\": \"$v\", \"rationale\": \"fixture rationale\", \"evidence\": []}
  }"
done

for v in research probe revise implement; do
  assert_exit "next-wrongset-plan-under-research-$v" 1 "{
    \"status\": \"researched\",
    \"artifacts\": [{\"type\": \"report\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
    \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"research\"]},
    \"next\": {\"verdict\": \"$v\", \"rationale\": \"fixture rationale\", \"evidence\": []}
  }"
done

# divide is the one shared member: accepted under BOTH phases, never a wrong-set rejection case.
assert_exit "next-divide-accepted-under-research" 0 "{
  \"status\": \"researched\",
  \"artifacts\": [{\"type\": \"report\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"research\"]},
  \"next\": {\"verdict\": \"divide\", \"rationale\": \"fixture rationale\", \"evidence\": []}
}"
assert_exit "next-divide-accepted-under-plan" 0 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"divide\", \"rationale\": \"fixture rationale\", \"evidence\": []}
}"

# =====================================================================
# Cases 41a-41f: revise-phase acceptance -- delegation_path[1] == "revise" (reviser-agent's
# documented value) is normalized to the plan-round phase, so all six plan-set values are
# accepted here exactly as they are under delegation_path[1] == "plan" above. hold_until is
# listed separately (cases 41a-41e cover the five non-conditional values; 41f covers
# hold_until with a well-formed condition, following the existing separate-case convention
# cases 44-48 above already use for the plan-phase path).
# =====================================================================
for v in research probe revise divide implement; do
  assert_exit "next-revise-accept-$v" 0 "{
    \"status\": \"planned\",
    \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
    \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"reviser-agent\", \"delegation_depth\": 2, \"delegation_path\": [\"orchestrator\", \"revise\", \"reviser-agent\"]},
    \"next\": {\"verdict\": \"$v\", \"rationale\": \"fixture rationale\", \"evidence\": []}
  }"
done

assert_exit "next-revise-accept-hold_until" 0 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"reviser-agent\", \"delegation_depth\": 2, \"delegation_path\": [\"orchestrator\", \"revise\", \"reviser-agent\"]},
  \"next\": {\"verdict\": \"hold_until\", \"rationale\": \"fixture rationale\", \"evidence\": [], \"condition\": {\"kind\": \"path_exists\", \"path\": \"specs/state.json\"}}
}"

# Case 41g: a research-set value (light_plan) is still REJECTED under the revise path, proving
# the phase normalization did not disable the wrong-set rule.
assert_exit "next-revise-wrongset-light_plan" 1 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"reviser-agent\", \"delegation_depth\": 2, \"delegation_path\": [\"orchestrator\", \"revise\", \"reviser-agent\"]},
  \"next\": {\"verdict\": \"light_plan\", \"rationale\": \"fixture rationale\", \"evidence\": []}
}"
assert_output_contains "next-revise-wrongset-light_plan" "is not a member of the plan-round verdict set"

# =====================================================================
# Case 42: an unknown verdict value is rejected
# =====================================================================
assert_exit "next-unknown-value-rejected" 1 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"frobnicated\", \"rationale\": \"x\", \"evidence\": []}
}"
assert_output_contains "next-unknown-value-rejected" "is not a member of the plan-round verdict set"

# =====================================================================
# Case 43: hold_until with no condition is rejected
# =====================================================================
assert_exit "next-hold-until-no-condition" 1 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"hold_until\", \"rationale\": \"x\", \"evidence\": []}
}"
assert_output_contains "next-hold-until-no-condition" "hold_until requires a condition"

# =====================================================================
# Cases 44-48: hold_until with each of the five well-formed condition kinds is accepted.
# =====================================================================
assert_exit "next-hold-until-task-status-is" 0 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"hold_until\", \"rationale\": \"x\", \"evidence\": [], \"condition\": {\"kind\": \"task_status_is\", \"task\": 598, \"status\": \"not_started\"}}
}"
assert_exit "next-hold-until-path-exists" 0 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"hold_until\", \"rationale\": \"x\", \"evidence\": [], \"condition\": {\"kind\": \"path_exists\", \"path\": \"specs/state.json\"}}
}"
assert_exit "next-hold-until-command-exits-zero" 0 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"hold_until\", \"rationale\": \"x\", \"evidence\": [], \"condition\": {\"kind\": \"command_exits_zero\", \"command\": \"true\"}}
}"
assert_exit "next-hold-until-date-after" 0 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"hold_until\", \"rationale\": \"x\", \"evidence\": [], \"condition\": {\"kind\": \"date_after\", \"date\": \"2026-12-31\"}}
}"
assert_exit "next-hold-until-human-only" 0 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"hold_until\", \"rationale\": \"x\", \"evidence\": [], \"condition\": {\"kind\": \"human_only\", \"note\": \"needs a human call\"}}
}"

# =====================================================================
# Case 49: a malformed condition is rejected
# =====================================================================
assert_exit "next-hold-until-malformed-condition" 1 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"hold_until\", \"rationale\": \"x\", \"evidence\": [], \"condition\": {\"kind\": \"path_exists\"}}
}"
assert_output_contains "next-hold-until-malformed-condition" "next.condition is malformed"

# =====================================================================
# Case 49-regression: condition present on a non-hold_until verdict is rejected. Regression
# fixture for a dormant bug in the permitted-only-on jq filter (fixed alongside the
# question/children checks below, which were copied from the same pattern): the filter piped an
# already-.next-scoped JSON value back through a `.next.` prefix, so it always evaluated false
# and this rejection path was never actually reachable until the fix.
# =====================================================================
assert_exit "next-condition-on-non-hold_until-rejected" 1 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"implement\", \"rationale\": \"x\", \"evidence\": [], \"condition\": {\"kind\": \"path_exists\", \"path\": \"specs/state.json\"}}
}"
assert_output_contains "next-condition-on-non-hold_until-rejected" "condition is only permitted on a hold_until verdict"

# =====================================================================
# Cases 49a-49f: question (permitted only on probe) and children (permitted only on divide).
# =====================================================================

# 49a: question on a probe verdict -- accepted.
assert_exit "next-probe-with-question" 0 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"probe\", \"rationale\": \"x\", \"evidence\": [], \"question\": \"Does the vendor API support streaming?\"}
}"

# 49b: question on a non-probe verdict -- rejected by name.
assert_exit "next-question-on-non-probe-rejected" 1 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"implement\", \"rationale\": \"x\", \"evidence\": [], \"question\": \"Does the vendor API support streaming?\"}
}"
assert_output_contains "next-question-on-non-probe-rejected" "question is only permitted on a probe verdict"

# 49c: children on a divide verdict -- accepted.
assert_exit "next-divide-with-children" 0 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"divide\", \"rationale\": \"x\", \"evidence\": [], \"children\": [{\"title\": \"Split off the parser\", \"description\": \"Extract the parser into its own module\"}]}
}"

# 49d: children on a non-divide verdict -- rejected by name.
assert_exit "next-children-on-non-divide-rejected" 1 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"implement\", \"rationale\": \"x\", \"evidence\": [], \"children\": [{\"title\": \"A\", \"description\": \"B\"}]}
}"
assert_output_contains "next-children-on-non-divide-rejected" "children is only permitted on a divide verdict"

# 49e: divide verdict with an empty children array -- rejected as malformed (shape check, not
# the orchestrator-side divide_without_children policy refusal, which is a separate layer).
assert_exit "next-divide-empty-children-rejected" 1 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"divide\", \"rationale\": \"x\", \"evidence\": [], \"children\": []}
}"
assert_output_contains "next-divide-empty-children-rejected" "next.children is malformed"

# 49f: divide verdict with a children entry missing description -- rejected as malformed.
assert_exit "next-divide-malformed-children-entry-rejected" 1 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]},
  \"next\": {\"verdict\": \"divide\", \"rationale\": \"x\", \"evidence\": [], \"children\": [{\"title\": \"A\"}]}
}"
assert_output_contains "next-divide-malformed-children-entry-rejected" "next.children is malformed"

# =====================================================================
# Case 50: an absent `next` key leaves the existing exit code unchanged (still exit 0 for an
# otherwise well-formed implemented return).
# =====================================================================
assert_exit "next-absent-exit-code-unchanged" 0 "{
  \"status\": \"implemented\",
  \"artifacts\": [
    {\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"A plan artifact.\"}
  ],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"a\", \"b\"]}
}"
assert_output_contains "next-absent-exit-code-unchanged" "next is absent"

# =====================================================================
# Cases 51-55: Check 8 -- next PRESENCE REQUIRED on a completed research round.
# =====================================================================

# Case 51(a): research phase + status "researched" + next absent -> exit 1, naming the repair.
assert_exit "check8-research-researched-next-absent-fails" 1 "{
  \"status\": \"researched\",
  \"artifacts\": [{\"type\": \"report\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"research\"]}
}"
assert_output_contains "check8-research-researched-next-absent-fails" "next is required on a completed research round"

# Case 51(b): research phase + status "partial" + next absent -> exit 0 (no completed round yet).
assert_exit "check8-research-partial-next-absent-passes" 0 "{
  \"status\": \"partial\",
  \"artifacts\": [],
  \"partial_progress\": {\"stage\": \"context_exhaustion_handoff\", \"details\": \"handoff written\"},
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"research\"]}
}"

# Case 51(c): research phase + status "failed" + next absent -> exit 0 (no completed round).
assert_exit "check8-research-failed-next-absent-passes" 0 "{
  \"status\": \"failed\",
  \"artifacts\": [],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"research\"]}
}"

# Case 51(d): plan phase + status "planned" + next absent -> exit 0 (the plan round's own
# presence requirement is a separate task's scope, not gated by this check).
assert_exit "check8-plan-planned-next-absent-passes" 0 "{
  \"status\": \"planned\",
  \"artifacts\": [{\"type\": \"plan\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"test-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"plan\"]}
}"

# Case 51(e): a deck-shaped return (delegation_path[1]="deck", status "researched", next absent)
# -> exit 0, pinning the documented structural exclusion for the two deck/slides research
# agents -- Check 8's gate never fires because delegation_path[1] is not "research".
assert_exit "check8-deck-shaped-researched-next-absent-passes" 0 "{
  \"status\": \"researched\",
  \"artifacts\": [{\"type\": \"report\", \"path\": \"${EXISTING_PATH}\", \"summary\": \"x\"}],
  \"metadata\": {\"session_id\": \"sess_1\", \"agent_type\": \"deck-research-agent\", \"delegation_depth\": 1, \"delegation_path\": [\"orchestrator\", \"deck\"]}
}"

# =====================================================================
# Summary
# =====================================================================
common_test_info "Validator resolved to: $VALIDATOR"
echo ""
echo "========================================"
echo "test-validate-return-meta.sh Summary"
echo "========================================"
echo "Passed: $PASSED"
echo "Failed: $FAILED"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0

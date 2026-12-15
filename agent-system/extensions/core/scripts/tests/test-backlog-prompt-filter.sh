#!/usr/bin/env bash
# test-backlog-prompt-filter.sh - Hermetic fixture suite for scripts/backlog-prompt-filter.sh,
# the single shared implementation of context/patterns/backlog-reconciliation.md's "## The
# Corroboration Bar" section.
#
# Every fixture state/archive file here is synthetic and written to a `mktemp -d` workdir --
# this suite never reads or writes the live specs/state.json or specs/archive/state.json.
#
# Structural model: test-audit-task-proposals.sh (common_test_repo_root,
# common_test_resolve_subject, common_test_declare_subject, common_test_workdir_init,
# common_test_pass/fail/info, PASSED/FAILED counters).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"

REPO_ROOT_RESOLVED="$(common_test_repo_root "$SCRIPT_DIR")"
SCRIPT_UNDER_TEST="$(common_test_resolve_subject "backlog-prompt-filter.sh" "deploy-tree-first" \
  "$REPO_ROOT_RESOLVED/.claude/scripts/backlog-prompt-filter.sh" \
  "$SCRIPT_DIR/../backlog-prompt-filter.sh")" || exit 2
common_test_declare_subject "$SCRIPT_UNDER_TEST"

# backlog-prompt-filter.sh sources lib/file-scope-overlap.sh via deploy-root-guard.sh unless
# REPO_ROOT is already set -- export it unconditionally so this suite runs from either tree.
export REPO_ROOT="$REPO_ROOT_RESOLVED"

PASSED=0
FAILED=0
common_test_workdir_init

SPECS_STATUS_BEFORE="$(cd "$REPO_ROOT_RESOLVED" 2>/dev/null && git status --porcelain specs/ 2>/dev/null || true)"

run_filter() {
  # run_filter <ndjson-file> <state-file> <archive-file>
  jq -c '.' "$1" | bash "$SCRIPT_UNDER_TEST" --state-file "$2" --archive-file "$3"
}

# =====================================================================
# Shared fixture corpus: constructed once, reused by every verdict-classification fixture below.
#
#   1  narrow_match        file_scope=[src/foo.sh, src/bar.sh]            (2 files -- a NARROW,
#                                                                           task-specific scope)
#   2  diluted_match        file_scope=[src/foo.sh, <31 unrelated files>]  (32 files -- a large,
#                                                                           diffuse scope)
#   3  directory_prefix     file_scope=[src/]                              (directory-level only)
#   4  catchall_user_a      file_scope=[manifest.json]
#   5  catchall_user_b      file_scope=[manifest.json]
#   6..11  padding_1..6     file_scope=[pad/N.md]  (six narrow, unrelated, single-file records
#                             -- pads the "scoped record" denominator so manifest.json's
#                             corpus-wide frequency crosses CATCHALL_PATH_FREQ_THRESHOLD (0.10):
#                             2 of 8 scoped records declaring manifest.json = 25% >= 10%)
# =====================================================================
common_test_info "=== Building shared fixture corpus ==="

CORPUS_DIR="$WORKDIR/corpus"
mkdir -p "$CORPUS_DIR/archive"
cat > "$CORPUS_DIR/state.json" << 'EOF'
{
  "active_projects": [
    {"project_number": 1, "project_name": "narrow_match", "status": "completed",
     "file_scope": ["src/foo.sh", "src/bar.sh"],
     "artifacts": [{"type": "summary", "path": "specs/1_narrow_match/summaries/01_narrow-match-summary.md"}]},
    {"project_number": 2, "project_name": "diluted_match", "status": "completed",
     "file_scope": ["src/foo.sh", "a.md", "b.md", "c.md", "d.md", "e.md", "f.md", "g.md", "h.md", "i.md", "j.md", "k.md", "l.md", "m.md", "n.md", "o.md", "p.md", "q.md", "r.md", "s.md", "t.md", "u.md", "v.md", "w.md", "x.md", "y.md", "z.md", "aa.md", "bb.md", "cc.md", "dd.md", "ee.md"],
     "artifacts": [{"type": "summary", "path": "specs/2_diluted_match/summaries/01_diluted-match-summary.md"}]},
    {"project_number": 3, "project_name": "directory_prefix", "status": "completed",
     "file_scope": ["src/"],
     "artifacts": [{"type": "summary", "path": "specs/3_directory_prefix/summaries/01_directory-prefix-summary.md"}]},
    {"project_number": 4, "project_name": "catchall_user_a", "status": "completed",
     "file_scope": ["manifest.json"],
     "artifacts": [{"type": "summary", "path": "specs/4_catchall_user_a/summaries/01_catchall-a-summary.md"}]},
    {"project_number": 5, "project_name": "catchall_user_b", "status": "completed",
     "file_scope": ["manifest.json"],
     "artifacts": [{"type": "summary", "path": "specs/5_catchall_user_b/summaries/01_catchall-b-summary.md"}]},
    {"project_number": 6, "project_name": "padding_1", "status": "completed", "file_scope": ["pad/1.md"], "artifacts": []},
    {"project_number": 7, "project_name": "padding_2", "status": "completed", "file_scope": ["pad/2.md"], "artifacts": []},
    {"project_number": 8, "project_name": "padding_3", "status": "completed", "file_scope": ["pad/3.md"], "artifacts": []},
    {"project_number": 9, "project_name": "padding_4", "status": "completed", "file_scope": ["pad/4.md"], "artifacts": []},
    {"project_number": 10, "project_name": "padding_5", "status": "completed", "file_scope": ["pad/5.md"], "artifacts": []},
    {"project_number": 11, "project_name": "padding_6", "status": "completed", "file_scope": ["pad/6.md"], "artifacts": []},
    {"project_number": 20, "project_name": "no_scope_declared", "status": "not_started",
     "title": "An open record declaring no file_scope at all", "description": "placeholder"}
  ]
}
EOF
echo '{}' > "$CORPUS_DIR/archive/state.json"

# =====================================================================
# Fixture 1: Corroborated -- a narrow exact match (both proposal files inside a 2-file record
# scope: ratio 1.0, both shared paths specific). Prompts.
# =====================================================================
common_test_info "=== Fixture 1: Corroborated (narrow exact match) ==="
cat > "$WORKDIR/fx1.json" << 'EOF'
{"proposal": {"id": "fx1", "project_number": null, "title": "narrow proposal", "file_scope": ["src/foo.sh", "src/bar.sh"]},
 "verdicts": [{"verdict": "covered-by-closed", "project_number": 1, "project_name": "narrow_match",
   "discharging_artifact": {"path": "specs/1_narrow_match/summaries/01_narrow-match-summary.md", "type": "summary"},
   "mechanical_class": "exact", "semantic_score": 0.01}]}
EOF
FX1_OUT="$(run_filter "$WORKDIR/fx1.json" "$CORPUS_DIR/state.json" "$CORPUS_DIR/archive/state.json")"
if [[ "$(printf '%s' "$FX1_OUT" | jq '.counts.corroborated')" == "1" ]] && \
   [[ "$(printf '%s' "$FX1_OUT" | jq '.prompt')" == "true" ]]; then
  common_test_pass "Fixture 1: narrow exact match classified Corroborated and prompts"
else
  common_test_fail "Fixture 1: expected corroborated=1, prompt=true" "$FX1_OUT"
fi

# Outcome 4 preservation: the discharging_artifact path survives the filter unchanged.
if [[ "$(printf '%s' "$FX1_OUT" | jq -r '.prompt_worthy_verdicts[0].discharging_artifact.path')" == "specs/1_narrow_match/summaries/01_narrow-match-summary.md" ]]; then
  common_test_pass "Fixture 1 (Outcome 4): discharging_artifact.path survives the filter unchanged"
else
  common_test_fail "Fixture 1 (Outcome 4): discharging_artifact.path did not survive" "$FX1_OUT"
fi

# =====================================================================
# Fixture 2: Weakly corroborated -- a diluted 1-of-many overlap (one shared, specific path, but
# the matched record's own scope is 32 files -- ratio 1/32 = 0.031, below DILUTION_MIN_RATIO).
# Counted, never prompts.
# =====================================================================
common_test_info "=== Fixture 2: Weakly corroborated (diluted 1-of-many overlap) ==="
cat > "$WORKDIR/fx2.json" << 'EOF'
{"proposal": {"id": "fx2", "project_number": null, "title": "diluted proposal", "file_scope": ["src/foo.sh"]},
 "verdicts": [{"verdict": "covered-by-closed", "project_number": 2, "project_name": "diluted_match",
   "discharging_artifact": {"path": "specs/2_diluted_match/summaries/01_diluted-match-summary.md", "type": "summary"},
   "mechanical_class": "subset", "semantic_score": 0.01}]}
EOF
FX2_OUT="$(run_filter "$WORKDIR/fx2.json" "$CORPUS_DIR/state.json" "$CORPUS_DIR/archive/state.json")"
if [[ "$(printf '%s' "$FX2_OUT" | jq '.counts.weakly_corroborated')" == "1" ]] && \
   [[ "$(printf '%s' "$FX2_OUT" | jq '.prompt')" == "false" ]]; then
  common_test_pass "Fixture 2: diluted 1-of-32 overlap classified Weakly corroborated, no prompt"
else
  common_test_fail "Fixture 2: expected weakly_corroborated=1, prompt=false" "$FX2_OUT"
fi

# =====================================================================
# Fixture 3: Weakly corroborated -- a directory-level shared path (record scope is just "src/",
# a directory-prefix entry; the proposal's own file is specific, but the MATCH itself is an
# ancestor/prefix relation, never an exact pair). Counted, never prompts.
# =====================================================================
common_test_info "=== Fixture 3: Weakly corroborated (directory-level shared path) ==="
cat > "$WORKDIR/fx3.json" << 'EOF'
{"proposal": {"id": "fx3", "project_number": null, "title": "directory proposal", "file_scope": ["src/anything.sh"]},
 "verdicts": [{"verdict": "covered-by-closed", "project_number": 3, "project_name": "directory_prefix",
   "discharging_artifact": {"path": "specs/3_directory_prefix/summaries/01_directory-prefix-summary.md", "type": "summary"},
   "mechanical_class": "subset", "semantic_score": 0.01}]}
EOF
FX3_OUT="$(run_filter "$WORKDIR/fx3.json" "$CORPUS_DIR/state.json" "$CORPUS_DIR/archive/state.json")"
if [[ "$(printf '%s' "$FX3_OUT" | jq '.counts.weakly_corroborated')" == "1" ]] && \
   [[ "$(printf '%s' "$FX3_OUT" | jq '.prompt')" == "false" ]]; then
  common_test_pass "Fixture 3: directory-level-only match classified Weakly corroborated, no prompt"
else
  common_test_fail "Fixture 3: expected weakly_corroborated=1, prompt=false" "$FX3_OUT"
fi

# =====================================================================
# Fixture 4: Weakly corroborated -- a measured catch-all path. "manifest.json" is declared by 2
# of 8 scoped records in this fixture corpus (25% >= CATCHALL_PATH_FREQ_THRESHOLD's default
# 10%), so an exact match on it alone is weak regardless of ratio (here ratio would be 1.0).
# Counted, never prompts.
# =====================================================================
common_test_info "=== Fixture 4: Weakly corroborated (measured catch-all path) ==="
cat > "$WORKDIR/fx4.json" << 'EOF'
{"proposal": {"id": "fx4", "project_number": null, "title": "catchall proposal", "file_scope": ["manifest.json"]},
 "verdicts": [{"verdict": "covered-by-closed", "project_number": 4, "project_name": "catchall_user_a",
   "discharging_artifact": {"path": "specs/4_catchall_user_a/summaries/01_catchall-a-summary.md", "type": "summary"},
   "mechanical_class": "exact", "semantic_score": 0.01}]}
EOF
FX4_OUT="$(run_filter "$WORKDIR/fx4.json" "$CORPUS_DIR/state.json" "$CORPUS_DIR/archive/state.json")"
if [[ "$(printf '%s' "$FX4_OUT" | jq '.counts.weakly_corroborated')" == "1" ]] && \
   [[ "$(printf '%s' "$FX4_OUT" | jq '.prompt')" == "false" ]]; then
  common_test_pass "Fixture 4: measured catch-all path (manifest.json, 25% corpus frequency) classified Weakly corroborated"
else
  common_test_fail "Fixture 4: expected weakly_corroborated=1, prompt=false" "$FX4_OUT"
fi

# =====================================================================
# Fixture 5: Uncorroborated, below PROMPT_SEMANTIC_THRESHOLD -- mechanical_class scope-blind
# (the matched record declares no file_scope at all), semantic_score well below 0.6. Counted,
# never prompts.
# =====================================================================
common_test_info "=== Fixture 5: Uncorroborated below PROMPT_SEMANTIC_THRESHOLD ==="
cat > "$WORKDIR/fx5.json" << 'EOF'
{"proposal": {"id": "fx5", "project_number": null, "title": "scope-blind-low proposal", "file_scope": ["src/foo.sh"]},
 "verdicts": [{"verdict": "scope-blind", "project_number": 20, "project_name": "no_scope_declared",
   "mechanical_class": "scope-blind", "semantic_score": 0.05}]}
EOF
FX5_OUT="$(run_filter "$WORKDIR/fx5.json" "$CORPUS_DIR/state.json" "$CORPUS_DIR/archive/state.json")"
if [[ "$(printf '%s' "$FX5_OUT" | jq '.counts.uncorroborated')" == "1" ]] && \
   [[ "$(printf '%s' "$FX5_OUT" | jq '.prompt')" == "false" ]]; then
  common_test_pass "Fixture 5: low-scoring scope-blind verdict classified Uncorroborated, no prompt"
else
  common_test_fail "Fixture 5: expected uncorroborated=1, prompt=false" "$FX5_OUT"
fi

# =====================================================================
# Fixture 6: Uncorroborated, PROMOTED above PROMPT_SEMANTIC_THRESHOLD -- same mechanical shape
# as Fixture 5, but semantic_score above the 0.6 default. Prompts (Decision 3's "a pure count
# loses the genuine high-score semantic duplicate" case).
# =====================================================================
common_test_info "=== Fixture 6: Uncorroborated PROMOTED above PROMPT_SEMANTIC_THRESHOLD ==="
cat > "$WORKDIR/fx6.json" << 'EOF'
{"proposal": {"id": "fx6", "project_number": null, "title": "scope-blind-high proposal", "file_scope": ["src/foo.sh"]},
 "verdicts": [{"verdict": "scope-blind", "project_number": 20, "project_name": "no_scope_declared",
   "mechanical_class": "scope-blind", "semantic_score": 0.75}]}
EOF
FX6_OUT="$(run_filter "$WORKDIR/fx6.json" "$CORPUS_DIR/state.json" "$CORPUS_DIR/archive/state.json")"
if [[ "$(printf '%s' "$FX6_OUT" | jq '.counts.corroborated')" == "1" ]] && \
   [[ "$(printf '%s' "$FX6_OUT" | jq '.prompt')" == "true" ]]; then
  common_test_pass "Fixture 6: high-scoring (0.75) scope-blind verdict PROMOTED to Corroborated, prompts"
else
  common_test_fail "Fixture 6: expected corroborated=1, prompt=true" "$FX6_OUT"
fi

# =====================================================================
# Fixture 7: Fail-closed -- malformed input.
# =====================================================================
common_test_info "=== Fixture 7: Fail-closed on malformed input ==="
set +e
FX7_OUT="$(printf 'not json' | bash "$SCRIPT_UNDER_TEST" --state-file "$CORPUS_DIR/state.json" --archive-file "$CORPUS_DIR/archive/state.json" 2>/dev/null)"
FX7_RC=$?
set -e 2>/dev/null || true
if [[ "$FX7_RC" -eq 2 ]] && [[ -z "$FX7_OUT" ]]; then
  common_test_pass "Fixture 7: malformed input exits 2 with empty stdout (fail closed)"
else
  common_test_fail "Fixture 7: expected exit 2 and empty stdout, got rc=$FX7_RC stdout=$FX7_OUT"
fi

# =====================================================================
# Fixture 8: Fail-closed -- empty input.
# =====================================================================
common_test_info "=== Fixture 8: Fail-closed on empty input ==="
set +e
FX8_OUT="$(printf '' | bash "$SCRIPT_UNDER_TEST" --state-file "$CORPUS_DIR/state.json" --archive-file "$CORPUS_DIR/archive/state.json" 2>/dev/null)"
FX8_RC=$?
set -e 2>/dev/null || true
if [[ "$FX8_RC" -eq 2 ]] && [[ -z "$FX8_OUT" ]]; then
  common_test_pass "Fixture 8: empty input exits 2 with empty stdout (fail closed)"
else
  common_test_fail "Fixture 8: expected exit 2 and empty stdout, got rc=$FX8_RC stdout=$FX8_OUT"
fi

# =====================================================================
# Fixture 9: Fail-closed -- unreadable required state file.
# =====================================================================
common_test_info "=== Fixture 9: Fail-closed on unreadable state file ==="
set +e
FX9_OUT="$(printf '{}' | bash "$SCRIPT_UNDER_TEST" --state-file "$WORKDIR/does-not-exist.json" --archive-file "$CORPUS_DIR/archive/state.json" 2>/dev/null)"
FX9_RC=$?
set -e 2>/dev/null || true
if [[ "$FX9_RC" -eq 2 ]] && [[ -z "$FX9_OUT" ]]; then
  common_test_pass "Fixture 9: unreadable state file exits 2 with empty stdout (fail closed)"
else
  common_test_fail "Fixture 9: expected exit 2 and empty stdout, got rc=$FX9_RC stdout=$FX9_OUT"
fi

# =====================================================================
# Fixture 10: Fail-closed -- proposal carries NO file_scope at all. The dilution/specificity
# test cannot run; a real mechanical match must be treated as Corroborated unconditionally
# rather than risk silently losing a real duplicate.
# =====================================================================
common_test_info "=== Fixture 10: Fail-closed when proposal.file_scope is absent ==="
cat > "$WORKDIR/fx10.json" << 'EOF'
{"proposal": {"id": "fx10", "project_number": null, "title": "no-file-scope proposal"},
 "verdicts": [{"verdict": "covered-by-closed", "project_number": 2, "project_name": "diluted_match",
   "discharging_artifact": {"path": "specs/2_diluted_match/summaries/01_diluted-match-summary.md", "type": "summary"},
   "mechanical_class": "subset", "semantic_score": 0.01}]}
EOF
FX10_OUT="$(run_filter "$WORKDIR/fx10.json" "$CORPUS_DIR/state.json" "$CORPUS_DIR/archive/state.json")"
if [[ "$(printf '%s' "$FX10_OUT" | jq '.counts.corroborated')" == "1" ]] && \
   [[ "$(printf '%s' "$FX10_OUT" | jq '.prompt')" == "true" ]]; then
  common_test_pass "Fixture 10: absent proposal.file_scope fails CLOSED -- mechanical match treated as Corroborated"
else
  common_test_fail "Fixture 10: expected corroborated=1, prompt=true (fail-closed)" "$FX10_OUT"
fi

# =====================================================================
# Fixture 11: genuinely-new passthrough -- a proposal whose only verdict is genuinely-new must
# never appear in prompt_worthy_verdicts and must not be counted toward any strength.
# =====================================================================
common_test_info "=== Fixture 11: genuinely-new is never counted or prompted ==="
cat > "$WORKDIR/fx11.json" << 'EOF'
{"proposal": {"id": "fx11", "project_number": null, "title": "brand new proposal", "file_scope": ["totally/new/path.sh"]},
 "verdicts": [{"verdict": "genuinely-new"}]}
EOF
FX11_OUT="$(run_filter "$WORKDIR/fx11.json" "$CORPUS_DIR/state.json" "$CORPUS_DIR/archive/state.json")"
if [[ "$(printf '%s' "$FX11_OUT" | jq '.counts.corroborated + .counts.weakly_corroborated + .counts.uncorroborated')" == "0" ]] && \
   [[ "$(printf '%s' "$FX11_OUT" | jq '.prompt')" == "false" ]]; then
  common_test_pass "Fixture 11: genuinely-new verdict contributes to no strength and never prompts"
else
  common_test_fail "Fixture 11: expected all counts 0, prompt=false" "$FX11_OUT"
fi

# =====================================================================
# Fixture 12: end-to-end integration -- pipe a REAL scripts/audit-task-proposals.sh invocation
# through this filter (over the same synthetic corpus), confirming the matcher's own emitted
# shape is exactly what this filter expects, not only the hand-constructed fixtures above.
# =====================================================================
common_test_info "=== Fixture 12: end-to-end (real matcher output piped through the filter) ==="
MATCHER_UNDER_TEST="$(common_test_resolve_subject "audit-task-proposals.sh" "deploy-tree-first" \
  "$REPO_ROOT_RESOLVED/.claude/scripts/audit-task-proposals.sh" \
  "$SCRIPT_DIR/../audit-task-proposals.sh")"
if [[ -n "$MATCHER_UNDER_TEST" ]]; then
  common_test_declare_subject "$MATCHER_UNDER_TEST"
  FX12_RAW="$(bash "$MATCHER_UNDER_TEST" --title "narrow proposal" --description "exercises the narrow exact match fixture" \
    --file-scope '["src/foo.sh","src/bar.sh"]' --id fx12 \
    --state-file "$CORPUS_DIR/state.json" --archive-file "$CORPUS_DIR/archive/state.json")"
  FX12_AUGMENTED="$(printf '%s' "$FX12_RAW" | jq -c '.proposal.file_scope = ["src/foo.sh","src/bar.sh"]')"
  FX12_OUT="$(printf '%s' "$FX12_AUGMENTED" | bash "$SCRIPT_UNDER_TEST" --state-file "$CORPUS_DIR/state.json" --archive-file "$CORPUS_DIR/archive/state.json")"
  if [[ "$(printf '%s' "$FX12_OUT" | jq '.counts.corroborated')" == "1" ]] && \
     [[ "$(printf '%s' "$FX12_OUT" | jq -r '.prompt_worthy_verdicts[0].project_number')" == "1" ]]; then
    common_test_pass "Fixture 12: real matcher output, augmented with proposal.file_scope, classifies correctly end-to-end"
  else
    common_test_fail "Fixture 12: expected corroborated=1 against project_number 1" "$FX12_OUT"
  fi
else
  common_test_info "Fixture 12 SKIPPED: audit-task-proposals.sh not found in either tree"
fi

# =====================================================================
# Fixture 13: oversized-document regression (the defect this suite exists to catch going
# forward). The script's own stdin-slurp (`jq -cs '.'`, building PROPOSALS_DOC) is then handed
# to the `jq -c -n` invocation that classifies every verdict -- before the fix, via
# `--argjson proposals "$PROPOSALS_DOC"`, which places the WHOLE document on argv and is bound
# by MAX_ARG_STRLEN (131072 bytes on Linux, fixed, not configurable, and NOT the same ceiling as
# ARG_MAX); after the fix, via `--slurpfile proposals_arr <(printf '%s' "$PROPOSALS_DOC")`,
# matching its two --slurpfile siblings two lines below, which crosses a /dev/fd path instead
# and has no such ceiling. This fixture pads one proposal's own `verdicts` array with N
# near-identical oversized verdict objects until the slurped document is comfortably above
# 131072 bytes -- size is the only variable that matters, realism is not. Each padded verdict
# is an exact match against Fixture 1's own narrow_match record (project 1), so a correct run
# must classify every one of them Corroborated, exactly as Fixture 1 does for a single copy.
#
# Setup deliberately avoids `--argjson` itself (building the oversized document via
# `--slurpfile`/a temp file, never by value) so the SETUP does not independently trip the same
# argv ceiling this fixture exists to exercise only inside the script under test.
# =====================================================================
common_test_info "=== Fixture 13: oversized document (> MAX_ARG_STRLEN) regression ==="
FX13_PAD="$(printf 'x%.0s' $(seq 1 500))"
jq -nc --arg pad "$FX13_PAD" \
  '[range(400) | {"verdict":"covered-by-closed","project_number":1,"project_name":"narrow_match",
    "discharging_artifact":{"path":"specs/1_narrow_match/summaries/01_narrow-match-summary.md","type":"summary"},
    "mechanical_class":"exact","semantic_score":0.01,"padding":$pad}]' > "$WORKDIR/fx13-verdicts.json"
jq -n --slurpfile verdicts_arr "$WORKDIR/fx13-verdicts.json" \
  '{"proposal": {"id":"fx13","project_number":null,"title":"oversized proposal","file_scope":["src/foo.sh","src/bar.sh"]},
    "verdicts": $verdicts_arr[0]}' -c > "$WORKDIR/fx13.json"
FX13_BYTES="$(jq -c '.' "$WORKDIR/fx13.json" | jq -cs '.' | wc -c)"
if [[ "$FX13_BYTES" -le 131072 ]]; then
  common_test_fail "Fixture 13 SETUP: generated document is only $FX13_BYTES bytes, not > 131072 -- increase padding/count"
else
  common_test_info "Fixture 13: generated document is $FX13_BYTES bytes (> 131072-byte MAX_ARG_STRLEN cap)"
  set +e
  FX13_OUT="$(run_filter "$WORKDIR/fx13.json" "$CORPUS_DIR/state.json" "$CORPUS_DIR/archive/state.json")"
  FX13_RC=$?
  set -e 2>/dev/null || true
  if [[ "$FX13_RC" -eq 0 ]] && \
     [[ "$(printf '%s' "$FX13_OUT" | jq '.counts.corroborated')" == "400" ]] && \
     [[ "$(printf '%s' "$FX13_OUT" | jq '.prompt')" == "true" ]]; then
    common_test_pass "Fixture 13: oversized (> MAX_ARG_STRLEN) document exits 0 with well-formed counts (corroborated=400, prompt=true)"
  else
    common_test_fail "Fixture 13: expected exit 0, corroborated=400, prompt=true; got rc=$FX13_RC" "$FX13_OUT"
  fi
fi

# =====================================================================
# No specs/** touched by this suite.
# =====================================================================
common_test_info "=== specs/** untouched ==="
SPECS_STATUS_AFTER="$(cd "$REPO_ROOT_RESOLVED" 2>/dev/null && git status --porcelain specs/ 2>/dev/null || true)"
if [[ "$SPECS_STATUS_AFTER" == "$SPECS_STATUS_BEFORE" ]]; then
  common_test_pass "specs/** is unchanged (before/after this suite's fixtures) -- no live specs/ write"
else
  common_test_fail "specs/** status changed across this suite's run (before vs after differ):
BEFORE:
$SPECS_STATUS_BEFORE
AFTER:
$SPECS_STATUS_AFTER"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: $PASSED passed, $FAILED failed"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0

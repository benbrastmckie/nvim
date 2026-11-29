#!/usr/bin/env bash
# test-lint-option-rendering.sh - Both-polarity fixture test for
# scripts/lint/lint-option-rendering.sh.
#
# The lint's job is to fail distinctly on each of the three violation classes (a drifted
# truncation-width literal, a bare character-slice label, a lowercase severity interpolation)
# while staying silent on correctly-authored option-rendering code, on an unrelated fixture, and
# on every allowlisted file. This suite plants synthetic fixtures in a scratch directory and
# asserts both polarities; it never mutates the repository.
#
# Structural model: test-lint-subject-resolution-declaration.sh (mktemp -d WORKDIR,
# common_test_resolve_subject / common_test_declare_subject, common_test_pass/_fail/_info).
#
# No on-disk fixture files are committed -- every fixture below is built and torn down inside the
# mktemp -d WORKDIR.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.
# Note this is a test OF a lint: its exit code reports test success, not lint success.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
LINT_SCRIPT="$(common_test_resolve_subject "lint-option-rendering.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lint/lint-option-rendering.sh" \
  "$SCRIPT_DIR/../lint/lint-option-rendering.sh")" || exit 2
common_test_declare_subject "$LINT_SCRIPT"

PASSED=0
FAILED=0
common_test_workdir_init

# =====================================================================
# Case 1 (FAILING): DRIFTED_WIDTH -- a truncation-context line quoting "label"/"description" with
# a width literal other than 60.
# =====================================================================
common_test_info "=== FAILING: drifted truncation-width literal ==="

CASE1_DIR="$WORKDIR/case1"
mkdir -p "$CASE1_DIR"
cat > "$CASE1_DIR/test-seeded-drifted-width.sh" << 'EOF'
#!/usr/bin/env bash
# Truncate the "label" to 50 chars for display, word-boundary aware.
build_option() {
  echo '{"label": "placeholder", "description": "placeholder"}'
}
EOF

case1_out="$(bash "$LINT_SCRIPT" "$CASE1_DIR" 2>&1)"
case1_rc=$?
if [[ $case1_rc -ne 0 ]]; then
  common_test_pass "drifted width literal exits non-zero"
else
  common_test_fail "drifted width literal exited 0 (expected non-zero):
$case1_out"
fi
if grep -q '\[VIOLATION\].*test-seeded-drifted-width\.sh.*width literal' <<< "$case1_out"; then
  common_test_pass "DRIFTED_WIDTH reported, naming the seeded file"
else
  common_test_fail "DRIFTED_WIDTH not reported as expected:
$case1_out"
fi

# =====================================================================
# Case 2 (FAILING): BARE_SLICE -- a bare character-slice label/description expression.
# =====================================================================
common_test_info "=== FAILING: bare character-slice label expression ==="

CASE2_DIR="$WORKDIR/case2"
mkdir -p "$CASE2_DIR"
cat > "$CASE2_DIR/test-seeded-bare-slice.sh" << 'EOF'
#!/usr/bin/env bash
# Python heredoc embedded in a shell script, matching the historical tier-3 call site's own shape.
python3 - << 'PYEOF'
description = item.get("description", "")
label = description[:40] + ("..." if len(description) > 40 else "")
PYEOF
EOF

case2_out="$(bash "$LINT_SCRIPT" "$CASE2_DIR" 2>&1)"
case2_rc=$?
if [[ $case2_rc -ne 0 ]]; then
  common_test_pass "bare character-slice label exits non-zero"
else
  common_test_fail "bare character-slice label exited 0 (expected non-zero):
$case2_out"
fi
if grep -q '\[VIOLATION\].*test-seeded-bare-slice\.sh.*bare character-slice' <<< "$case2_out"; then
  common_test_pass "BARE_SLICE reported, naming the seeded file"
else
  common_test_fail "BARE_SLICE not reported as expected:
$case2_out"
fi

# =====================================================================
# Case 3 (FAILING): LOWERCASE_SEVERITY -- a severity value interpolated without Title-Case
# rendering, in an option-description-building context.
# =====================================================================
common_test_info "=== FAILING: lowercase severity interpolated into a description ==="

CASE3_DIR="$WORKDIR/case3"
mkdir -p "$CASE3_DIR"
cat > "$CASE3_DIR/test-seeded-lowercase-severity.sh" << 'EOF'
#!/usr/bin/env bash
# Python heredoc embedded in a shell script, matching the historical tier-3 call site's own shape.
python3 - << 'PYEOF'
severity = item.get("severity", "low")
desc_str = f"{severity} | {loc} | From: {group_label}".strip(" |")
PYEOF
EOF

case3_out="$(bash "$LINT_SCRIPT" "$CASE3_DIR" 2>&1)"
case3_rc=$?
if [[ $case3_rc -ne 0 ]]; then
  common_test_pass "lowercase severity interpolation exits non-zero"
else
  common_test_fail "lowercase severity interpolation exited 0 (expected non-zero):
$case3_out"
fi
if grep -q '\[VIOLATION\].*test-seeded-lowercase-severity\.sh.*Title-Case' <<< "$case3_out"; then
  common_test_pass "LOWERCASE_SEVERITY reported, naming the seeded file"
else
  common_test_fail "LOWERCASE_SEVERITY not reported as expected:
$case3_out"
fi

# =====================================================================
# Case 4 (PASSING): correctly-authored option-rendering code -- routes severity and truncation
# through the module, and an unrelated array slice on a non-label identifier is not flagged.
# =====================================================================
common_test_info "=== PASSING: correctly-authored code is not flagged ==="

CASE4_DIR="$WORKDIR/case4"
mkdir -p "$CASE4_DIR"
cat > "$CASE4_DIR/test-seeded-correct.sh" << 'EOF'
#!/usr/bin/env bash
# Severity is rendered Title-Case through the module; truncation goes through truncate_label.
build_option() {
  sev="$(severity_label "$1")"
  label="$(truncate_label "$2" "$label_width")"
  echo "{\"label\": \"$label\", \"description\": \"$sev\"}"
}
# An unrelated array slice on a non-label identifier (first three files of a group summary) --
# must never be flagged as a bare-slice label defect.
file_list_head="${files[0:3]}"
EOF

case4_out="$(bash "$LINT_SCRIPT" "$CASE4_DIR" 2>&1)"
case4_rc=$?
if [[ $case4_rc -eq 0 ]]; then
  common_test_pass "correctly-authored option-rendering code is not flagged"
else
  common_test_fail "correctly-authored code was unexpectedly flagged (rc=$case4_rc):
$case4_out"
fi

# =====================================================================
# Case 5 (PASSING): unrelated fixture with no option-rendering context at all -- no over-matching
# even though it mentions "truncate" and "$severity" for unconnected reasons.
# =====================================================================
common_test_info "=== PASSING: unrelated fixture is not flagged (no over-matching) ==="

CASE5_DIR="$WORKDIR/case5"
mkdir -p "$CASE5_DIR"
cat > "$CASE5_DIR/test-seeded-unrelated.sh" << 'EOF'
#!/usr/bin/env bash
# This test asserts that a cache entry longer than 65 chars truncates with a loud notice.
case "$severity" in
  critical|high) echo "escalate" ;;
  *) echo "log" ;;
esac
EOF

case5_out="$(bash "$LINT_SCRIPT" "$CASE5_DIR" 2>&1)"
case5_rc=$?
if [[ $case5_rc -eq 0 ]]; then
  common_test_pass "unrelated fixture is not flagged (no over-matching)"
else
  common_test_fail "unrelated fixture was unexpectedly flagged:
$case5_out"
fi

# =====================================================================
# Case 6 (PASSING, allowlist path): a seeded violation at a path whose SUFFIX matches an
# allowlisted entry is reported as EXEMPT, not as a violation.
# =====================================================================
common_test_info "=== PASSING: allowlisted path is EXEMPT, not a violation ==="

CASE6_DIR="$WORKDIR/case6/agent-system/extensions/core/scripts/tests"
mkdir -p "$CASE6_DIR"
cat > "$CASE6_DIR/test-lint-option-rendering.sh" << 'EOF'
#!/usr/bin/env bash
# Seeded violation strings reproducing the bad shapes, same as this suite's own real fixtures.
description = item.get("description", "")
label = description[:40]
EOF

case6_out="$(bash "$LINT_SCRIPT" --verbose "$WORKDIR/case6" 2>&1)"
case6_rc=$?
if [[ $case6_rc -eq 0 ]]; then
  common_test_pass "allowlisted path exits 0 (exempted, not a violation)"
else
  common_test_fail "allowlisted path was unexpectedly flagged as a violation (rc=$case6_rc):
$case6_out"
fi
if grep -q '\[EXEMPT\].*test-lint-option-rendering\.sh' <<< "$case6_out"; then
  common_test_pass "allowlisted path reported as [EXEMPT] under --verbose"
else
  common_test_fail "allowlisted path not reported as [EXEMPT]:
$case6_out"
fi

# =====================================================================
# Case 7 (live-corpus case): run the lint with no positional argument -- the default seven-file
# scan against the real source store. The standing assertion that the gate is not red.
# =====================================================================
common_test_info "=== Live-corpus case: default (seven-file) corpus against the real source store ==="

case7_out="$(bash "$LINT_SCRIPT" 2>&1)"
case7_rc=$?
if [[ $case7_rc -eq 0 ]]; then
  common_test_pass "default corpus against the live source store exits 0"
else
  common_test_fail "default corpus against the live source store did not exit 0 (rc=$case7_rc):
$case7_out"
fi

# =====================================================================
# Case 8 (live-corpus case): run the lint over the whole source store explicitly -- confirms the
# reasoned allowlist covers every genuine pre-existing out-of-scope site.
# =====================================================================
common_test_info "=== Live-corpus case: whole-source-store audit scan ==="

EXT_ROOT="$(dirname "$(dirname "$LINT_SCRIPT")")"
EXT_ROOT="$(dirname "$(dirname "$EXT_ROOT")")"
# EXT_ROOT now points at .../agent-system/extensions (two levels above scripts/lint or
# .claude/scripts/lint -- works for either resolution mode since both are two levels under the
# extensions/ or core/ root respectively); fall back to a direct repo-relative guess if not found.
if [[ ! -d "$EXT_ROOT" ]] || [[ "$(basename "$EXT_ROOT")" != "extensions" && "$(basename "$EXT_ROOT")" != "core" ]]; then
  EXT_ROOT="$REPO_ROOT/agent-system/extensions"
fi
[[ "$(basename "$EXT_ROOT")" == "core" ]] && EXT_ROOT="$(dirname "$EXT_ROOT")"

if [[ -d "$EXT_ROOT" ]]; then
  case8_out="$(bash "$LINT_SCRIPT" --verbose "$EXT_ROOT" 2>&1)"
  case8_rc=$?
  if [[ $case8_rc -eq 0 ]]; then
    common_test_pass "whole-source-store audit scan exits 0 (every real finding is reasoned-allowlisted)"
  else
    common_test_fail "whole-source-store audit scan did not exit 0 (rc=$case8_rc) -- a new unallowlisted site appeared; fix the site or add a reasoned allowlist entry:
$case8_out"
  fi
else
  common_test_info "skipping whole-source-store audit scan: could not resolve extensions root ($EXT_ROOT)"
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

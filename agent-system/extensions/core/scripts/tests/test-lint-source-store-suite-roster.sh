#!/usr/bin/env bash
# test-lint-source-store-suite-roster.sh - Fixture suite for
# scripts/lint/lint-source-store-suite-roster.sh.
#
# Covers: a seeded violation is detected; an allowlisted violation is not; a rostered suite is
# not; the roster is read from the resolved tree rather than hardcoded (full fixture-repo case);
# and resolution succeeds with only a deployed tree present -- the consumer-reachability
# property this lint exists to have, unlike Gates 27 and 29.
#
# Structural model: test-lint-subject-resolution-declaration.sh (mktemp -d WORKDIR,
# common_test_resolve_subject / common_test_declare_subject, common_test_pass/_fail/_info).
#
# This suite's own subject resolves deploy-tree-first (it is itself a candidate for the roster
# this lint polices, and is allowlisted "permanent" in the lint's own EXCLUDED_BASENAMES for
# exactly that reason -- see the lint's own header).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.
# Note this is a test OF a lint: its exit code reports test success, not lint success.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
LINT_SCRIPT="$(common_test_resolve_subject "lint-source-store-suite-roster.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lint/lint-source-store-suite-roster.sh" \
  "$SCRIPT_DIR/../lint/lint-source-store-suite-roster.sh")" || exit 2
common_test_declare_subject "$LINT_SCRIPT"
LIB_COMMON="$(common_test_resolve_subject "common.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/common.sh" \
  "$SCRIPT_DIR/../lib/common.sh")" || exit 2
common_test_declare_subject "$LIB_COMMON"

PASSED=0
FAILED=0
common_test_workdir_init

# =====================================================================
# Case 1 (FAILING): a seeded violation -- source-store-mode call, no roster/allowlist entry.
# Scan-path override only; the real repo's run-all.sh roster still governs (basename-matched),
# so an invented basename not present there is a genuine violation.
# =====================================================================
common_test_info "=== FAILING: seeded violation (unrostered, unallowlisted basename) ==="

CASE1_DIR="$WORKDIR/case1"
mkdir -p "$CASE1_DIR"
cat > "$CASE1_DIR/test-seeded-unrostered-xyz.sh" << 'EOF'
#!/usr/bin/env bash
SUBJECT="$(common_test_resolve_subject "widget.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/widget.sh" \
  "$SCRIPT_DIR/../widget.sh")" || exit 2
EOF

case1_out="$(bash "$LINT_SCRIPT" "$CASE1_DIR" 2>&1)"
case1_rc=$?
if [[ $case1_rc -ne 0 ]]; then
  common_test_pass "seeded violation: exits non-zero"
else
  common_test_fail "seeded violation: exited 0 (expected non-zero):
$case1_out"
fi
if grep -q '\[VIOLATION\].*test-seeded-unrostered-xyz\.sh' <<< "$case1_out"; then
  common_test_pass "seeded violation: names the offending file"
else
  common_test_fail "seeded violation not reported as expected:
$case1_out"
fi

# =====================================================================
# Case 2 (PASSING): same call shape, but basename matches a Layer-2 allowlist entry.
# =====================================================================
common_test_info "=== PASSING: allowlisted basename, same violating call shape ==="

CASE2_DIR="$WORKDIR/case2"
mkdir -p "$CASE2_DIR"
cp "$CASE1_DIR/test-seeded-unrostered-xyz.sh" "$CASE2_DIR/test-validate-handoff.sh"

case2_out="$(bash "$LINT_SCRIPT" --verbose "$CASE2_DIR" 2>&1)"
case2_rc=$?
if [[ $case2_rc -eq 0 ]]; then
  common_test_pass "allowlisted basename: exits 0"
else
  common_test_fail "allowlisted basename: expected exit 0, got $case2_rc:
$case2_out"
fi
if grep -q '\[EXEMPT\].*test-validate-handoff\.sh' <<< "$case2_out"; then
  common_test_pass "allowlisted basename: reported as EXEMPT under --verbose"
else
  common_test_fail "allowlisted basename not reported as EXEMPT:
$case2_out"
fi

# =====================================================================
# Case 3 (PASSING): same call shape, but basename matches a real roster entry.
# =====================================================================
common_test_info "=== PASSING: rostered basename, same violating call shape ==="

CASE3_DIR="$WORKDIR/case3"
mkdir -p "$CASE3_DIR"
cp "$CASE1_DIR/test-seeded-unrostered-xyz.sh" "$CASE3_DIR/test-gate-out-self-attribution.sh"

case3_out="$(bash "$LINT_SCRIPT" "$CASE3_DIR" 2>&1)"
case3_rc=$?
if [[ $case3_rc -eq 0 ]]; then
  common_test_pass "rostered basename: exits 0 (no violation reported)"
else
  common_test_fail "rostered basename: expected exit 0, got $case3_rc:
$case3_out"
fi
if ! grep -q 'VIOLATION' <<< "$case3_out"; then
  common_test_pass "rostered basename: no [VIOLATION] line"
else
  common_test_fail "rostered basename unexpectedly flagged:
$case3_out"
fi

# =====================================================================
# Case 4 (full fixture repo): the roster is read from the RESOLVED tree, not hardcoded. Two
# independent fixture repos with DIFFERENT rosters produce DIFFERENT verdicts for the SAME
# unrostered-in-fixture-A basename.
# =====================================================================
common_test_info "=== roster is read from the resolved tree, not hardcoded (two fixture repos) ==="

build_fixture_repo() {
  local root="$1" roster_entry="$2"
  mkdir -p "$root/.claude/scripts/lint" "$root/.claude/scripts/lib" "$root/.claude/scripts/tests"
  ( cd "$root" && git init -q && git config user.email t@t.com && git config user.name t )
  cp "$LINT_SCRIPT" "$root/.claude/scripts/lint/lint-source-store-suite-roster.sh"
  cp "$LIB_COMMON" "$root/.claude/scripts/lib/common.sh"
  cat > "$root/.claude/scripts/tests/run-all.sh" << EOF
SOURCE_STORE_REQUIRED_BASENAMES=(
  ${roster_entry}
)
EOF
  cat > "$root/.claude/scripts/tests/test-fixture-subject.sh" << 'FIXEOF'
#!/usr/bin/env bash
SUBJECT="$(common_test_resolve_subject "widget.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/widget.sh" \
  "$SCRIPT_DIR/../widget.sh")" || exit 2
FIXEOF
}

FIXTURE_A="$WORKDIR/fixtureA"
FIXTURE_B="$WORKDIR/fixtureB"
build_fixture_repo "$FIXTURE_A" '  "test-other-unrelated.sh"'
build_fixture_repo "$FIXTURE_B" '  "test-fixture-subject.sh"'

case4a_out="$(bash "$FIXTURE_A/.claude/scripts/lint/lint-source-store-suite-roster.sh" 2>&1)"
case4a_rc=$?
case4b_out="$(bash "$FIXTURE_B/.claude/scripts/lint/lint-source-store-suite-roster.sh" 2>&1)"
case4b_rc=$?

if [[ $case4a_rc -ne 0 ]] && grep -q '\[VIOLATION\].*test-fixture-subject\.sh' <<< "$case4a_out"; then
  common_test_pass "fixture A (subject NOT in its own roster): violation reported"
else
  common_test_fail "fixture A: expected a violation for test-fixture-subject.sh, got rc=$case4a_rc:
$case4a_out"
fi
if [[ $case4b_rc -eq 0 ]]; then
  common_test_pass "fixture B (subject IS in its own, different roster): exits 0"
else
  common_test_fail "fixture B: expected exit 0 (subject is rostered there), got rc=$case4b_rc:
$case4b_out"
fi

# =====================================================================
# Case 5 (consumer-reachability): resolution succeeds with ONLY a deployed tree present -- no
# agent-system/extensions anywhere under the fixture root. This is the property Gates 27 and 29
# structurally lack and this lint exists to have.
# =====================================================================
common_test_info "=== consumer-reachability: resolves with only a deployed tree present ==="

CONSUMER_FIXTURE="$WORKDIR/consumer-only"
build_fixture_repo "$CONSUMER_FIXTURE" '  "test-fixture-subject.sh"'
# build_fixture_repo already created ONLY .claude/scripts/{lint,lib,tests} -- confirm no
# agent-system/ exists anywhere under this fixture root (the consumer-shaped precondition).
if [[ -d "$CONSUMER_FIXTURE/agent-system" ]]; then
  common_test_fail "consumer fixture unexpectedly has an agent-system/ directory -- precondition broken"
else
  common_test_pass "consumer fixture precondition: no agent-system/ directory present"
fi

consumer_out="$(bash "$CONSUMER_FIXTURE/.claude/scripts/lint/lint-source-store-suite-roster.sh" --verbose 2>&1)"
consumer_rc=$?
if [[ $consumer_rc -eq 0 ]]; then
  common_test_pass "consumer-only fixture: lint resolves and reports clean (exit 0), no agent-system/ needed"
else
  common_test_fail "consumer-only fixture: expected exit 0, got $consumer_rc:
$consumer_out"
fi
if grep -q "Resolved run-all.sh: $CONSUMER_FIXTURE/.claude/scripts/tests/run-all.sh" <<< "$consumer_out"; then
  common_test_pass "consumer-only fixture: resolved the deployed run-all.sh (no source-store fallback needed)"
else
  common_test_fail "consumer-only fixture: did not resolve the expected deployed run-all.sh path:
$consumer_out"
fi

# =====================================================================
# Case 6 (ENV ERROR): roster file missing entirely -> exit 2, not a false clean pass.
# =====================================================================
common_test_info "=== ENV ERROR: missing run-all.sh -> exit 2 ==="

NOROSTER_FIXTURE="$WORKDIR/noroster"
mkdir -p "$NOROSTER_FIXTURE/.claude/scripts/lint" "$NOROSTER_FIXTURE/.claude/scripts/lib" "$NOROSTER_FIXTURE/.claude/scripts/tests"
( cd "$NOROSTER_FIXTURE" && git init -q && git config user.email t@t.com && git config user.name t )
cp "$LINT_SCRIPT" "$NOROSTER_FIXTURE/.claude/scripts/lint/lint-source-store-suite-roster.sh"
cp "$LIB_COMMON" "$NOROSTER_FIXTURE/.claude/scripts/lib/common.sh"
# Deliberately no run-all.sh anywhere under this fixture.

noroster_out="$(bash "$NOROSTER_FIXTURE/.claude/scripts/lint/lint-source-store-suite-roster.sh" 2>&1)"
noroster_rc=$?
if [[ $noroster_rc -eq 2 ]]; then
  common_test_pass "missing run-all.sh: exits 2 (environment error, not a false clean pass)"
else
  common_test_fail "missing run-all.sh: expected exit 2, got $noroster_rc:
$noroster_out"
fi

# =====================================================================
# Case 7 (live corpus): the real tree reports zero violations, under the pre-redeploy true-read
# mechanism (CORE_TEST_SUBJECT_MODE=source-store), since this suite itself may run before the
# redeploy phase that would otherwise make the deployed copy current.
# =====================================================================
common_test_info "=== PASSING: live corpus reports zero violations (source-store true-read) ==="

live_out="$(CORE_TEST_SUBJECT_MODE=source-store bash "$LINT_SCRIPT" 2>&1)"
live_rc=$?
if [[ $live_rc -eq 0 ]]; then
  common_test_pass "live corpus: lint exits 0 against the real tree"
else
  common_test_fail "live corpus: unexpected violation(s) against the real tree:
$live_out"
fi

echo ""
echo "====================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "====================================="
[[ $FAILED -eq 0 ]] && exit 0
exit 1

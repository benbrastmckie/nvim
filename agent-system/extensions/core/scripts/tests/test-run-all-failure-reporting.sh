#!/usr/bin/env bash
# test-run-all-failure-reporting.sh - Regression suite for run-all.sh's per-suite failure naming
# and end-of-run failure roster contract (Defect 1 of the harness-fix task: "failing suites are
# never named"). Proves a deliberately-failing fixture suite IS named -- both inline and in the
# consolidated roster -- so the "zero [FAIL] markers" symptom this task fixed can never silently
# regress.
#
# Structural model: test-run-all-parallel.sh's synthetic-fixture-directory pattern (a minimal
# source-store-shaped tree under a mktemp WORKDIR, with the REAL run-all.sh copied in so its own
# SCRIPT_DIR resolution stays inside the fixture, never the real repo's 105-suite battery).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
RUN_ALL_SRC="$CORE_DIR/tests/run-all.sh"

if [ ! -f "$RUN_ALL_SRC" ]; then
  echo "ERROR: expected $RUN_ALL_SRC" >&2
  exit 2
fi

PASSED=0
FAILED=0
common_test_workdir_init

EXT_ROOT="$WORKDIR/exts"
TESTS_DIR="$EXT_ROOT/core/scripts/tests"
mkdir -p "$TESTS_DIR"
echo '{}' > "$EXT_ROOT/core/manifest.json"
cp "$RUN_ALL_SRC" "$TESTS_DIR/run-all.sh"
chmod +x "$TESTS_DIR/run-all.sh"
FIXTURE_RUNNER="$TESTS_DIR/run-all.sh"

# ── Fixture suites: 3 quick passes + 2 deliberately-failing (named so their paths are
# unambiguous in the output) ────────────────────────────────────────────────────────────────
for n in 1 2 3; do
  cat > "$TESTS_DIR/test-fixture-pass$n.sh" << 'EOF'
#!/usr/bin/env bash
exit 0
EOF
  chmod +x "$TESTS_DIR/test-fixture-pass$n.sh"
done
cat > "$TESTS_DIR/test-fixture-fail-a.sh" << 'EOF'
#!/usr/bin/env bash
echo "deliberate fixture failure a"
exit 1
EOF
cat > "$TESTS_DIR/test-fixture-fail-b.sh" << 'EOF'
#!/usr/bin/env bash
echo "deliberate fixture failure b"
exit 1
EOF
chmod +x "$TESTS_DIR/test-fixture-fail-a.sh" "$TESTS_DIR/test-fixture-fail-b.sh"
FAIL_PATH_A="$TESTS_DIR/test-fixture-fail-a.sh"
FAIL_PATH_B="$TESTS_DIR/test-fixture-fail-b.sh"

check_naming_and_roster() {
  # Usage: check_naming_and_roster LABEL OUTPUT
  # Asserts, against one run-all.sh invocation's captured stdout+stderr:
  #   - both failing fixtures are named in an inline [FAIL] <path> line
  #   - both failing fixtures' paths appear in the end-of-run roster block
  #   - the roster header's count matches the tally line's failed count (2)
  #   - the total count of literal `[FAIL]` token occurrences equals the number of failing
  #     fixtures (2) -- proving the roster did not reintroduce the token and double it
  local label="$1" out="$2"

  if printf '%s\n' "$out" | grep -qF "[FAIL] $FAIL_PATH_A" && \
     printf '%s\n' "$out" | grep -qF "[FAIL] $FAIL_PATH_B"; then
    common_test_pass "$label: both failing fixtures named in an inline [FAIL] <path> line"
  else
    common_test_fail "$label: inline [FAIL] naming missing for one or both fixtures: $out"
  fi

  if printf '%s\n' "$out" | grep -q '^\[run-all\] Failing suites (2):$'; then
    common_test_pass "$label: roster header present with count 2"
  else
    common_test_fail "$label: roster header missing or wrong count: $out"
  fi

  if printf '%s\n' "$out" | grep -qF "    $FAIL_PATH_A" && \
     printf '%s\n' "$out" | grep -qF "    $FAIL_PATH_B"; then
    common_test_pass "$label: both failing fixtures' paths appear in the roster block"
  else
    common_test_fail "$label: roster block missing one or both fixture paths: $out"
  fi

  local tally_failed
  tally_failed="$(printf '%s\n' "$out" | grep -oE '^\[run-all\] [0-9]+ passed, [0-9]+ failed' | grep -oE '[0-9]+ failed' | grep -oE '^[0-9]+')"
  if [ "$tally_failed" = "2" ]; then
    common_test_pass "$label: tally line's failed count (2) matches the roster header's count"
  else
    common_test_fail "$label: tally line's failed count ('$tally_failed') does not match roster count (2): $out"
  fi

  local fail_token_count
  fail_token_count="$(printf '%s\n' "$out" | grep -oF '[FAIL]' | wc -l | tr -d ' ')"
  if [ "$fail_token_count" = "2" ]; then
    common_test_pass "$label: total [FAIL] token occurrences (2) equals the failing-suite count -- roster did not double-count"
  else
    common_test_fail "$label: total [FAIL] token occurrences ($fail_token_count) does not equal 2 -- roster may have reintroduced the token: $out"
  fi
}

# =====================================================================
# Case set 1: default (--jobs 1, no --quiet)
# =====================================================================
default_out="$(bash "$FIXTURE_RUNNER" 2>&1)"
check_naming_and_roster "default (--jobs 1)" "$default_out"

# =====================================================================
# Case set 2: --quiet -- the naming and roster contract is NOT suppressed by --quiet.
# =====================================================================
quiet_out="$(bash "$FIXTURE_RUNNER" --quiet 2>&1)"
check_naming_and_roster "--quiet" "$quiet_out"

# =====================================================================
# Case set 3: --jobs 3 (parallel path parity) -- both --quiet and non-quiet.
# =====================================================================
jobs3_out="$(bash "$FIXTURE_RUNNER" --jobs 3 2>&1)"
check_naming_and_roster "--jobs 3" "$jobs3_out"

jobs3_quiet_out="$(bash "$FIXTURE_RUNNER" --quiet --jobs 3 2>&1)"
check_naming_and_roster "--jobs 3 --quiet" "$jobs3_quiet_out"

# =====================================================================
# Case: an all-passing fixture set prints no roster block at all and exits 0.
# =====================================================================
GREEN_EXT_ROOT="$WORKDIR/exts_green"
GREEN_TESTS_DIR="$GREEN_EXT_ROOT/core/scripts/tests"
mkdir -p "$GREEN_TESTS_DIR"
echo '{}' > "$GREEN_EXT_ROOT/core/manifest.json"
cp "$RUN_ALL_SRC" "$GREEN_TESTS_DIR/run-all.sh"
chmod +x "$GREEN_TESTS_DIR/run-all.sh"
for n in 1 2 3; do
  cat > "$GREEN_TESTS_DIR/test-fixture-pass$n.sh" << 'EOF'
#!/usr/bin/env bash
exit 0
EOF
  chmod +x "$GREEN_TESTS_DIR/test-fixture-pass$n.sh"
done
green_out="$(bash "$GREEN_TESTS_DIR/run-all.sh" 2>&1)"
green_rc=$?
if [ "$green_rc" -eq 0 ]; then
  common_test_pass "all-green fixture: exits 0"
else
  common_test_fail "all-green fixture: expected exit 0, got $green_rc: $green_out"
fi
if printf '%s\n' "$green_out" | grep -q '^\[run-all\] Failing suites'; then
  common_test_fail "all-green fixture: unexpectedly printed a roster block: $green_out"
else
  common_test_pass "all-green fixture: no roster block printed"
fi

# =====================================================================
# Manifest classification cases: a fixture-local known-failures.txt (never the real repo's
# manifest) classifies one failing fixture as EXPECTED and leaves the other unlisted (NEW).
# =====================================================================
if [ -f "$TESTS_DIR/known-failures.txt" ]; then
  common_test_fail "manifest setup: known-failures.txt unexpectedly already exists in the fixture"
else
  common_test_pass "missing-manifest case: no known-failures.txt present before this point (today's behavior exactly, confirmed by the case sets above)"
fi

cat > "$TESTS_DIR/known-failures.txt" << EOF
# fixture-local manifest -- classifies fail-a as EXPECTED, leaves fail-b unlisted (NEW)
test-fixture-fail-a.sh|real-defect|deliberate fixture classification|test-owner
EOF

manifest_out="$(bash "$FIXTURE_RUNNER" 2>&1)"
if printf '%s\n' "$manifest_out" | grep -qF '(1 expected, 1 NEW)'; then
  common_test_pass "manifest: tally shows (1 expected, 1 NEW) when one of two failures is manifest-listed"
else
  common_test_fail "manifest: expected '(1 expected, 1 NEW)' in tally: $manifest_out"
fi
if printf '%s\n' "$manifest_out" | grep -qF "$FAIL_PATH_A (EXPECTED)"; then
  common_test_pass "manifest: roster annotates the listed fixture (EXPECTED)"
else
  common_test_fail "manifest: roster did not annotate the listed fixture (EXPECTED): $manifest_out"
fi
if printf '%s\n' "$manifest_out" | grep -qF "$FAIL_PATH_B (NEW)"; then
  common_test_pass "manifest: roster annotates the unlisted fixture (NEW)"
else
  common_test_fail "manifest: roster did not annotate the unlisted fixture (NEW): $manifest_out"
fi
manifest_prefix="$(printf '%s\n' "$manifest_out" | grep -oE '^\[run-all\] [0-9]+ passed, [0-9]+ failed')"
if [ "$manifest_prefix" = "[run-all] 3 passed, 2 failed" ]; then
  common_test_pass "manifest: leading 'N passed, M failed' prefix is byte-identical to the pre-manifest form"
else
  common_test_fail "manifest: leading tally prefix changed: $manifest_prefix"
fi

# --fail-on-new: exits nonzero because fail-b is NEW (unlisted).
bash "$FIXTURE_RUNNER" --fail-on-new >/dev/null 2>&1
fail_on_new_rc=$?
if [ "$fail_on_new_rc" -ne 0 ]; then
  common_test_pass "--fail-on-new: exits nonzero when at least one failure is NEW"
else
  common_test_fail "--fail-on-new: expected nonzero exit with an unlisted failure present, got 0"
fi

# Now classify BOTH failing fixtures as EXPECTED -- --fail-on-new must exit 0.
cat > "$TESTS_DIR/known-failures.txt" << EOF
test-fixture-fail-a.sh|real-defect|deliberate fixture classification|test-owner
test-fixture-fail-b.sh|real-defect|deliberate fixture classification|test-owner
EOF
all_expected_out="$(bash "$FIXTURE_RUNNER" 2>&1)"
if printf '%s\n' "$all_expected_out" | grep -qF '(2 expected, 0 NEW)'; then
  common_test_pass "manifest: tally shows (2 expected, 0 NEW) when both failures are manifest-listed"
else
  common_test_fail "manifest: expected '(2 expected, 0 NEW)' in tally: $all_expected_out"
fi
bash "$FIXTURE_RUNNER" --fail-on-new >/dev/null 2>&1
all_expected_rc=$?
if [ "$all_expected_rc" -eq 0 ]; then
  common_test_pass "--fail-on-new: exits 0 when every failure is manifest-listed (EXPECTED)"
else
  common_test_fail "--fail-on-new: expected exit 0 when all failures are EXPECTED, got $all_expected_rc"
fi
# Default (no --fail-on-new) exit-code semantics are unchanged: still nonzero even though every
# failure is EXPECTED -- EXPECTED does not mean "does not count as a failure" without the flag.
bash "$FIXTURE_RUNNER" >/dev/null 2>&1
default_with_manifest_rc=$?
if [ "$default_with_manifest_rc" -ne 0 ]; then
  common_test_pass "default exit code (no --fail-on-new) stays nonzero even when all failures are EXPECTED"
else
  common_test_fail "default exit code changed to 0 with a manifest present -- default semantics must be unaffected"
fi

# Deleting known-failures.txt restores the pre-manifest tally and roster exactly.
rm -f "$TESTS_DIR/known-failures.txt"
post_delete_out="$(bash "$FIXTURE_RUNNER" 2>&1)"
if [ "$post_delete_out" = "$default_out" ]; then
  common_test_pass "deleting known-failures.txt restores byte-identical pre-manifest output"
else
  common_test_fail "deleting known-failures.txt did not restore the original output: $(diff <(echo "$default_out") <(echo "$post_delete_out"))"
fi

# =====================================================================
# Roster-header format-stability assertion: verify-deploy.sh's gate8_run() discriminates a
# clean run from an all-expected run SOLELY by the line-initial PRESENCE of this exact literal
# prefix -- "[run-all] Failing suites (" -- never by parsing the numeric tally. Pinning this
# exact string here (in the suite that already owns the roster contract) means a future format
# change to the roster header fails this suite loudly instead of silently breaking Gate 8's
# clean-vs-all-expected discriminator. Checked under --quiet too, since gate8_run() always
# passes --quiet to its child invocation.
# =====================================================================
if printf '%s\n' "$default_out" | grep -qE '^\[run-all\] Failing suites \('; then
  common_test_pass "roster-header format-stability: the line-initial '[run-all] Failing suites (' prefix is present when failures occur (default)"
else
  common_test_fail "roster-header format-stability: expected a line-initial '[run-all] Failing suites (' prefix" "$default_out"
fi
if printf '%s\n' "$quiet_out" | grep -qE '^\[run-all\] Failing suites \('; then
  common_test_pass "roster-header format-stability: the prefix survives --quiet (gate8_run()'s own invocation shape)"
else
  common_test_fail "roster-header format-stability: expected the prefix to survive --quiet" "$quiet_out"
fi
if printf '%s\n' "$green_out" | grep -qE '^\[run-all\] Failing suites \('; then
  common_test_fail "roster-header format-stability: an all-green run unexpectedly carries the roster-header prefix" "$green_out"
else
  common_test_pass "roster-header format-stability: an all-green run never carries the roster-header prefix (the discriminator's clean-case safety)"
fi

# =====================================================================
# Roster-staleness checks: regression coverage for Dimension 1 (a rostered suite that now
# PASSES) and Dimension 2 (a `specs/`-rooted path citation in a row's `reason` field that no
# longer resolves). Both checks are strictly advisory: never affect exit status, never emit the
# [FAIL] token, and stay silent for a suite narrowed out via --only or SKIPped.
# =====================================================================

# ── Dimension 1: stale-row report fires on an all-green fixture; run still exits 0 ────────────
cat > "$GREEN_TESTS_DIR/known-failures.txt" << EOF
test-fixture-pass1.sh|real-defect|no path citation in this reason|needs-owner
EOF
stale_out="$(bash "$GREEN_TESTS_DIR/run-all.sh" 2>&1)"
stale_rc=$?
if printf '%s\n' "$stale_out" | grep -qF "STALE ROSTER ROW: test-fixture-pass1.sh is listed in known-failures.txt but PASSED in this run"; then
  common_test_pass "stale-row: an all-green fixture roster row fires the stale-row report"
else
  common_test_fail "stale-row: expected a STALE ROSTER ROW line for test-fixture-pass1.sh: $stale_out"
fi
if [ "$stale_rc" -eq 0 ]; then
  common_test_pass "stale-row: the run still exits 0 (advisory only -- no exit-status impact)"
else
  common_test_fail "stale-row: expected exit 0, got $stale_rc"
fi
if printf '%s\n' "$stale_out" | grep -qF '[FAIL]'; then
  common_test_fail "stale-row: output unexpectedly contains the [FAIL] token: $stale_out"
else
  common_test_pass "stale-row: output contains no [FAIL] token"
fi

# ── Dimension 1 narrowed-run guard: excluding the rostered suite via --only suppresses the
# stale-row report entirely (the PASSED-vs-NOT-RUN false-positive guard) ──────────────────────
narrowed_out="$(bash "$GREEN_TESTS_DIR/run-all.sh" --only test-fixture-pass2.sh 2>&1)"
if printf '%s\n' "$narrowed_out" | grep -q 'STALE ROSTER ROW'; then
  common_test_fail "stale-row narrowed-run guard: unexpectedly reported staleness for a suite excluded via --only: $narrowed_out"
else
  common_test_pass "stale-row narrowed-run guard: no stale-row report when the rostered suite is excluded via --only"
fi
rm -f "$GREEN_TESTS_DIR/known-failures.txt"

# ── Dimension 2: dangling specs/ path citations, repo-root-shaped fixture ──────────────────────
# A dedicated fixture nested as agent-system/extensions/core/scripts/tests/run-all.sh (mirroring
# the real repo layout exactly, unlike TESTS_DIR/GREEN_TESTS_DIR's shorter exts/core/... nesting)
# so RUN_ALL_REPO_ROOT resolves to this fixture's own root and specs/ citations can be tested in
# isolation from the real repository's specs/ tree.
PATH_REPO_ROOT="$WORKDIR/path_repo"
PATH_TESTS_DIR="$PATH_REPO_ROOT/agent-system/extensions/core/scripts/tests"
mkdir -p "$PATH_TESTS_DIR"
echo '{}' > "$PATH_REPO_ROOT/agent-system/extensions/core/manifest.json"
cp "$RUN_ALL_SRC" "$PATH_TESTS_DIR/run-all.sh"
chmod +x "$PATH_TESTS_DIR/run-all.sh"
PATH_RUNNER="$PATH_TESTS_DIR/run-all.sh"

cat > "$PATH_TESTS_DIR/test-fixture-pathpass.sh" << 'EOF'
#!/usr/bin/env bash
exit 0
EOF
cat > "$PATH_TESTS_DIR/test-fixture-pathfail.sh" << 'EOF'
#!/usr/bin/env bash
echo "deliberate fixture failure"
exit 1
EOF
cat > "$PATH_TESTS_DIR/test-fixture-pathother.sh" << 'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$PATH_TESTS_DIR/test-fixture-pathpass.sh" "$PATH_TESTS_DIR/test-fixture-pathfail.sh" "$PATH_TESTS_DIR/test-fixture-pathother.sh"

# An archived sibling exists for 900_archived_demo; 777_gone has no sibling at all; 800_live_demo
# resolves and must stay silent. The 900_archived_demo citation below ends its sentence with a
# "." immediately after the filename (no space) -- the trailing-punctuation trim case.
mkdir -p "$PATH_REPO_ROOT/specs/archive/900_archived_demo/reports"
echo "archived" > "$PATH_REPO_ROOT/specs/archive/900_archived_demo/reports/ledger.md"
mkdir -p "$PATH_REPO_ROOT/specs/800_live_demo/reports"
echo "live" > "$PATH_REPO_ROOT/specs/800_live_demo/reports/live.md"

cat > "$PATH_TESTS_DIR/known-failures.txt" << 'EOF'
test-fixture-pathpass.sh|real-defect|triage documented in specs/900_archived_demo/reports/ledger.md. Also see specs/777_gone/reports/x.md for the other citation, and specs/800_live_demo/reports/live.md which still resolves fine.|needs-owner
test-fixture-pathfail.sh|load-sensitive|known-failure citing specs/900_archived_demo/reports/ledger.md for triage|needs-owner
test-fixture-pathother.sh|real-defect|no specs path citation in this reason at all, just prose|needs-owner
EOF

path_full_out="$(bash "$PATH_RUNNER" 2>&1)"

dangling_count="$(printf '%s\n' "$path_full_out" | grep -c 'DANGLING ROSTER CITATION')"
if [ "$dangling_count" = "3" ]; then
  common_test_pass "path-dimension: exactly 3 dangling-citation lines (2 from pathpass, 1 from pathfail -- the resolving and no-token citations stay silent)"
else
  common_test_fail "path-dimension: expected 3 dangling-citation lines, got $dangling_count: $path_full_out"
fi
if printf '%s\n' "$path_full_out" | grep -qF "DANGLING ROSTER CITATION: test-fixture-pathpass.sh's reason cites 'specs/900_archived_demo/reports/ledger.md', which does not resolve -- an archived sibling exists at 'specs/archive/900_archived_demo/reports/ledger.md'"; then
  common_test_pass "path-dimension: non-resolving path with an existing archive sibling names the sibling (and the trailing '.' is trimmed from the cited token)"
else
  common_test_fail "path-dimension: expected the archive-sibling-named finding for pathpass's first citation: $path_full_out"
fi
if printf '%s\n' "$path_full_out" | grep -qF "DANGLING ROSTER CITATION: test-fixture-pathpass.sh's reason cites 'specs/777_gone/reports/x.md', which does not resolve (advisory only"; then
  common_test_pass "path-dimension: non-resolving path with no archive sibling is reported without a sibling suggestion"
else
  common_test_fail "path-dimension: expected the no-sibling finding for pathpass's second citation: $path_full_out"
fi
if printf '%s\n' "$path_full_out" | grep -qF 'specs/800_live_demo'; then
  common_test_fail "path-dimension: the resolving citation (specs/800_live_demo/...) unexpectedly appears in a DANGLING finding: $path_full_out"
else
  common_test_pass "path-dimension: a resolving citation stays silent"
fi
if printf '%s\n' "$path_full_out" | grep -qF "DANGLING ROSTER CITATION: test-fixture-pathfail.sh's reason cites 'specs/900_archived_demo/reports/ledger.md'"; then
  common_test_pass "path-dimension: a STILL-FAILING known-failure row's dangling citation is still flagged (the check is gated on RAN, not PASSED-only)"
else
  common_test_fail "path-dimension: expected pathfail's dangling citation to be flagged even though it is still failing: $path_full_out"
fi
if printf '%s\n' "$path_full_out" | grep -qF "test-fixture-pathother.sh's reason cites"; then
  common_test_fail "path-dimension: pathother's no-citation reason unexpectedly produced a DANGLING finding: $path_full_out"
else
  common_test_pass "path-dimension: a reason with no path-shaped token produces no dangling-citation finding"
fi
# NOTE: this fixture deliberately includes a genuinely-failing suite (pathfail), so the overall
# output DOES legitimately contain the pre-existing [FAIL] token from run-all.sh's own inline
# failure reporting -- that is unrelated to the new checks and expected. The new checks' own
# [FAIL]-token prohibition is instead asserted narrowly, against the STALE/DANGLING lines alone
# (the all-green stale-row case above already covers the whole-output case).
if printf '%s\n' "$path_full_out" | grep -E 'STALE ROSTER ROW|DANGLING ROSTER CITATION' | grep -qF '[FAIL]'; then
  common_test_fail "path-dimension: a STALE/DANGLING line unexpectedly contains the [FAIL] token: $path_full_out"
else
  common_test_pass "path-dimension: no STALE/DANGLING line contains the [FAIL] token"
fi

# ── Dimension 2 narrowed-run guard: excluding BOTH rostered suites via --only suppresses their
# dangling-citation reports entirely -- the same PASSED-vs-NOT-RUN discipline as Dimension 1,
# applied to RAN (not PASSED-only) since this is an AMENDMENT to the dispatch amending the
# original stale-row check with a second staleness dimension that is gated on whether the suite
# ran at all, not on whether it passed. ─────────────────────────────────────────────────────────
path_narrowed_out="$(bash "$PATH_RUNNER" --only test-fixture-pathother.sh 2>&1)"
if printf '%s\n' "$path_narrowed_out" | grep -qE 'pathpass|pathfail'; then
  common_test_fail "path-dimension narrowed-run guard: a narrowed-out suite's roster row unexpectedly produced output: $path_narrowed_out"
else
  common_test_pass "path-dimension narrowed-run guard: no stale-row or dangling-citation report for either suite excluded via --only"
fi

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="

[ "$FAILED" -eq 0 ] && exit 0 || exit 1

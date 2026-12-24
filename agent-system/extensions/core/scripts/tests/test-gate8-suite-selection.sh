#!/usr/bin/env bash
# test-gate8-suite-selection.sh - Regression suite for verify-deploy.sh's Gate 8 touched-paths
# narrowing (--gate8-touched / GATE8_TOUCHED): pins the narrowing itself, the full-sweep
# sentinel fallback, the absent-flag byte-identity guarantee, and the forced cache-ineligibility
# invariant (a narrowed run, pass or fail, must never become the basis for a --skip-unchanged
# cache write) -- the hazard D4 in the implementation plan closes. Also pins gate 8's side of
# the on-demand suite tier: an unnarrowed run passes no --only (run-all.sh applies its own
# roster), --include-slow is passed through, the tier line is relayed, a touched selection is
# passed whole, and the two refused flag combinations exit 2.
#
# Structural model: test-gate8-expected-new-distinction.sh's minimal hand-built fixture
# directory (no git worktree, no deploy-headless.sh -- gate8_run() only ever reads
# $TARGET/agent-system/extensions/core/scripts/{tests/run-all.sh,lib/suite-selection-lib.sh},
# specs/.gate-cache/, specs/.gate-lock, and the OPTIONAL $TARGET/.claude/scripts/task-lock.sh,
# which this fixture deliberately omits so Gate 8's own fail-open mutex path never contends for
# the real repository's specs/.gate-lock mutex), combined with test-gate-cache-equivalence.sh's
# STUBBED run-all.sh precedent: the stub swaps the expensive 195-suite payload for a
# near-instant, controllable pass/fail AND records every argument it received (particularly
# whether --only was passed and what it carried), so this suite can assert on gate8_run()'s own
# constructed invocation directly rather than inferring it from run-all.sh's real output.
#
# Root resolution via common_test_repo_root/common_test_ext_root (never a fixed-depth
# `cd ../../..` walk, which gate 29's root-resolution lint rejects).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || EXT_ROOT="$REPO_ROOT/agent-system/extensions"
CORE_DIR="$EXT_ROOT/core/scripts"
VERIFY_DEPLOY="$CORE_DIR/verify-deploy.sh"
SUITE_SELECTION_LIB_SRC="$CORE_DIR/lib/suite-selection-lib.sh"
VERIFICATION_SCOPE_LIB_SRC="$CORE_DIR/lib/verification-scope-lib.sh"

if [ ! -f "$VERIFY_DEPLOY" ]; then
  echo "ERROR: expected $VERIFY_DEPLOY" >&2
  exit 2
fi
if [ ! -f "$SUITE_SELECTION_LIB_SRC" ]; then
  echo "ERROR: expected $SUITE_SELECTION_LIB_SRC" >&2
  exit 2
fi
if [ ! -f "$VERIFICATION_SCOPE_LIB_SRC" ]; then
  echo "ERROR: expected $VERIFICATION_SCOPE_LIB_SRC" >&2
  exit 2
fi

PASSED=0
FAILED=0
common_test_workdir_init

# build_fixture <fixture_dir> -- a minimal Gate-8-reachable fixture: .claude/ exists (gate0's
# only requirement) but deliberately has no scripts/task-lock.sh (fail-open mutex path, same as
# test-gate8-expected-new-distinction.sh's own fixtures); agent-system/extensions/core/ exists
# with manifest.json, a COPY of the REAL verify-deploy.sh under test, the REAL
# suite-selection-lib.sh, and a STUBBED run-all.sh in scripts/tests/. The verify-deploy.sh copy
# is never itself executed (this fixture is always driven by $VERIFY_DEPLOY, the one real
# source-store binary) -- it exists purely so gate-cache-lib.sh's implementation-digest
# machinery (gate_cache_resolve_verify_deploy/gate_cache_extract_invoke_body) can find a copy of
# gate8_run()'s own function body UNDER THE FIXTURE to hash, which Case E's cache-write
# assertions require. The fixture is also a throwaway git repo (gate-cache-lib.sh's `@extensions`
# corpus resolution shells out to `git ls-files`), committed with explicit paths -- never a bare
# `-A`/`.` pathspec, matching this repo's own git-staging convention even for a scratch fixture.
build_fixture() {
  local fx="$1"
  mkdir -p "$fx/.claude/scripts"
  mkdir -p "$fx/agent-system/extensions/core/scripts/tests"
  mkdir -p "$fx/agent-system/extensions/core/scripts/lib"
  echo '{}' > "$fx/agent-system/extensions/core/manifest.json"
  cp "$SUITE_SELECTION_LIB_SRC" "$fx/agent-system/extensions/core/scripts/lib/suite-selection-lib.sh"
  cp "$VERIFICATION_SCOPE_LIB_SRC" "$fx/agent-system/extensions/core/scripts/lib/verification-scope-lib.sh"
  cp "$VERIFY_DEPLOY" "$fx/agent-system/extensions/core/scripts/verify-deploy.sh"
  cat > "$fx/agent-system/extensions/core/scripts/tests/run-all.sh" << 'STUBEOF'
#!/usr/bin/env bash
# STUB for test-gate8-suite-selection.sh -- NOT the real run-all.sh (see that file's own real
# copy for the genuine battery). Records every argument this invocation received to a marker
# file beside this script, so the test can inspect exactly what gate8_run() constructed
# (in particular whether --only was passed and what it carried), then reports a deterministic,
# near-instant pass/fail controlled by a force-fail marker -- swapping the expensive payload for
# a controllable one, mirroring test-gate-cache-equivalence.sh's stub precedent.
set -uo pipefail
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
printf '%s\n' "$@" > "$SELF_DIR/.stub-received-args"
# Records the RUN_ALL_SUITE_TIMEOUT_S this invocation inherited (or "UNSET" if gate8_run() left
# it unset), so the test can assert on the load-scaled inner per-suite bound directly rather than
# inferring it from stderr text.
printf '%s\n' "${RUN_ALL_SUITE_TIMEOUT_S:-UNSET}" > "$SELF_DIR/.stub-received-timeout-env"
# Optional: echo a caller-seeded line (the real run-all.sh's on-demand-tier line) so the test
# can assert gate8_run() relays it.
[ -f "$SELF_DIR/.stub-on-demand-line" ] && cat "$SELF_DIR/.stub-on-demand-line"
if [ -f "$SELF_DIR/.stub-force-fail" ]; then
  echo "[run-all] Failing suites (1):"
  echo "    stub-seeded-suite"
  echo "[run-all] 0 passed, 1 failed (0 expected, 1 NEW), 0 skipped, 1 total"
  exit 1
fi
echo "stub: all discovered suites passed (not real -- see test-gate8-suite-selection.sh)"
exit 0
STUBEOF
  chmod +x "$fx/agent-system/extensions/core/scripts/tests/run-all.sh"

  git -C "$fx" init -q
  git -C "$fx" add \
    .claude \
    agent-system/extensions/core/manifest.json \
    agent-system/extensions/core/scripts/lib/suite-selection-lib.sh \
    agent-system/extensions/core/scripts/lib/verification-scope-lib.sh \
    agent-system/extensions/core/scripts/verify-deploy.sh \
    agent-system/extensions/core/scripts/tests/run-all.sh
  git -C "$fx" -c user.email="test@test.local" -c user.name="gate8-suite-selection-test" \
    commit -q -m "fixture init"
}

# fixture_commit <fixture_dir> -- commits every currently-tracked-or-untracked file under the
# fixture's own agent-system/ and .claude/ trees, explicit paths only (never -A/.), so a later
# mutation (e.g. a placeholder suite file added after build_fixture) is reflected in the
# `@extensions` corpus's `git ls-files` resolution that Case E's cache-write assertions depend
# on.
fixture_commit() {
  local fx="$1"
  git -C "$fx" add agent-system .claude
  git -C "$fx" -c user.email="test@test.local" -c user.name="gate8-suite-selection-test" \
    commit -q -m "fixture update" --allow-empty
}

# fixture_tests_dir <fixture_dir> -- the fixture's own scripts/tests/ directory, where the
# stub, its .stub-received-args marker, and real-basename suite placeholder files all live.
fixture_tests_dir() {
  echo "$1/agent-system/extensions/core/scripts/tests"
}

# stub_args <fixture_dir> -- echoes the stub's recorded argv from its last invocation, one
# argument per line (empty if the stub was never invoked).
stub_args() {
  local td
  td="$(fixture_tests_dir "$1")"
  [ -f "$td/.stub-received-args" ] && cat "$td/.stub-received-args"
}

# stub_only_value <fixture_dir> -- echoes the value immediately following a "--only" line in
# the stub's recorded argv, or nothing if --only was not passed.
stub_only_value() {
  stub_args "$1" | awk '/^--only$/ { getline; print; exit }'
}

# declare_project_gate <fixture_dir> <name> <command> <input_corpus_csv> [accepts_paths]
# Writes a <fixture_dir>/.claude-extensions.json declaring exactly one
# verification_scope.project_gates entry -- the same declaration point
# verification-scope-lib.sh's own header documents, consulted via this script's own
# verification_scope_classify_by_project_gates / verification_scope_project_gates.
declare_project_gate() {
  local fx="$1" name="$2" cmd="$3" corpus_csv="$4" accepts_paths="${5:-false}"
  local corpus_json
  corpus_json="$(printf '%s' "$corpus_csv" | awk -F, '{for (i=1;i<=NF;i++) printf "%s\"%s\"", (i>1?",":""), $i}')"
  cat > "$fx/.claude-extensions.json" << EOF
{
  "verification_scope": {
    "project_gates": [
      {
        "name": "${name}",
        "command": "${cmd}",
        "input_corpus": [${corpus_json}],
        "accepts_paths": ${accepts_paths}
      }
    ]
  }
}
EOF
}

run_gate8() {
  # Usage: run_gate8 <fixture_dir> [extra verify-deploy.sh args...]
  # Deliberately never passes --skip-slow -- that would defer gate 8 entirely. --only-gate 8
  # alone keeps every other gate from running.
  local fx="$1"; shift
  bash "$VERIFY_DEPLOY" --only-gate 8 "$@" "$fx" 2>&1
}

cache_file() {
  echo "$1/specs/.gate-cache/gate8.json"
}

# stub_timeout_env <fixture_dir> -- echoes the stub's recorded RUN_ALL_SUITE_TIMEOUT_S from its
# last invocation ("UNSET" if gate8_run() left it unset, i.e. a caller-set override was not in
# play and the scaling block itself did not run -- never possible once Decision 3's scaling
# block is in place, since it always sets one unless a caller already did).
stub_timeout_env() {
  local td
  td="$(fixture_tests_dir "$1")"
  [ -f "$td/.stub-received-timeout-env" ] && cat "$td/.stub-received-timeout-env"
}

# =====================================================================
# Case A (absent flag): no --gate8-touched at all. Gate 8 must reach the stub with no --only
# argument and emit today's exact unnarrowed pass string, byte-identical to a pre-narrowing run.
# =====================================================================
FX_A="$WORKDIR/case-a"
build_fixture "$FX_A"

case_a_out="$(run_gate8 "$FX_A")"
case_a_rc=$?
if [ "$case_a_rc" -eq 0 ]; then
  common_test_pass "case A (absent flag): exit 0"
else
  common_test_fail "case A (absent flag): expected exit 0, got $case_a_rc" "$case_a_out"
fi
if printf '%s\n' "$case_a_out" | grep -qF '[PASS] run-all.sh: all discovered suites passed'; then
  common_test_pass "case A (absent flag): emits today's exact unnarrowed pass string"
else
  common_test_fail "case A (absent flag): expected the exact unnarrowed pass string" "$case_a_out"
fi
if printf '%s\n' "$(stub_args "$FX_A")" | grep -qF -- '--only'; then
  common_test_fail "case A (absent flag): stub unexpectedly received --only" "$(stub_args "$FX_A")"
else
  common_test_pass "case A (absent flag): stub received no --only argument (byte-identical invocation)"
fi

# =====================================================================
# Case B (mappable single path): a touched path whose basename pairs with a real suite file in
# the fixture. Gate 8 must narrow to exactly that suite and say so in its pass message.
# =====================================================================
FX_B="$WORKDIR/case-b"
build_fixture "$FX_B"
touch "$(fixture_tests_dir "$FX_B")/test-foo.sh"

case_b_out="$(run_gate8 "$FX_B" --gate8-touched foo.sh)"
case_b_rc=$?
if [ "$case_b_rc" -eq 0 ]; then
  common_test_pass "case B (mappable single path): exit 0"
else
  common_test_fail "case B (mappable single path): expected exit 0, got $case_b_rc" "$case_b_out"
fi
if printf '%s\n' "$case_b_out" | grep -qF '[PASS] run-all.sh: 1 selected suite(s) passed (narrowed by --gate8-touched -- NOT a full-battery pass)'; then
  common_test_pass "case B (mappable single path): narrowed pass message names the count and the narrowing"
else
  common_test_fail "case B (mappable single path): expected the narrowed pass message" "$case_b_out"
fi
if [ "$(stub_only_value "$FX_B")" = "test-foo.sh" ]; then
  common_test_pass "case B (mappable single path): --only carries exactly the selector's own output (test-foo.sh)"
else
  common_test_fail "case B (mappable single path): expected --only test-foo.sh" "stub argv: $(stub_args "$FX_B")"
fi

# =====================================================================
# Case C (multi-path union): two touched paths whose basenames each pair with their own real
# suite file. The union must resolve and be accepted end-to-end by the stub (standing in for
# run-all.sh's own --only basename validation) -- the smoke test guarding against a
# discovery-rule divergence between suite-selection-lib.sh and run-all.sh.
# =====================================================================
FX_C="$WORKDIR/case-c"
build_fixture "$FX_C"
touch "$(fixture_tests_dir "$FX_C")/test-foo.sh" "$(fixture_tests_dir "$FX_C")/test-bar.sh"

case_c_out="$(run_gate8 "$FX_C" --gate8-touched foo.sh,bar.sh)"
case_c_rc=$?
if [ "$case_c_rc" -eq 0 ]; then
  common_test_pass "case C (multi-path union): exit 0"
else
  common_test_fail "case C (multi-path union): expected exit 0, got $case_c_rc" "$case_c_out"
fi
if printf '%s\n' "$case_c_out" | grep -qF '[PASS] run-all.sh: 2 selected suite(s) passed (narrowed by --gate8-touched -- NOT a full-battery pass)'; then
  common_test_pass "case C (multi-path union): narrowed pass message names the union count (2)"
else
  common_test_fail "case C (multi-path union): expected a 2-suite narrowed pass message" "$case_c_out"
fi
case_c_only="$(stub_only_value "$FX_C")"
if [ "$case_c_only" = "test-bar.sh,test-foo.sh" ] || [ "$case_c_only" = "test-foo.sh,test-bar.sh" ]; then
  common_test_pass "case C (multi-path union): --only carries both resolved suites"
else
  common_test_fail "case C (multi-path union): expected --only to carry both test-foo.sh and test-bar.sh" "stub argv: $(stub_args "$FX_C")"
fi

# =====================================================================
# Case D (unmappable path): a touched path with no covering suite. Gate 8 must fall back to the
# full-sweep sentinel -- the stub receives no --only argument at all, never a zero-suite --only.
# =====================================================================
FX_D="$WORKDIR/case-d"
build_fixture "$FX_D"

case_d_out="$(run_gate8 "$FX_D" --gate8-touched this-path-has-no-covering-suite-xyz.sh)"
case_d_rc=$?
if [ "$case_d_rc" -eq 0 ]; then
  common_test_pass "case D (unmappable path): exit 0"
else
  common_test_fail "case D (unmappable path): expected exit 0, got $case_d_rc" "$case_d_out"
fi
if printf '%s\n' "$case_d_out" | grep -q 'Note:.*full-sweep sentinel'; then
  common_test_pass "case D (unmappable path): emits the sentinel-fallback Note: line"
else
  common_test_fail "case D (unmappable path): expected a sentinel-fallback Note: line" "$case_d_out"
fi
if printf '%s\n' "$case_d_out" | grep -qF '[PASS] run-all.sh: all discovered suites passed'; then
  common_test_pass "case D (unmappable path): falls back to the full, unnarrowed pass string"
else
  common_test_fail "case D (unmappable path): expected the unnarrowed pass string on sentinel fallback" "$case_d_out"
fi
if printf '%s\n' "$(stub_args "$FX_D")" | grep -qF -- '--only'; then
  common_test_fail "case D (unmappable path): stub unexpectedly received --only (never a zero-suite --only)" "$(stub_args "$FX_D")"
else
  common_test_pass "case D (unmappable path): stub received no --only argument on sentinel fallback"
fi

# =====================================================================
# Case E (forced cache-ineligibility): under --skip-unchanged, a clean NARROWED run must leave
# no gate8 cache entry (invalidated, never written), while a clean UNNARROWED run on the exact
# same fixture still writes one -- the D4 invariant this phase exists to close.
# =====================================================================
FX_E="$WORKDIR/case-e"
build_fixture "$FX_E"
touch "$(fixture_tests_dir "$FX_E")/test-foo.sh"
fixture_commit "$FX_E"
CACHE_E="$(cache_file "$FX_E")"

if [ -f "$CACHE_E" ]; then
  common_test_fail "case E (forced cache-ineligibility): precondition violated -- cache entry already present before any run" "$CACHE_E"
else
  common_test_pass "case E (forced cache-ineligibility): precondition -- no pre-existing cache entry"
fi

case_e_narrowed_out="$(bash "$VERIFY_DEPLOY" --skip-unchanged --only-gate 8 --gate8-touched foo.sh "$FX_E" 2>&1)"
case_e_narrowed_rc=$?
if [ "$case_e_narrowed_rc" -eq 0 ] && printf '%s\n' "$case_e_narrowed_out" | grep -qF '[PASS] run-all.sh: 1 selected suite(s) passed'; then
  common_test_pass "case E (forced cache-ineligibility): narrowed run is a clean, narrowed pass"
else
  common_test_fail "case E (forced cache-ineligibility): expected a clean narrowed pass" "$case_e_narrowed_out"
fi
if [ -f "$CACHE_E" ]; then
  common_test_fail "case E (forced cache-ineligibility): a clean NARROWED pass wrote a cache entry (must never happen)" "$(cat "$CACHE_E" 2>/dev/null)"
else
  common_test_pass "case E (forced cache-ineligibility): a clean narrowed pass leaves NO cache entry"
fi

case_e_unnarrowed_out="$(bash "$VERIFY_DEPLOY" --skip-unchanged --only-gate 8 "$FX_E" 2>&1)"
case_e_unnarrowed_rc=$?
if [ "$case_e_unnarrowed_rc" -eq 0 ] && printf '%s\n' "$case_e_unnarrowed_out" | grep -qF '[PASS] run-all.sh: all discovered suites passed'; then
  common_test_pass "case E (forced cache-ineligibility): unnarrowed run on the same fixture is a clean, unnarrowed pass"
else
  common_test_fail "case E (forced cache-ineligibility): expected a clean unnarrowed pass" "$case_e_unnarrowed_out"
fi
if [ -f "$CACHE_E" ]; then
  common_test_pass "case E (forced cache-ineligibility): the unnarrowed pass DOES write a cache entry (generic --skip-unchanged behavior, untouched by this phase)"
else
  common_test_fail "case E (forced cache-ineligibility): expected the unnarrowed pass to write a cache entry" "(no entry present)"
fi

# =====================================================================
# Case F (argument validation): a missing/empty --gate8-touched value must exit 2 with the named
# error, and emit a FINDING gate0 line under --findings -- mirroring --only-gate's own
# invalid-argument posture.
# =====================================================================
FX_F="$WORKDIR/case-f"
build_fixture "$FX_F"

# Deliberately --gate8-touched as the LAST argument (no value at all, no TARGET) -- this must
# exit 2 at argument-parsing time, before TARGET is even consulted, exercising the "truly
# missing" branch ([ $# -lt 2 ]) rather than the "present but empty" branch ([ -z "$2" ]).
case_f_out="$(bash "$VERIFY_DEPLOY" --gate8-touched 2>&1)"
case_f_rc=$?
if [ "$case_f_rc" -eq 2 ]; then
  common_test_pass "case F (argument validation): missing value exits 2"
else
  common_test_fail "case F (argument validation): expected exit 2, got $case_f_rc" "$case_f_out"
fi
if printf '%s\n' "$case_f_out" | grep -qF 'ERROR: --gate8-touched requires PATH'; then
  common_test_pass "case F (argument validation): emits the named --gate8-touched error"
else
  common_test_fail "case F (argument validation): expected the named --gate8-touched error" "$case_f_out"
fi

case_f_findings="$(bash "$VERIFY_DEPLOY" --findings --gate8-touched 2>&1)"
if printf '%s\n' "$case_f_findings" | grep -qF 'FINDING gate0 verify-deploy could not run: --gate8-touched requires PATH'; then
  common_test_pass "case F (argument validation): emits a FINDING gate0 line under --findings"
else
  common_test_fail "case F (argument validation): expected a FINDING gate0 line under --findings" "$case_f_findings"
fi

# Non-vacuousness: an explicitly EMPTY value (present but "") must also trip the error, via the
# sibling branch ([ -z "$2" ]) rather than the "truly missing" one above.
case_f_empty_out="$(bash "$VERIFY_DEPLOY" --gate8-touched "" "$FX_F" 2>&1)"
case_f_empty_rc=$?
if [ "$case_f_empty_rc" -eq 2 ] && printf '%s\n' "$case_f_empty_out" | grep -qF 'ERROR: --gate8-touched requires PATH'; then
  common_test_pass "case F (argument validation): an explicitly empty value also exits 2 with the named error"
else
  common_test_fail "case F (argument validation): expected exit 2 with the named error for an explicitly empty value" "$case_f_empty_out"
fi

# =====================================================================
# Case G (mixed mapped+unmapped path, fail-safe regression): suite_selection_select's
# aggregation is now compositional (returns the sentinel ALONGSIDE real suites for a mixed set,
# never the sentinel alone -- see lib/suite-selection-lib.sh's PUBLIC API header). Gate 8's own
# fail-safe must still fall back to the full, unnarrowed battery whenever the resolved set
# CONTAINS the sentinel at all, exactly as it does for an all-unmappable set in Case D above --
# never silently narrow to just the mapped path's suite while leaving the unmapped path's own
# coverage unresolved. This is the exact hazard the implementation plan's Risk table names for
# this phase's edit.
#
# A BYSTANDER suite (test-bystander.sh, never named in --gate8-touched) sits alongside the
# mapped test-foo.sh. Gate 8 has no suite filter of its own: an unnarrowed run passes no --only
# at all and leaves discovery to run-all.sh, so the fallback is proven by the ABSENCE of --only
# in the stub's argv -- a --only carrying test-foo.sh alone would be the incorrect narrowing.
# =====================================================================
FX_G="$WORKDIR/case-g"
build_fixture "$FX_G"
touch "$(fixture_tests_dir "$FX_G")/test-foo.sh" "$(fixture_tests_dir "$FX_G")/test-bystander.sh"

case_g_out="$(run_gate8 "$FX_G" --gate8-touched foo.sh,this-path-has-no-covering-suite-xyz.sh)"
case_g_rc=$?
if [ "$case_g_rc" -eq 0 ]; then
  common_test_pass "case G (mixed mapped+unmapped path): exit 0"
else
  common_test_fail "case G (mixed mapped+unmapped path): expected exit 0, got $case_g_rc" "$case_g_out"
fi
if printf '%s\n' "$case_g_out" | grep -q 'Note:.*full-sweep sentinel'; then
  common_test_pass "case G (mixed mapped+unmapped path): emits the sentinel-fallback Note: line"
else
  common_test_fail "case G (mixed mapped+unmapped path): expected a sentinel-fallback Note: line" "$case_g_out"
fi
if printf '%s\n' "$case_g_out" | grep -qF '[PASS] run-all.sh: all discovered suites passed'; then
  common_test_pass "case G (mixed mapped+unmapped path): falls back to the full, unnarrowed battery (never narrows to only the mapped path's suite)"
else
  common_test_fail "case G (mixed mapped+unmapped path): expected the unnarrowed pass string on mixed-set fallback" "$case_g_out"
fi
if ! printf '%s\n' "$(stub_args "$FX_G")" | grep -qxF -- '--only'; then
  common_test_pass "case G (mixed mapped+unmapped path): stub received no --only argument -- discovery was left whole to run-all.sh, never narrowed to the mapped path's suite"
else
  common_test_fail "case G (mixed mapped+unmapped path): expected no --only on the mixed-set fallback" "stub argv: $(stub_args "$FX_G")"
fi

# =====================================================================
# Case H (project-gate suppression): a mapped path (foo.sh -> test-foo.sh) plus an otherwise-
# unmappable path (nix/flake.nix) whose declared verification_scope.project_gates entry covers
# it via input_corpus. Gate 8 must suppress the full-sweep sentinel (never falling back), narrow
# to the mapped suite alone, emit a Note naming the covering gate, and actually invoke the gate
# command -- the project-gate-awareness landing target this phase pins.
# =====================================================================
FX_H="$WORKDIR/case-h"
build_fixture "$FX_H"
touch "$(fixture_tests_dir "$FX_H")/test-foo.sh"
declare_project_gate "$FX_H" "nix-check" "touch nix-gate-ran.marker" "nix/"

case_h_out="$(run_gate8 "$FX_H" --gate8-touched foo.sh,nix/flake.nix)"
case_h_rc=$?
if [ "$case_h_rc" -eq 0 ]; then
  common_test_pass "case H (project-gate suppression): exit 0"
else
  common_test_fail "case H (project-gate suppression): expected exit 0, got $case_h_rc" "$case_h_out"
fi
if printf '%s\n' "$case_h_out" | grep -qF -- '--gate8-touched full-sweep sentinel suppressed'; then
  common_test_pass "case H (project-gate suppression): emits the suppression Note, distinct from the sentinel-fallback Note"
else
  common_test_fail "case H (project-gate suppression): expected a project-gate suppression Note" "$case_h_out"
fi
if printf '%s\n' "$case_h_out" | grep -qF 'nix-check'; then
  common_test_pass "case H (project-gate suppression): Note names the covering gate (nix-check)"
else
  common_test_fail "case H (project-gate suppression): expected the covering gate's name in the output" "$case_h_out"
fi
if printf '%s\n' "$case_h_out" | grep -qF '[PASS] run-all.sh: 1 selected suite(s) passed (narrowed by --gate8-touched -- NOT a full-battery pass)'; then
  common_test_pass "case H (project-gate suppression): narrows to exactly the mapped suite (never falls back)"
else
  common_test_fail "case H (project-gate suppression): expected a 1-suite narrowed pass message" "$case_h_out"
fi
if [ "$(stub_only_value "$FX_H")" = "test-foo.sh" ]; then
  common_test_pass "case H (project-gate suppression): stub's --only carries exactly the mapped path's own suite (test-foo.sh), never full discovery"
else
  common_test_fail "case H (project-gate suppression): expected --only test-foo.sh" "stub argv: $(stub_args "$FX_H")"
fi
if [ -f "$FX_H/nix-gate-ran.marker" ]; then
  common_test_pass "case H (project-gate suppression): the declared gate command actually ran"
else
  common_test_fail "case H (project-gate suppression): expected the declared gate command's marker file" "(not found: $FX_H/nix-gate-ran.marker)"
fi

# =====================================================================
# Case I (project-gate failure folds into Gate 8): identical to Case H's coverage shape, but the
# declared gate's command exits non-zero. Gate 8 must fail (non-zero exit), never silently
# discard the gate's own failure.
# =====================================================================
FX_I="$WORKDIR/case-i"
build_fixture "$FX_I"
touch "$(fixture_tests_dir "$FX_I")/test-foo.sh"
declare_project_gate "$FX_I" "nix-check" "false" "nix/"

case_i_out="$(run_gate8 "$FX_I" --gate8-touched foo.sh,nix/flake.nix)"
case_i_rc=$?
if [ "$case_i_rc" -ne 0 ]; then
  common_test_pass "case I (project-gate failure): a failing declared gate fails Gate 8 (exit $case_i_rc, not 0)"
else
  common_test_fail "case I (project-gate failure): expected a non-zero exit when the declared gate fails" "$case_i_out"
fi
if printf '%s\n' "$case_i_out" | grep -qF '[FAIL]'; then
  common_test_pass "case I (project-gate failure): emits a [FAIL] line"
else
  common_test_fail "case I (project-gate failure): expected a [FAIL] line" "$case_i_out"
fi

# =====================================================================
# Case J (mixed remainder, all-or-nothing): a project-gate-covered unmapped path AND a genuinely
# uncovered unmapped path in the same touched set. Suppression must NOT fire -- the sentinel
# contribution is all-or-nothing on the whole unmapped remainder, mirroring Case G's own
# mixed-mapped+unmapped fail-safe. The declared gate must never run in this case either, since
# the remainder it would otherwise cover is not exclusively its own.
# =====================================================================
FX_J="$WORKDIR/case-j"
build_fixture "$FX_J"
touch "$(fixture_tests_dir "$FX_J")/test-bystander.sh"
declare_project_gate "$FX_J" "nix-check" "touch nix-gate-ran.marker" "nix/"

case_j_out="$(run_gate8 "$FX_J" --gate8-touched nix/flake.nix,this-path-has-no-covering-suite-xyz.sh)"
case_j_rc=$?
if [ "$case_j_rc" -eq 0 ]; then
  common_test_pass "case J (mixed remainder, all-or-nothing): exit 0"
else
  common_test_fail "case J (mixed remainder, all-or-nothing): expected exit 0, got $case_j_rc" "$case_j_out"
fi
if printf '%s\n' "$case_j_out" | grep -q 'Note:.*full-sweep sentinel'; then
  common_test_pass "case J (mixed remainder, all-or-nothing): falls back to the sentinel-fallback Note (never the project-gate suppression Note)"
else
  common_test_fail "case J (mixed remainder, all-or-nothing): expected the sentinel-fallback Note" "$case_j_out"
fi
if printf '%s\n' "$case_j_out" | grep -qF '[PASS] run-all.sh: all discovered suites passed'; then
  common_test_pass "case J (mixed remainder, all-or-nothing): falls back to the full, unnarrowed battery"
else
  common_test_fail "case J (mixed remainder, all-or-nothing): expected the unnarrowed pass string" "$case_j_out"
fi
if [ -f "$FX_J/nix-gate-ran.marker" ]; then
  common_test_fail "case J (mixed remainder, all-or-nothing): the declared gate must never run when the remainder is not exclusively its own" "(unexpectedly found: $FX_J/nix-gate-ran.marker)"
else
  common_test_pass "case J (mixed remainder, all-or-nothing): the declared gate did not run"
fi

# =====================================================================
# Case K (unnarrowed default, on-demand tier): gate 8 passes no --only and no --include-slow,
# passes --override-batch-gate-deferral (this script's own entry guard has already ruled on
# deferral), and relays the tier line the stub prints, once, with the same count and flag.
# =====================================================================
FX_K="$WORKDIR/case-k"
build_fixture "$FX_K"
ON_DEMAND_TEXT="3 suite(s) not run (tests/suite-on-demand.data); pass --include-slow to run them."
printf '[run-all] On-demand tier: %s\n' "$ON_DEMAND_TEXT" > "$(fixture_tests_dir "$FX_K")/.stub-on-demand-line"

case_k_out="$(run_gate8 "$FX_K")"
case_k_rc=$?
case_k_args="$(stub_args "$FX_K")"
if [ "$case_k_rc" -eq 0 ] \
   && ! printf '%s\n' "$case_k_args" | grep -qxF -- '--only' \
   && ! printf '%s\n' "$case_k_args" | grep -qxF -- '--include-slow' \
   && printf '%s\n' "$case_k_args" | grep -qxF -- '--override-batch-gate-deferral'; then
  common_test_pass "case K (unnarrowed default): stub received no --only and no --include-slow, and did receive --override-batch-gate-deferral"
else
  common_test_fail "case K (unnarrowed default): unexpected stub argv (rc=$case_k_rc)" "$case_k_args"
fi
case_k_relayed="$(printf '%s\n' "$case_k_out" | grep -cxF "  [ON-DEMAND] gate8: $ON_DEMAND_TEXT")"
if [ "$case_k_relayed" -eq 1 ]; then
  common_test_pass "case K (unnarrowed default): gate 8 relays the on-demand tier line once, with the same count and flag"
else
  common_test_fail "case K (unnarrowed default): expected exactly one relayed [ON-DEMAND] line, got $case_k_relayed" "$case_k_out"
fi

# =====================================================================
# Case L (--include-slow): the flag reaches the stub, still with no --only.
# =====================================================================
FX_L="$WORKDIR/case-l"
build_fixture "$FX_L"
case_l_out="$(run_gate8 "$FX_L" --include-slow)"
case_l_rc=$?
case_l_args="$(stub_args "$FX_L")"
if [ "$case_l_rc" -eq 0 ] \
   && printf '%s\n' "$case_l_args" | grep -qxF -- '--include-slow' \
   && ! printf '%s\n' "$case_l_args" | grep -qxF -- '--only' \
   && ! printf '%s\n' "$case_l_out" | grep -qF '[ON-DEMAND]'; then
  common_test_pass "case L (--include-slow): the flag reaches run-all.sh, with no --only and no relayed tier line"
else
  common_test_fail "case L (--include-slow): unexpected stub argv or output (rc=$case_l_rc)" "argv: $case_l_args
out: $case_l_out"
fi

# =====================================================================
# Case M (touched selection containing an on-demand suite): test-foo.sh is rostered in the
# fixture's own tests/suite-on-demand.data, and a --gate8-touched path maps to it. --only must
# carry it: gate 8 passes the selection whole and never consults the roster.
# =====================================================================
FX_M="$WORKDIR/case-m"
build_fixture "$FX_M"
touch "$(fixture_tests_dir "$FX_M")/test-foo.sh"
printf 'test-foo.sh\tkeep\tfixture\n' > "$(fixture_tests_dir "$FX_M")/suite-on-demand.data"
case_m_out="$(run_gate8 "$FX_M" --gate8-touched foo.sh)"
case_m_rc=$?
case_m_only="$(stub_only_value "$FX_M")"
if [ "$case_m_rc" -eq 0 ] && [ "$case_m_only" = "test-foo.sh" ] \
   && printf '%s\n' "$case_m_out" | grep -qF '1 selected suite(s) passed (narrowed by --gate8-touched'; then
  common_test_pass "case M (touched on-demand suite): --only carries the rostered suite the touched path maps to"
else
  common_test_fail "case M (touched on-demand suite): expected --only test-foo.sh (rc=$case_m_rc, --only='$case_m_only')" "$case_m_out"
fi

# =====================================================================
# Cases N and O (refused combinations): --include-slow with --skip-slow, and --include-slow with
# --skip-unchanged, each exit 2 with a message naming both flags, before any gate runs.
# =====================================================================
FX_N="$WORKDIR/case-n"
build_fixture "$FX_N"
case_n_out="$(run_gate8 "$FX_N" --include-slow --skip-slow)"
case_n_rc=$?
if [ "$case_n_rc" -eq 2 ] \
   && printf '%s\n' "$case_n_out" | grep -q 'ERROR: --include-slow and --skip-slow contradict' \
   && [ -z "$(stub_args "$FX_N")" ]; then
  common_test_pass "case N (--include-slow --skip-slow): exits 2 with a named error and runs nothing"
else
  common_test_fail "case N (--include-slow --skip-slow): expected exit 2 and a named error (rc=$case_n_rc)" "$case_n_out"
fi
case_o_out="$(run_gate8 "$FX_N" --skip-unchanged --include-slow)"
case_o_rc=$?
if [ "$case_o_rc" -eq 2 ] \
   && printf '%s\n' "$case_o_out" | grep -q 'ERROR: --include-slow cannot be combined with --skip-unchanged' \
   && [ -z "$(stub_args "$FX_N")" ]; then
  common_test_pass "case O (--include-slow --skip-unchanged): exits 2 with a named error and runs nothing"
else
  common_test_fail "case O (--include-slow --skip-unchanged): expected exit 2 and a named error (rc=$case_o_rc)" "$case_o_out"
fi


# =====================================================================
# Case P (load-scaled inner per-suite bound): GATE8_LOADAVG_OVERRIDE (the Gate-8-specific static
# override hook for _gate8_load_1min(), distinct from the generalized per-gate
# GREG_LOADAVG_OVERRIDE test-gate-contention-tagging.sh uses) drives GATE8_ENTRY_LOAD. Under
# seeded high load (6.0, 3x the 2.0 default GATE8_CONTENTION_LOAD_THRESHOLD -- exactly the CAP
# factor) RUN_ALL_SUITE_TIMEOUT_S must reach the stub scaled to 1800 (600 * min(3, ceil(6.0/2.0)));
# under seeded low load (0.1, well under threshold) it must reach the stub unscaled at 600; and a
# caller-set RUN_ALL_SUITE_TIMEOUT_S is honored verbatim as an explicit override in both cases.
# =====================================================================
FX_P1="$WORKDIR/case-p1"
build_fixture "$FX_P1"
case_p1_out="$(GATE8_LOADAVG_OVERRIDE=6.0 run_gate8 "$FX_P1")"
case_p1_rc=$?
case_p1_env="$(stub_timeout_env "$FX_P1")"
if [ "$case_p1_rc" -eq 0 ] && [ "$case_p1_env" = "1800" ] \
   && printf '%s\n' "$case_p1_out" | grep -qF '[LOAD-SCALED] gate8: RUN_ALL_SUITE_TIMEOUT_S=1800s'; then
  common_test_pass "case P1 (high seeded load 6.0): RUN_ALL_SUITE_TIMEOUT_S scales to 1800s (factor 3, the CAP) and is named on stderr"
else
  common_test_fail "case P1 (high seeded load 6.0): expected RUN_ALL_SUITE_TIMEOUT_S=1800 reaching the stub (rc=$case_p1_rc, env='$case_p1_env')" "$case_p1_out"
fi

FX_P2="$WORKDIR/case-p2"
build_fixture "$FX_P2"
case_p2_out="$(GATE8_LOADAVG_OVERRIDE=0.1 run_gate8 "$FX_P2")"
case_p2_rc=$?
case_p2_env="$(stub_timeout_env "$FX_P2")"
if [ "$case_p2_rc" -eq 0 ] && [ "$case_p2_env" = "600" ] \
   && printf '%s\n' "$case_p2_out" | grep -qF '[LOAD-SCALED] gate8: RUN_ALL_SUITE_TIMEOUT_S=600s'; then
  common_test_pass "case P2 (low seeded load 0.1): RUN_ALL_SUITE_TIMEOUT_S stays at the unscaled 600s default"
else
  common_test_fail "case P2 (low seeded load 0.1): expected RUN_ALL_SUITE_TIMEOUT_S=600 reaching the stub (rc=$case_p2_rc, env='$case_p2_env')" "$case_p2_out"
fi

FX_P3="$WORKDIR/case-p3"
build_fixture "$FX_P3"
case_p3_out="$(RUN_ALL_SUITE_TIMEOUT_S=42 GATE8_LOADAVG_OVERRIDE=6.0 run_gate8 "$FX_P3")"
case_p3_rc=$?
case_p3_env="$(stub_timeout_env "$FX_P3")"
if [ "$case_p3_rc" -eq 0 ] && [ "$case_p3_env" = "42" ] \
   && printf '%s\n' "$case_p3_out" | grep -qF '[LOAD-SCALED] gate8: RUN_ALL_SUITE_TIMEOUT_S=42s (caller override'; then
  common_test_pass "case P3 (caller override under high seeded load): a pre-set RUN_ALL_SUITE_TIMEOUT_S wins unconditionally and is never scaled"
else
  common_test_fail "case P3 (caller override under high seeded load): expected the caller's RUN_ALL_SUITE_TIMEOUT_S=42 to pass through unscaled (rc=$case_p3_rc, env='$case_p3_env')" "$case_p3_out"
fi

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="

[ "$FAILED" -eq 0 ] && exit 0 || exit 1

#!/usr/bin/env bash
# test-verify-touched.sh - Fixture-driven regression suite for scripts/verify-touched.sh (the
# touched-path entry point), scripts/lib/suite-resolver-lib.sh (the resolver interface), and
# scripts/lib/unmapped-fallback-lib.sh (the classified fallback) composed together through the
# one real entry point a caller actually runs.
#
# STRUCTURAL MODEL: test-gate8-suite-selection.sh's STUBBED-run-all.sh precedent (record every
# argument a real invocation received to a marker file beside the stub, so this suite asserts on
# verify-touched.sh's own CONSTRUCTED invocation directly rather than inferring it from a real,
# ~200-suite battery's output) combined with test-derived-artifact-probe-lib.sh's throwaway
# fixture-directory style. A self-contained sandbox mirrors the deployed layout
# ($SANDBOX/.claude/scripts/{verify-touched.sh,lib/*.sh,tests/{run-all.sh,test-*.sh,*.data}})
# built from REAL copies of the four subject files under test -- never the source store itself,
# and never the real ~200-suite corpus, which would make every case here pay minutes instead of
# milliseconds for no additional coverage (run-all.sh's OWN suite-discovery/scheduling/--class
# token-validation behaviour is already covered by test-run-all-selection.sh and
# test-gate8-suite-selection.sh; this suite's job is verify-touched.sh's OWN resolve/classify/
# invoke/report logic, which the stub exposes directly).
#
# Explicit deployed/source-store subject resolution, "deploy-tree-first" mode (see lib/common.sh
# for the resolver and declarer this uses): the main subject file is resolved once, then copied
# into the sandbox along with its three library dependencies; the sandbox copy is what every
# case actually executes.
#
# Non-vacuousness: every positive assertion below is paired with a contrasting case that would
# fail it if the underlying mechanism were broken -- a narrowed run's recorded args are checked
# for the PRESENCE of "--only", a full-sweep run's recorded args are checked for the ABSENCE of
# "--only" (Case G contrasts directly with Case D); a conforming declared backend is accepted
# (Case I) where a malformed one is refused (Case H), so the conformance gate is shown to do
# real work, not merely always refuse; a stub forced to report a suite failure (Case J) flips
# verify-touched.sh's own exit code and verdict wording, contrasting with every PASS case.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

VERIFY_TOUCHED_SRC="$(common_test_resolve_subject "verify-touched.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/verify-touched.sh" \
  "$SCRIPT_DIR/../verify-touched.sh")" || exit 2
common_test_declare_subject "$VERIFY_TOUCHED_SRC"
SUBJECT_SCRIPTS_DIR="$(cd "$(dirname "$VERIFY_TOUCHED_SRC")" && pwd)"

REQUIRED_LIB_SCRIPTS=(
  "verification-scope-lib.sh"
  "suite-selection-lib.sh"
  "suite-resolver-lib.sh"
  "unmapped-fallback-lib.sh"
)
for _vt_req in "${REQUIRED_LIB_SCRIPTS[@]}"; do
  if [ ! -f "${SUBJECT_SCRIPTS_DIR}/lib/${_vt_req}" ]; then
    echo "ERROR: expected ${SUBJECT_SCRIPTS_DIR}/lib/${_vt_req}" >&2
    exit 2
  fi
done
unset _vt_req

PASSED=0
FAILED=0
common_test_workdir_init

SANDBOX="$WORKDIR/sandbox"
TASKDIR="$WORKDIR/taskdir"
mkdir -p "$SANDBOX/.claude/scripts/lib" "$SANDBOX/.claude/scripts/tests" "$TASKDIR"

cp "$VERIFY_TOUCHED_SRC" "$SANDBOX/.claude/scripts/verify-touched.sh"
for _vt_req in "${REQUIRED_LIB_SCRIPTS[@]}"; do
  cp "${SUBJECT_SCRIPTS_DIR}/lib/${_vt_req}" "$SANDBOX/.claude/scripts/lib/${_vt_req}"
done
unset _vt_req

# COVERED_BY_GATE_SENTINEL -- read from the SAME copied lib the sandbox itself runs against
# (never a second, independently-typed literal), so this suite's sentinel fixture row always
# matches whatever disposition-(d) sentinel value verify-touched.sh's own classification will
# actually compare against.
# shellcheck source=/dev/null
source "$SANDBOX/.claude/scripts/lib/unmapped-fallback-lib.sh"
COVERED_BY_GATE_SENTINEL="$UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL"
NO_GATE_SENTINEL="$UNMAPPED_FALLBACK_NO_GATE_SENTINEL"

# Placeholder suite files: never run for real (run-all.sh itself is a stub below) -- they exist
# only so suite-selection-lib.sh's own basename-pairing/existence checks, and verify-touched.sh's
# own preflight existence check, find something real on disk.
: > "$SANDBOX/.claude/scripts/tests/test-foo.sh"
: > "$SANDBOX/.claude/scripts/tests/test-lint-fake.sh"

cat > "$SANDBOX/.claude/scripts/tests/suite-cost-hints.txt" << 'EOF'
test-foo.sh,10
EOF

printf 'agent-system/extensions/core/scripts/mapped/explicit-row.sh\ttest-foo.sh\tfixture map row\n' \
  > "$SANDBOX/.claude/scripts/tests/suite-selection-map.data"
{
  printf 'agent-system/extensions/core/docs/*.md\ttest-lint-fake.sh\tfixture noclass row\n'
  printf '*.lean\t%s\tfixture: covered by the mandatory lake build\n' "$COVERED_BY_GATE_SENTINEL"
  printf '*.fixturelog\t%s\tfixture: nothing in this repository reads a .fixturelog file at all\n' "$NO_GATE_SENTINEL"
} > "$SANDBOX/.claude/scripts/tests/suite-selection-noclass.data"

# STUBBED run-all.sh: records every argument received (one per line) to .stub-received-args
# beside itself, writes a plausible per-suite --timings CSV when --timings names a file, and
# exits 1 (naming a seeded failure) only when .stub-force-fail exists -- otherwise exits 0.
cat > "$SANDBOX/.claude/scripts/tests/run-all.sh" << 'STUBEOF'
#!/usr/bin/env bash
set -uo pipefail
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
printf '%s\n' "$@" > "$SELF_DIR/.stub-received-args"
timings_file=""
args=("$@")
for ((_i = 0; _i < ${#args[@]}; _i++)); do
  if [ "${args[$_i]}" = "--timings" ]; then
    timings_file="${args[$((_i + 1))]}"
  fi
done
if [ -n "$timings_file" ]; then
  {
    echo "test-foo.sh,42,PASS"
    echo "TOTAL,42,1/0/0/1"
  } > "$timings_file"
fi
if [ -f "$SELF_DIR/.stub-force-fail" ]; then
  echo "[run-all] Failing suites (1):"
  echo "    stub-seeded-suite"
  echo "[run-all] 0 passed, 1 failed (0 expected, 1 NEW), 0 skipped, 1 total"
  exit 1
fi
echo "stub: all discovered suites passed (not real -- see test-verify-touched.sh)"
exit 0
STUBEOF
chmod +x "$SANDBOX/.claude/scripts/tests/run-all.sh"

run_vt() {
  ( cd "$SANDBOX" && bash .claude/scripts/verify-touched.sh --jobs 1 \
      --task-dir "$TASKDIR" --session sess_test --dispatch-seq 1 "$@" )
}

stub_args_file="$SANDBOX/.claude/scripts/tests/.stub-received-args"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case A: preflight refuses a malformed map-data row (not exactly 3 TAB fields) before any
# suite runs.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
printf 'malformed-row-no-tabs-at-all\n' > "$WORKDIR/bad-map-malformed.data"
A_OUT="$(SUITE_RESOLVER_MAP_DATA="$WORKDIR/bad-map-malformed.data" run_vt "agent-system/extensions/core/scripts/mapped/explicit-row.sh" 2>&1)"
A_RC=$?
if [ "$A_RC" -eq 2 ] && printf '%s' "$A_OUT" | grep -qF "FINDING preflight"; then
  common_test_pass "Case A: malformed map row refused by preflight (exit 2, named FINDING)"
else
  common_test_fail "Case A: expected exit 2 + FINDING, got rc=$A_RC output=<<<$A_OUT>>>"
fi
if [ ! -f "$stub_args_file" ]; then
  common_test_pass "Case A: no suite ran (stub never invoked)"
else
  common_test_fail "Case A: stub was invoked despite preflight failure"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case B: preflight refuses a map row naming a suite that does not exist on disk.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
printf 'some/path.sh\ttest-does-not-exist-anywhere.sh\tbad row\n' > "$WORKDIR/bad-map-missing-suite.data"
B_OUT="$(SUITE_RESOLVER_MAP_DATA="$WORKDIR/bad-map-missing-suite.data" run_vt "agent-system/extensions/core/scripts/mapped/explicit-row.sh" 2>&1)"
B_RC=$?
if [ "$B_RC" -eq 2 ] && printf '%s' "$B_OUT" | grep -qF "test-does-not-exist-anywhere.sh"; then
  common_test_pass "Case B: map row naming a nonexistent suite refused by preflight, names the suite"
else
  common_test_fail "Case B: expected exit 2 naming the missing suite, got rc=$B_RC output=<<<$B_OUT>>>"
fi
if [ ! -f "$stub_args_file" ]; then
  common_test_pass "Case B: no suite ran (stub never invoked)"
else
  common_test_fail "Case B: stub was invoked despite preflight failure"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case C: preflight refuses when the declared OWED fallback cost-class resolves to an empty set.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
C_OUT="$(UNMAPPED_FALLBACK_COST_CLASS="slow" run_vt "agent-system/extensions/core/scripts/mapped/explicit-row.sh" 2>&1)"
C_RC=$?
if [ "$C_RC" -eq 2 ] && printf '%s' "$C_OUT" | grep -qF "fallback set"; then
  common_test_pass "Case C: empty declared OWED fallback set refused by preflight"
else
  common_test_fail "Case C: expected exit 2 naming the empty fallback set, got rc=$C_RC output=<<<$C_OUT>>>"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case D: a one-file edit to a basename-mapped source file executes a strict subset (the SELECT
# roster matches the resolver output exactly) and the verdict says so.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
D_OUT="$(run_vt "agent-system/extensions/core/scripts/lib/foo.sh" 2>&1)"
D_RC=$?
if [ "$D_RC" -eq 0 ] && printf '%s' "$D_OUT" | grep -qF "test-foo.sh"; then
  common_test_pass "Case D: resolved SELECT roster names test-foo.sh"
else
  common_test_fail "Case D: expected test-foo.sh in SELECT roster, got rc=$D_RC output=<<<$D_OUT>>>"
fi
if [ -f "$stub_args_file" ] && grep -qF -- "--only" "$stub_args_file" && grep -qF "test-foo.sh" "$stub_args_file"; then
  common_test_pass "Case D: stub invoked with --only naming test-foo.sh (strict subset, not a full sweep)"
else
  common_test_fail "Case D: stub args did not show a narrowed --only test-foo.sh invocation: $(cat "$stub_args_file" 2>/dev/null)"
fi
if printf '%s' "$D_OUT" | grep -qF "touched-path narrowed via verify-touched.sh, NOT a full-battery pass"; then
  common_test_pass "Case D: verdict says touched-path narrowed, not a full-battery pass"
else
  common_test_fail "Case D: verdict string missing or wrong: <<<$D_OUT>>>"
fi
if printf '%s' "$D_OUT" | grep -qE "^verify-touched\.sh: timings file"; then
  common_test_pass "Case D: timings path is printed"
else
  common_test_fail "Case D: timings path line missing: <<<$D_OUT>>>"
fi
D_TIMINGS_PATH="$(printf '%s\n' "$D_OUT" | sed -n 's/^verify-touched\.sh: timings file (diagnostic-only; NOT an input to suite-cost-hints\.txt): //p' | head -1)"
if [ -n "$D_TIMINGS_PATH" ] && [ -f "${D_TIMINGS_PATH}.root.main" ] && grep -qF "test-foo.sh,42,PASS" "${D_TIMINGS_PATH}.root.main"; then
  common_test_pass "Case D: timings file contains the per-suite row run-all.sh writes"
else
  common_test_fail "Case D: timings file missing or lacks the expected per-suite row (path='${D_TIMINGS_PATH}')"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case E: an explicit map row resolves a path basename pairing alone would miss.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
E_OUT="$(run_vt "agent-system/extensions/core/scripts/mapped/explicit-row.sh" 2>&1)"
if [ $? -eq 0 ] && printf '%s' "$E_OUT" | grep -qF "test-foo.sh" && [ -f "$stub_args_file" ] && grep -qF "test-foo.sh" "$stub_args_file"; then
  common_test_pass "Case E: explicit map row (EXPLICIT MAP ROW outcome) resolves to test-foo.sh"
else
  common_test_fail "Case E: expected map-row resolution to test-foo.sh, got output=<<<$E_OUT>>>"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case F: a path matching the NO-SUITE-BY-CLASS data classifies and runs only the named lint.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
F_OUT="$(run_vt "agent-system/extensions/core/docs/brand-new-prose-file.md" 2>&1)"
if [ $? -eq 0 ] && printf '%s' "$F_OUT" | grep -qF "NO-SUITE-BY-CLASS" && printf '%s' "$F_OUT" | grep -qF "test-lint-fake.sh"; then
  common_test_pass "Case F: NO-SUITE-BY-CLASS outcome names test-lint-fake.sh"
else
  common_test_fail "Case F: expected NO-SUITE-BY-CLASS naming test-lint-fake.sh, got output=<<<$F_OUT>>>"
fi
if [ -f "$stub_args_file" ] && grep -qF "test-lint-fake.sh" "$stub_args_file" && ! grep -qF "test-foo.sh" "$stub_args_file"; then
  common_test_pass "Case F: stub invoked with only the no-class lint, not the unrelated mapped suite"
else
  common_test_fail "Case F: stub args wrong: $(cat "$stub_args_file" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case G: a genuinely unmapped path (no suite, no map row, no class row) is OWED-NOT-PAID: runs
# the --cost-class fallback set, writes exactly one owed record, and a re-classification of the
# SAME path does not duplicate it or discharge it (owed survives until a discharge run clears
# it -- that discharge mechanism belongs to scripts/orchestrate-batch-gate.sh, not this entry
# point, so "survives" here means verify-touched.sh itself never clears discharged_ts). Since
# this is ALSO a zero-real-coverage run (no suite, no project gate), it is refused loudly (exit
# ZERO_COVERAGE_REFUSAL_RC, a FINDING verdict) rather than printed as a plain pass -- the
# owed-record and --cost-class-invocation assertions below stay intact; only the exit code and
# verdict-string expectation change.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
rm -rf "$TASKDIR/records"
G_OUT="$(run_vt "totally/unmapped/unknown/path.sh" 2>&1)"
G_RC=$?
if [ "$G_RC" -eq 3 ] && printf '%s' "$G_OUT" | grep -qF "FINDING" && printf '%s' "$G_OUT" | grep -qF "OWED"; then
  common_test_pass "Case G: genuinely unmapped path classifies OWED, and the zero-coverage run refuses (exit 3, FINDING)"
else
  common_test_fail "Case G: expected OWED classification plus a non-zero FINDING refusal, got rc=$G_RC output=<<<$G_OUT>>>"
fi
if [ -f "$stub_args_file" ] && grep -qF -- "--cost-class" "$stub_args_file" && grep -qF -- "free" "$stub_args_file" && ! grep -qF -- "--only" "$stub_args_file"; then
  common_test_pass "Case G: stub's second invocation ran the --cost-class fallback set alone (never --only)"
else
  common_test_fail "Case G: expected a bare --cost-class free invocation, got: $(cat "$stub_args_file" 2>/dev/null)"
fi
OWED_FILE="$TASKDIR/records/full-sweep-owed.jsonl"
OWED_ROWS="$(wc -l < "$OWED_FILE" 2>/dev/null || echo 0)"
if [ "$OWED_ROWS" -eq 1 ] && grep -qF '"discharged_ts":null' "$OWED_FILE"; then
  common_test_pass "Case G: exactly one open owed record written"
else
  common_test_fail "Case G: expected exactly one open owed row, got $OWED_ROWS row(s): $(cat "$OWED_FILE" 2>/dev/null)"
fi
run_vt "totally/unmapped/unknown/path.sh" >/dev/null 2>&1
OWED_ROWS_AFTER="$(wc -l < "$OWED_FILE" 2>/dev/null || echo 0)"
if [ "$OWED_ROWS_AFTER" -eq 1 ] && grep -qF '"discharged_ts":null' "$OWED_FILE"; then
  common_test_pass "Case G: re-classifying the same owed path does not duplicate the row, and it survives open"
else
  common_test_fail "Case G: expected the owed row to stay a single open row after re-classification, got $OWED_ROWS_AFTER row(s)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case H: a declared resolver backend that violates the output shape is REFUSED by the
# conformance check before its output is ever trusted (preflight failure).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
cat > "$SANDBOX/bad-backend.sh" << 'EOF'
#!/usr/bin/env bash
cat >/dev/null
echo "this line matches neither SELECT nor UNRESOLVED"
exit 0
EOF
chmod +x "$SANDBOX/bad-backend.sh"
printf '{"verification_scope":{"resolver":{"command":"bash %s/bad-backend.sh"}}}\n' "$SANDBOX" > "$SANDBOX/.claude-extensions.json"
rm -f "$stub_args_file"
H_OUT="$(run_vt "agent-system/extensions/core/scripts/lib/foo.sh" 2>&1)"
H_RC=$?
if [ "$H_RC" -eq 2 ] && printf '%s' "$H_OUT" | grep -qF "REFUSED"; then
  common_test_pass "Case H: malformed declared backend refused by the conformance check (preflight failure)"
else
  common_test_fail "Case H: expected exit 2 naming REFUSED, got rc=$H_RC output=<<<$H_OUT>>>"
fi
if [ ! -f "$stub_args_file" ]; then
  common_test_pass "Case H: no suite ran (refused before resolution)"
else
  common_test_fail "Case H: stub was invoked despite the declared backend being non-conforming"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case I: a CONFORMING declared backend is accepted and composed (union) with the default
# backend -- the conformance gate does real work, not merely always refuse.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
cat > "$SANDBOX/good-backend.sh" << 'EOF'
#!/usr/bin/env bash
cat >/dev/null
echo "SELECT test-declared-backend-suite.sh"
exit 0
EOF
chmod +x "$SANDBOX/good-backend.sh"
: > "$SANDBOX/.claude/scripts/tests/test-declared-backend-suite.sh"
printf '{"verification_scope":{"resolver":{"command":"bash %s/good-backend.sh","compose":"union"}}}\n' "$SANDBOX" > "$SANDBOX/.claude-extensions.json"
rm -f "$stub_args_file"
I_OUT="$(run_vt "agent-system/extensions/core/scripts/lib/foo.sh" 2>&1)"
if [ $? -eq 0 ] && printf '%s' "$I_OUT" | grep -qF "test-declared-backend-suite.sh" && printf '%s' "$I_OUT" | grep -qF "test-foo.sh"; then
  common_test_pass "Case I: conforming declared backend accepted and unioned with the default backend"
else
  common_test_fail "Case I: expected both test-foo.sh (default) and test-declared-backend-suite.sh (declared) in output: <<<$I_OUT>>>"
fi
rm -f "$SANDBOX/.claude-extensions.json"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case J: --full-sweep restores the unnarrowed behaviour (no --only in the recorded invocation)
# and labels itself distinctly from the narrowed verdict (Case D above).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
J_OUT="$(run_vt --full-sweep "agent-system/extensions/core/scripts/lib/foo.sh" 2>&1)"
if [ $? -eq 0 ] && printf '%s' "$J_OUT" | grep -qF "full-sweep requested -- ran the complete, unnarrowed battery" && printf '%s' "$J_OUT" | grep -qF "this IS a full-battery pass"; then
  common_test_pass "Case J: --full-sweep labels itself as a full-battery pass"
else
  common_test_fail "Case J: expected the --full-sweep verdict wording, got <<<$J_OUT>>>"
fi
if [ -f "$stub_args_file" ] && ! grep -qF -- "--only" "$stub_args_file"; then
  common_test_pass "Case J: --full-sweep invocation never carries --only (contrasts with Case D)"
else
  common_test_fail "Case J: --full-sweep invocation unexpectedly carried --only: $(cat "$stub_args_file" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case K: when the underlying battery genuinely fails, verify-touched.sh's own exit code and
# verdict wording flip accordingly -- the PASS-path assertions above are not vacuously true
# regardless of the real result.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
: > "$SANDBOX/.claude/scripts/tests/.stub-force-fail"
K_OUT="$(run_vt "agent-system/extensions/core/scripts/lib/foo.sh" 2>&1)"
K_RC=$?
rm -f "$SANDBOX/.claude/scripts/tests/.stub-force-fail"
if [ "$K_RC" -ne 0 ] && printf '%s' "$K_OUT" | grep -qF "touched-path run reported a failure"; then
  common_test_pass "Case K: a genuine suite failure flips verify-touched.sh's own exit code and verdict wording"
else
  common_test_fail "Case K: expected a nonzero exit and failure wording, got rc=$K_RC output=<<<$K_OUT>>>"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case L: the verdict strings are byte-distinct from both pre-existing pass strings (static
# check against the real source files, not the fixture -- same claim Phase 4 verified by hand).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Comment lines (this file's own header, correctly DISCUSSING the distinction) are excluded --
# only actual emitted ("echo ...") lines matter for byte-distinctness.
VT_NONCOMMENT="$(grep -vE '^\s*#' "$VERIFY_TOUCHED_SRC")"
if ! printf '%s' "$VT_NONCOMMENT" | grep -qF "all discovered suites passed" \
   && ! printf '%s' "$VT_NONCOMMENT" | grep -qF "narrowed by --gate8-touched -- NOT a full-battery pass"; then
  common_test_pass "Case L: verify-touched.sh's own emitted lines never reproduce either pre-existing pass string verbatim"
else
  common_test_fail "Case L: verify-touched.sh's emitted lines unexpectedly contain a pre-existing pass string verbatim"
fi
# Extended (same case, not a parallel one): the script's own three verdict strings -- PASS,
# FAILURE, and the ZERO-COVERAGE REFUSAL -- are each present verbatim and pairwise byte-distinct.
VT_VERDICT_PASS="touched-path run complete --"
VT_VERDICT_FAIL="touched-path run reported a failure --"
VT_VERDICT_REFUSAL="zero real coverage ran this invocation --"
if printf '%s' "$VT_NONCOMMENT" | grep -qF "$VT_VERDICT_PASS" \
   && printf '%s' "$VT_NONCOMMENT" | grep -qF "$VT_VERDICT_FAIL" \
   && printf '%s' "$VT_NONCOMMENT" | grep -qF "$VT_VERDICT_REFUSAL" \
   && [ "$VT_VERDICT_PASS" != "$VT_VERDICT_FAIL" ] \
   && [ "$VT_VERDICT_PASS" != "$VT_VERDICT_REFUSAL" ] \
   && [ "$VT_VERDICT_FAIL" != "$VT_VERDICT_REFUSAL" ]; then
  common_test_pass "Case L: all three of verify-touched.sh's own verdict strings (pass/failure/zero-coverage-refusal) are present and pairwise byte-distinct"
else
  common_test_fail "Case L: expected all three verdict strings present verbatim and pairwise distinct"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Project-gates fixtures (Cases M-P). STUBBED gate script, same argv-to-marker-file precedent as
# the run-all.sh stub above: first CLI arg is a label (so distinct declared gates in the same
# case don't clobber each other's marker file), every remaining arg is recorded verbatim.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
cat > "$SANDBOX/gate-stub.sh" << 'GATESTUBEOF'
#!/usr/bin/env bash
set -uo pipefail
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
label="${1:-unlabeled}"
shift || true
printf '%s\n' "$@" > "${SELF_DIR}/.gate-stub-args.${label}"
if [ -f "${SELF_DIR}/.gate-stub-force-fail.${label}" ]; then
  exit 1
fi
exit 0
GATESTUBEOF
chmod +x "$SANDBOX/gate-stub.sh"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case M: a declared well-formed project_gates entry whose input_corpus covers an otherwise-
# unmapped path classifies PROJECT-GATE, invokes the stub gate, and writes NO owed record.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file" "$SANDBOX/.gate-stub-args.m-basic"
rm -rf "$TASKDIR/records"
printf '{"verification_scope":{"project_gates":[{"name":"m-basic","command":"bash %s/gate-stub.sh m-basic","input_corpus":["totally/gated/"],"accepts_paths":true}]}}\n' "$SANDBOX" \
  > "$SANDBOX/.claude-extensions.json"
M_OUT="$(run_vt "totally/gated/unknown/path.sh" 2>&1)"
M_RC=$?
if [ "$M_RC" -eq 0 ] && printf '%s' "$M_OUT" | grep -qF "PROJECT-GATE totally/gated/unknown/path.sh m-basic"; then
  common_test_pass "Case M: declared gate covering the path classifies PROJECT-GATE (exit 0)"
else
  common_test_fail "Case M: expected PROJECT-GATE classification, got rc=$M_RC output=<<<$M_OUT>>>"
fi
if [ -f "$SANDBOX/.gate-stub-args.m-basic" ]; then
  common_test_pass "Case M: the stub gate was invoked"
else
  common_test_fail "Case M: the stub gate was never invoked"
fi
M_OWED_FILE="$TASKDIR/records/full-sweep-owed.jsonl"
if [ ! -f "$M_OWED_FILE" ] || [ ! -s "$M_OWED_FILE" ]; then
  common_test_pass "Case M: no owed record was written for the gate-covered path"
else
  common_test_fail "Case M: an owed record was written despite the path being gate-covered: $(cat "$M_OWED_FILE" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case N: accepts_paths: true appends the matched paths to the stub's argv while
# accepts_paths: false does not invoke it with any.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$SANDBOX/.gate-stub-args.n-accepts"
printf '{"verification_scope":{"project_gates":[{"name":"n-accepts","command":"bash %s/gate-stub.sh n-accepts","input_corpus":["totally/gated/"],"accepts_paths":true}]}}\n' "$SANDBOX" \
  > "$SANDBOX/.claude-extensions.json"
run_vt "totally/gated/accepts-case.sh" >/dev/null 2>&1
if [ -f "$SANDBOX/.gate-stub-args.n-accepts" ] && grep -qF "totally/gated/accepts-case.sh" "$SANDBOX/.gate-stub-args.n-accepts"; then
  common_test_pass "Case N: accepts_paths: true appends the matched path to the stub's argv"
else
  common_test_fail "Case N: expected the matched path in the stub's argv, got: $(cat "$SANDBOX/.gate-stub-args.n-accepts" 2>/dev/null)"
fi

rm -f "$SANDBOX/.gate-stub-args.n-noaccepts"
printf '{"verification_scope":{"project_gates":[{"name":"n-noaccepts","command":"bash %s/gate-stub.sh n-noaccepts","input_corpus":["totally/gated/"],"accepts_paths":false}]}}\n' "$SANDBOX" \
  > "$SANDBOX/.claude-extensions.json"
run_vt "totally/gated/noaccepts-case.sh" >/dev/null 2>&1
if [ -f "$SANDBOX/.gate-stub-args.n-noaccepts" ] && ! grep -qF "totally/gated/noaccepts-case.sh" "$SANDBOX/.gate-stub-args.n-noaccepts"; then
  common_test_pass "Case N: accepts_paths: false invokes the stub with no path arguments"
else
  common_test_fail "Case N: expected the stub invoked with no path args, got: $(cat "$SANDBOX/.gate-stub-args.n-noaccepts" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case O: a declared entry whose input_corpus does NOT cover the touched path leaves Case G's
# OWED behavior byte-for-byte intact -- the non-vacuousness contrast this suite's own header
# requires (a declared-but-irrelevant gate must never swallow an unrelated owed path). Like
# Case G, this is also a zero-real-coverage run, so it refuses (exit 3, FINDING) rather than
# passing; what this case isolates is that the OWED classification and the absence of a
# PROJECT-GATE line are unaffected by the irrelevant gate's mere declaration.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
rm -rf "$TASKDIR/records"
printf '{"verification_scope":{"project_gates":[{"name":"o-irrelevant","command":"bash %s/gate-stub.sh o-irrelevant","input_corpus":["totally/gated/"],"accepts_paths":false}]}}\n' "$SANDBOX" \
  > "$SANDBOX/.claude-extensions.json"
O_OUT="$(run_vt "totally/unmapped/unknown/path.sh" 2>&1)"
O_RC=$?
if [ "$O_RC" -eq 3 ] && printf '%s' "$O_OUT" | grep -qF "OWED" && ! printf '%s' "$O_OUT" | grep -qF "PROJECT-GATE"; then
  common_test_pass "Case O: a non-covering declared gate leaves the unrelated path's OWED classification (and the zero-coverage refusal) intact"
else
  common_test_fail "Case O: expected plain OWED with no PROJECT-GATE line and a non-zero refusal, got rc=$O_RC output=<<<$O_OUT>>>"
fi
if [ -f "$stub_args_file" ] && grep -qF -- "--cost-class" "$stub_args_file" && ! grep -qF -- "--only" "$stub_args_file"; then
  common_test_pass "Case O: stub's invocation still ran the --cost-class fallback set alone (byte-for-byte Case G behavior)"
else
  common_test_fail "Case O: expected the bare --cost-class fallback invocation, got: $(cat "$stub_args_file" 2>/dev/null)"
fi
if [ ! -f "$SANDBOX/.gate-stub-args.o-irrelevant" ]; then
  common_test_pass "Case O: the declared-but-non-covering gate was never invoked"
else
  common_test_fail "Case O: the non-covering gate was unexpectedly invoked"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case P: a stub gate exiting non-zero flips verify-touched.sh's own overall_rc and verdict
# wording -- the project-gates PASS-path assertions above are not vacuously true regardless of
# the gate's own real result (same non-vacuousness precedent as Case K for ordinary suites).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
printf '{"verification_scope":{"project_gates":[{"name":"p-fails","command":"bash %s/gate-stub.sh p-fails","input_corpus":["totally/gated/"],"accepts_paths":false}]}}\n' "$SANDBOX" \
  > "$SANDBOX/.claude-extensions.json"
: > "$SANDBOX/.gate-stub-force-fail.p-fails"
P_OUT="$(run_vt "totally/gated/fails-case.sh" 2>&1)"
P_RC=$?
rm -f "$SANDBOX/.gate-stub-force-fail.p-fails"
rm -f "$SANDBOX/.claude-extensions.json"
if [ "$P_RC" -ne 0 ] && printf '%s' "$P_OUT" | grep -qF "touched-path run reported a failure"; then
  common_test_pass "Case P: a failing project gate flips verify-touched.sh's own exit code and verdict wording"
else
  common_test_fail "Case P: expected a nonzero exit and failure wording, got rc=$P_RC output=<<<$P_OUT>>>"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case Q: a MIXED run (one resolvable path plus one owed path) still exits 0 and prints the
# ordinary pass verdict -- the zero-coverage refusal (Cases G and O above) is narrow: it never
# fires merely because SOME path is owed, only when NOTHING real covered this invocation at all.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
rm -rf "$TASKDIR/records"
Q_OUT="$(run_vt "agent-system/extensions/core/scripts/lib/foo.sh" "totally/unmapped/unknown/path.sh" 2>&1)"
Q_RC=$?
if [ "$Q_RC" -eq 0 ] && printf '%s' "$Q_OUT" | grep -qF "test-foo.sh" && printf '%s' "$Q_OUT" | grep -qF "OWED" \
   && printf '%s' "$Q_OUT" | grep -qF "touched-path run complete" && ! printf '%s' "$Q_OUT" | grep -qF "FINDING verify-touched.sh: zero real coverage"; then
  common_test_pass "Case Q: a mixed resolvable-plus-owed run exits 0 with the ordinary pass verdict (refusal is narrow, not any-owed-path)"
else
  common_test_fail "Case Q: expected exit 0 and the ordinary pass verdict despite the owed path, got rc=$Q_RC output=<<<$Q_OUT>>>"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case R: a pure COVERED-BY-GATE touched set (disposition (d)) exits 0, prints the COVERED-BY-GATE
# summary block, runs no suite and no --cost-class fallback for those paths, and writes no owed
# record -- the Lean-path gap this task closes.
#
# Fixture basenames are deliberately FICTIONAL, never the real Lean filenames this task's own
# production row is measured against (suite-selection-lib.sh's stratum (b) grep pairs on a
# touched path's bare BASENAME against every real test-*.sh file's own TEXT content -- this
# file is itself one of those real files, so reusing a real measurement filename here would
# plant an accidental basename-collision SELECT pairing contaminating the real, non-sandboxed
# measurement over that filename, even though run_vt itself executes inside the sandbox).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
rm -rf "$TASKDIR/records"
R_OUT="$(run_vt "FixtureCoveredByGate.lean" "fixtures/nested/FixtureNested.lean" 2>&1)"
R_RC=$?
if [ "$R_RC" -eq 0 ] && printf '%s' "$R_OUT" | grep -qF "COVERED-BY-GATE" \
   && printf '%s' "$R_OUT" | grep -qF "FixtureCoveredByGate.lean" \
   && printf '%s' "$R_OUT" | grep -qF "fixtures/nested/FixtureNested.lean" \
   && printf '%s' "$R_OUT" | grep -qF "touched-path run complete" \
   && ! printf '%s' "$R_OUT" | grep -qF "FINDING verify-touched.sh: zero real coverage"; then
  common_test_pass "Case R: a pure covered-by-gate touched set exits 0 with the COVERED-BY-GATE summary block naming both paths"
else
  common_test_fail "Case R: expected exit 0 and a COVERED-BY-GATE summary naming both paths, got rc=$R_RC output=<<<$R_OUT>>>"
fi
if [ ! -f "$stub_args_file" ]; then
  common_test_pass "Case R: no --only/--cost-class suite invocation ran for the covered-by-gate paths (the stub was never invoked)"
else
  common_test_fail "Case R: the stub was invoked despite every touched path being covered-by-gate: $(cat "$stub_args_file" 2>/dev/null)"
fi
R_OWED_FILE="$TASKDIR/records/full-sweep-owed.jsonl"
if [ ! -f "$R_OWED_FILE" ] || [ ! -s "$R_OWED_FILE" ]; then
  common_test_pass "Case R: no owed record was written for the covered-by-gate paths"
else
  common_test_fail "Case R: an owed record was written despite both paths being covered-by-gate: $(cat "$R_OWED_FILE" 2>/dev/null)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case S: a MIXED covered-by-gate-plus-genuinely-owed run still refuses (exit 3, FINDING) --
# covered-by-gate never buys an exemption for an unrelated owed path in the same invocation (the
# Decisions-section ruling: covered-by-gate asserts a gate ran ELSEWHERE, never that THIS
# invocation ran anything for the genuinely owed path).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
rm -rf "$TASKDIR/records"
S_OUT="$(run_vt "FixtureCoveredByGate.lean" "totally/unmapped/unknown/path.sh" 2>&1)"
S_RC=$?
if [ "$S_RC" -eq 3 ] && printf '%s' "$S_OUT" | grep -qF "FINDING" && printf '%s' "$S_OUT" | grep -qF "OWED" \
   && printf '%s' "$S_OUT" | grep -qF "COVERED-BY-GATE"; then
  common_test_pass "Case S: a mixed covered-by-gate-plus-owed run still refuses (exit 3, FINDING) -- covered-by-gate buys no exemption for the unrelated owed path"
else
  common_test_fail "Case S: expected a non-zero FINDING refusal naming both OWED and COVERED-BY-GATE, got rc=$S_RC output=<<<$S_OUT>>>"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case T: a pure NO-GATE-BY-CLASS touched set (disposition (e)) exits 0, prints the
# NO-GATE-BY-CLASS heading, runs NO suite, and writes NO owed record. This is the (e) analogue of
# Case R, and the assertion that matters most: a class declared to have no gate must be RECORDED
# as having none rather than accruing a standing debt no later event can pay.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
rm -rf "$TASKDIR/records"
T_OUT="$(run_vt "build/output.fixturelog" "nested/dir/second.fixturelog" 2>&1)"
T_RC=$?
if [ "$T_RC" -eq 0 ] && printf '%s' "$T_OUT" | grep -qF "NO-GATE-BY-CLASS"; then
  common_test_pass "Case T: a pure no-gate-by-class touched set exits 0 and prints the NO-GATE-BY-CLASS heading"
else
  common_test_fail "Case T: expected exit 0 + a NO-GATE-BY-CLASS heading, got rc=$T_RC output=<<<$T_OUT>>>"
fi
if [ ! -f "$stub_args_file" ]; then
  common_test_pass "Case T: no suite ran for a no-gate-by-class path (stub never invoked)"
else
  common_test_fail "Case T: a suite ran for a path declared to have no gate: $(cat "$stub_args_file")"
fi
T_OWED_FILE="$TASKDIR/records/full-sweep-owed.jsonl"
if [ ! -f "$T_OWED_FILE" ]; then
  common_test_pass "Case T: no owed record written for a no-gate-by-class touched set (never owed)"
else
  common_test_fail "Case T: an owed record was written despite both paths being no-gate-by-class: $(cat "$T_OWED_FILE" 2>/dev/null)"
fi
# The (e)-only set must NOT trip the zero-coverage refusal (exit 3) even though it selected zero
# suites and ran zero project gates -- the carve-out this disposition exists for.
if ! printf '%s' "$T_OUT" | grep -qF "zero real coverage"; then
  common_test_pass "Case T: an (e)-only touched set does not trip the zero-coverage refusal"
else
  common_test_fail "Case T: an (e)-only touched set tripped the zero-coverage refusal it is carved out of"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case U: a MIXED no-gate-plus-genuinely-owed run still refuses (exit 3, FINDING) -- the (e)
# analogue of Case S. A declared no-gate class never buys an exemption for an unrelated owed path
# in the same invocation.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
rm -rf "$TASKDIR/records"
U_OUT="$(run_vt "build/output.fixturelog" "totally/unmapped/unknown/path.sh" 2>&1)"
U_RC=$?
if [ "$U_RC" -eq 3 ] && printf '%s' "$U_OUT" | grep -qF "FINDING" && printf '%s' "$U_OUT" | grep -qF "OWED" \
   && printf '%s' "$U_OUT" | grep -qF "NO-GATE-BY-CLASS"; then
  common_test_pass "Case U: a mixed no-gate-plus-owed run still refuses (exit 3, FINDING) -- (e) buys no exemption for the unrelated owed path"
else
  common_test_fail "Case U: expected a FINDING refusal naming both OWED and NO-GATE-BY-CLASS, got rc=$U_RC output=<<<$U_OUT>>>"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case V: preflight refuses a row MIXING the no-gate sentinel with a real basename, exactly as it
# does for the covered-by-gate sentinel. The sentinel is exempt from the suite-existence check
# only when it is the ENTIRE field; mixed, the sentinel token itself fails that check and the row
# is refused outright rather than half-honoured.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
printf '*.fixturelog\t%s,test-foo.sh\tmixed row: sentinel beside a real basename\n' "$NO_GATE_SENTINEL" \
  > "$WORKDIR/bad-noclass-mixed-nogate.data"
V_OUT="$(UNMAPPED_FALLBACK_NOCLASS_DATA="$WORKDIR/bad-noclass-mixed-nogate.data" run_vt "build/output.fixturelog" 2>&1)"
V_RC=$?
if [ "$V_RC" -eq 2 ] && printf '%s' "$V_OUT" | grep -qF "FINDING preflight" \
   && printf '%s' "$V_OUT" | grep -qF "$NO_GATE_SENTINEL"; then
  common_test_pass "Case V: preflight refuses a mixed no-gate-sentinel row (exit 2, FINDING naming the sentinel token)"
else
  common_test_fail "Case V: expected exit 2 + FINDING naming the sentinel, got rc=$V_RC output=<<<$V_OUT>>>"
fi
if [ ! -f "$stub_args_file" ]; then
  common_test_pass "Case V: no suite ran behind the refused mixed row"
else
  common_test_fail "Case V: a suite ran despite the refused mixed row: $(cat "$stub_args_file")"
fi
# Non-vacuousness: the SAME row with the sentinel ALONE is accepted, proving the refusal above is
# driven by the mixing and not merely by the sentinel's presence.
rm -f "$stub_args_file"
rm -rf "$TASKDIR/records"
printf '*.fixturelog\t%s\tsentinel alone: accepted\n' "$NO_GATE_SENTINEL" \
  > "$WORKDIR/good-noclass-nogate.data"
V2_OUT="$(UNMAPPED_FALLBACK_NOCLASS_DATA="$WORKDIR/good-noclass-nogate.data" run_vt "build/output.fixturelog" 2>&1)"
V2_RC=$?
if [ "$V2_RC" -eq 0 ] && printf '%s' "$V2_OUT" | grep -qF "NO-GATE-BY-CLASS"; then
  common_test_pass "Case V: the same row with the sentinel ALONE is accepted (the refusal is mixing-driven, not sentinel-driven)"
else
  common_test_fail "Case V: sentinel-alone row was not accepted, got rc=$V2_RC output=<<<$V2_OUT>>>"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case W: --class-census is report-only -- it prints the census, runs NO suite, writes NO owed
# record, and exits 0 without resolving or classifying the touched set at all.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
rm -f "$stub_args_file"
rm -rf "$TASKDIR/records"
# Plant an open owed row in the sandbox's own specs/ tree so the census has real debt to report
# and the full-pipeline probe has a path to probe.
mkdir -p "$SANDBOX/specs/301_census_fixture/records"
printf '%s\n' \
  '{"path":"some/fixture/path.censusext","reason":"r","session_id":"s","dispatch_seq":1,"recorded_ts":"2026-01-01T00:00:00Z","discharged_ts":null}' \
  > "$SANDBOX/specs/301_census_fixture/records/full-sweep-owed.jsonl"
W_OUT="$(run_vt --class-census 2>&1)"
W_RC=$?
if [ "$W_RC" -eq 0 ] && printf '%s' "$W_OUT" | grep -qF "class-census"; then
  common_test_pass "Case W: --class-census exits 0 and prints its own census report"
else
  common_test_fail "Case W: expected exit 0 + a census report, got rc=$W_RC output=<<<$W_OUT>>>"
fi
if [ ! -f "$stub_args_file" ]; then
  common_test_pass "Case W: --class-census runs NO suite (stub never invoked)"
else
  common_test_fail "Case W: --class-census ran a suite: $(cat "$stub_args_file")"
fi
if [ ! -f "$TASKDIR/records/full-sweep-owed.jsonl" ]; then
  common_test_pass "Case W: --class-census writes NO owed record"
else
  common_test_fail "Case W: --class-census wrote an owed record: $(cat "$TASKDIR/records/full-sweep-owed.jsonl")"
fi
if printf '%s' "$W_OUT" | grep -qF ".censusext"; then
  common_test_pass "Case W: the census reports a class drawn from the repository's own open owed rows"
else
  common_test_fail "Case W: the census did not report the planted .censusext class: output=<<<$W_OUT>>>"
fi
# The planted row must still be OPEN afterwards -- a census never discharges.
if command -v jq >/dev/null 2>&1; then
  if [ "$(jq -s '[.[] | select(.discharged_ts == null)] | length' "$SANDBOX/specs/301_census_fixture/records/full-sweep-owed.jsonl")" -eq 1 ]; then
    common_test_pass "Case W: --class-census discharges nothing (the planted row is still open)"
  else
    common_test_fail "Case W: --class-census mutated the planted owed row's discharge state"
  fi
fi

echo ""
echo "Passed: $PASSED"
echo "Failed: $FAILED"
[ "$FAILED" -eq 0 ] && exit 0 || exit 1

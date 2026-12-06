#!/usr/bin/env bash
# test-battery-census.sh - Unit coverage for the battery-entry census instrumentation
# (scripts/lib/deploy-baseline-lib.sh's deploy_findings_census_record, deploy_findings_snapshot's
# own census wrapping, and scripts/report-battery-census.sh's reader). See
# deploy_findings_census_record's own header for the row schema and the git-rev-parse-based
# repo-root resolution this suite's isolation relies on.
#
# Coverage:
#   - a row is emitted per deploy_findings_snapshot entry
#   - DEPLOY_SNAPSHOT_CENSUS_SITE override wins over BASH_SOURCE-derived site attribution
#   - derivation (override absent) attributes a sourced direct caller correctly
#   - a non-writable census directory is fail-open and silent, and leaves the snapshot's own
#     stdout byte-identical to an otherwise-identical writable-directory run
#   - the reader (report-battery-census.sh) tolerates a malformed line rather than aborting
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
LIB="$CORE_DIR/lib/deploy-baseline-lib.sh"
READER="$CORE_DIR/report-battery-census.sh"

if [[ ! -f "$LIB" ]]; then
  echo "ERROR: expected $LIB" >&2
  exit 2
fi
if [[ ! -f "$READER" ]]; then
  echo "ERROR: expected $READER" >&2
  exit 2
fi

# shellcheck source=/dev/null
source "$LIB"

PASSED=0
FAILED=0

common_test_workdir_init

# Isolated fake repo so census writes never touch the real repo's specs/.orchestration/census/.
git init -q "$WORKDIR" 2>/dev/null
mkdir -p "$WORKDIR/specs"

write_fake_verify() {
  local path="$1" rc="$2"; shift 2
  {
    echo '#!/usr/bin/env bash'
    for line in "$@"; do
      printf 'echo %q\n' "$line"
    done
    echo "exit $rc"
  } > "$path"
  chmod +x "$path"
}

VERIFY_OK="$WORKDIR/verify-ok.sh"
write_fake_verify "$VERIFY_OK" 0 "[verify-deploy] PASS -- 1 check(s), 0 failure(s)"

CENSUS_DIR="$WORKDIR/specs/.orchestration/census"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 1: a row is emitted per deploy_findings_snapshot entry.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
(
  cd "$WORKDIR" || exit 2
  rm -f "$CENSUS_DIR/case1-session.jsonl"
  # shellcheck source=/dev/null
  source "$LIB"
  # Re-exported before EACH call, matching the real caller's own contract (see the leak-guard
  # note in deploy_findings_snapshot's header): the override is consumed per-call and stripped
  # from the environment before the subprocess is invoked, so a persistent single export does
  # not survive past the first call -- orchestrate-batch-gate.sh already re-exports fresh inside
  # _bg_bounded_snapshot before every one of its own Capture/Confirm calls.
  export DEPLOY_SNAPSHOT_CENSUS_SESSION="case1-session"
  deploy_findings_snapshot "$VERIFY_OK" >/dev/null
  export DEPLOY_SNAPSHOT_CENSUS_SESSION="case1-session"
  deploy_findings_snapshot "$VERIFY_OK" >/dev/null
  export DEPLOY_SNAPSHOT_CENSUS_SESSION="case1-session"
  deploy_findings_snapshot "$VERIFY_OK" >/dev/null
)
case1_lines="$(wc -l < "$CENSUS_DIR/case1-session.jsonl" 2>/dev/null || echo 0)"
if [ "$case1_lines" -eq 3 ]; then
  common_test_pass "deploy_findings_snapshot: one census row emitted per entry (3 calls -> 3 rows)"
else
  common_test_fail "deploy_findings_snapshot: expected 3 rows, got $case1_lines"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 2: DEPLOY_SNAPSHOT_CENSUS_SITE override wins over derivation.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
(
  cd "$WORKDIR" || exit 2
  export DEPLOY_SNAPSHOT_CENSUS_SESSION="case2-session"
  export DEPLOY_SNAPSHOT_CENSUS_SITE="my-override-site"
  rm -f "$CENSUS_DIR/case2-session.jsonl"
  # shellcheck source=/dev/null
  source "$LIB"
  deploy_findings_snapshot "$VERIFY_OK" >/dev/null
  unset DEPLOY_SNAPSHOT_CENSUS_SITE
)
case2_site="$(jq -r '.site' "$CENSUS_DIR/case2-session.jsonl" 2>/dev/null)"
if [ "$case2_site" = "my-override-site" ]; then
  common_test_pass "deploy_findings_snapshot: DEPLOY_SNAPSHOT_CENSUS_SITE override wins over derivation"
else
  common_test_fail "deploy_findings_snapshot: expected site='my-override-site', got '$case2_site'"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 3: derivation (override absent) attributes a sourced direct caller correctly -- site
# resolves to this test script's own basename:lineno form.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
(
  cd "$WORKDIR" || exit 2
  export DEPLOY_SNAPSHOT_CENSUS_SESSION="case3-session"
  unset DEPLOY_SNAPSHOT_CENSUS_SITE 2>/dev/null || true
  rm -f "$CENSUS_DIR/case3-session.jsonl"
  # shellcheck source=/dev/null
  source "$LIB"
  deploy_findings_snapshot "$VERIFY_OK" >/dev/null
)
case3_site="$(jq -r '.site' "$CENSUS_DIR/case3-session.jsonl" 2>/dev/null)"
case3_basename="$(basename "${BASH_SOURCE[0]}")"
case "$case3_site" in
  "${case3_basename}:"*)
    common_test_pass "deploy_findings_snapshot: derivation attributes a direct sourced caller correctly ($case3_site)"
    ;;
  *)
    common_test_fail "deploy_findings_snapshot: expected site to start with '${case3_basename}:', got '$case3_site'"
    ;;
esac

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 4: a non-writable census directory is fail-open and silent, and leaves the snapshot's own
# stdout byte-identical to an otherwise-identical writable-directory run.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
VERIFY_FINDINGS="$WORKDIR/verify-findings.sh"
write_fake_verify "$VERIFY_FINDINGS" 1 "FINDING gate3 something wrong"

writable_out="$(
  cd "$WORKDIR" || exit 2
  export DEPLOY_SNAPSHOT_CENSUS_SESSION="case4-writable"
  rm -f "$CENSUS_DIR/case4-writable.jsonl"
  # shellcheck source=/dev/null
  source "$LIB"
  deploy_findings_snapshot "$VERIFY_FINDINGS"
)"

mkdir -p "$WORKDIR/specs/.orchestration"
chmod 000 "$WORKDIR/specs/.orchestration"
unwritable_out="$(
  cd "$WORKDIR" || exit 2
  export DEPLOY_SNAPSHOT_CENSUS_SESSION="case4-unwritable"
  # shellcheck source=/dev/null
  source "$LIB"
  deploy_findings_snapshot "$VERIFY_FINDINGS"
)"
unwritable_rc=$?
chmod 755 "$WORKDIR/specs/.orchestration"

if [ "$writable_out" = "$unwritable_out" ] && [ "$unwritable_rc" -eq 0 ] && [ ! -f "$CENSUS_DIR/case4-unwritable.jsonl" ]; then
  common_test_pass "deploy_findings_snapshot: unwritable census directory is fail-open and silent; stdout byte-identical"
else
  common_test_fail "deploy_findings_snapshot: unwritable-directory case diverged (writable_out='$writable_out' unwritable_out='$unwritable_out' rc=$unwritable_rc)"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 5: the reader tolerates a malformed line rather than aborting.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
MALFORMED_FILE="$WORKDIR/malformed.jsonl"
{
  echo 'not valid json at all {{{'
  jq -n -c '{ts:"2026-01-01T00:00:00Z",site:"x",depth:"full",gate_selection:"all",wall_ms:10,pid:1,ppid:0,spawn_delta:0,loadavg:"0 0 0",session_id:"s"}'
} > "$MALFORMED_FILE"

reader_out="$(bash "$READER" "$MALFORMED_FILE" 2>&1)"
reader_rc=$?
if [ "$reader_rc" -eq 0 ] \
  && printf '%s\n' "$reader_out" | grep -q "malformed lines (tolerated, counted, not aborted on): 1" \
  && printf '%s\n' "$reader_out" | grep -q "entries total: 1"; then
  common_test_pass "report-battery-census.sh: tolerates a malformed line, counts it, still reports the well-formed row"
else
  common_test_fail "report-battery-census.sh: malformed-line tolerance case diverged (rc=$reader_rc)" "$reader_out"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 6 (leak-guard regression, found live during the before/after measurement): a caller-set
# DEPLOY_SNAPSHOT_CENSUS_SITE/_SESSION override must NOT be inherited by a NESTED
# deploy_findings_snapshot call triggered inside the subprocess this function invokes (e.g. a
# shell suite that itself calls this function against a fake script, the way
# test-deploy-baseline-lib.sh's own fixtures do) -- such a nested call must fall back to its own
# derivation/default, never silently inherit the outer call's site/session.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
NESTED_INNER="$WORKDIR/nested-inner.sh"
write_fake_verify "$NESTED_INNER" 0 "[verify-deploy] PASS -- 1 check(s), 0 failure(s)"
NESTED_OUTER="$WORKDIR/nested-outer.sh"
cat > "$NESTED_OUTER" << EOF
#!/usr/bin/env bash
source "$LIB"
deploy_findings_snapshot "$NESTED_INNER" >/dev/null
exit 0
EOF
chmod +x "$NESTED_OUTER"
(
  cd "$WORKDIR" || exit 2
  rm -f "$CENSUS_DIR/case6-outer.jsonl" "$CENSUS_DIR/unknown.jsonl"
  # shellcheck source=/dev/null
  source "$LIB"
  export DEPLOY_SNAPSHOT_CENSUS_SESSION="case6-outer"
  export DEPLOY_SNAPSHOT_CENSUS_SITE="case6-outer-site"
  deploy_findings_snapshot "$NESTED_OUTER" >/dev/null
)
case6_outer_lines="$(wc -l < "$CENSUS_DIR/case6-outer.jsonl" 2>/dev/null || echo 0)"
case6_outer_site="$(jq -r '.site' "$CENSUS_DIR/case6-outer.jsonl" 2>/dev/null)"
if [ "$case6_outer_lines" -eq 1 ] && [ "$case6_outer_site" = "case6-outer-site" ]; then
  common_test_pass "deploy_findings_snapshot: outer call's own row is correctly attributed, exactly once"
else
  common_test_fail "deploy_findings_snapshot: expected exactly 1 outer row with site=case6-outer-site, got $case6_outer_lines line(s), site='$case6_outer_site'"
fi
if [ ! -f "$CENSUS_DIR/case6-outer.jsonl" ] || [ "$(jq -s 'length' "$CENSUS_DIR/case6-outer.jsonl" 2>/dev/null)" -eq 1 ]; then
  common_test_pass "deploy_findings_snapshot: the nested inner call did NOT leak into the outer's own census file"
else
  common_test_fail "deploy_findings_snapshot: the nested call polluted the outer's census file: $(cat "$CENSUS_DIR/case6-outer.jsonl")"
fi
rm -f "$CENSUS_DIR/unknown.jsonl"

echo ""
echo "Results: $PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]

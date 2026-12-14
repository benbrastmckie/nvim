#!/usr/bin/env bash
# test-plan-cloud-target-harvest.sh - Fixture-driven regression suite for
# scripts/plan-cloud-target-harvest.sh, the harvester that collects a plan file's declared
# "Cloud Offload Target" entries into a deduplicated JSON array of
# {"repo","package","target"} objects.
#
# Cases (matching this task's Phase 3 plan tasks):
#   1. No "Cloud Offload Target" field anywhere in the plan returns `[]` with exit 0.
#   2. A single entry harvests correctly.
#   3. Several entries across several phases union and dedup (same entry named in two phases
#      collapses to one).
#   4. Colon-outside-bold punctuation form (`**Cloud Offload Target**:`).
#   5. Colon-inside-bold punctuation form (`**Cloud Offload Target:**`).
#   6. List-item-wrapped field form (`- **Cloud Offload Target**:` with indented entries).
#   7. A malformed entry (not exactly three non-empty pipe-separated components) is dropped with
#      a loud `>&2` warning, and the run still exits 0.
#   8. A missing plan-file argument exits non-zero.
#   9. A nonexistent plan-file path exits non-zero.
#   10. Field-independence: a plan declaring both "Files to modify" and "Cloud Offload Target" in
#       the same phase is harvested correctly and independently by each script, with no
#       cross-contamination in either direction.
#
# Structural model: common_test_pass()/common_test_fail()/common_test_info() helpers,
# PASSED/FAILED integer counters, mktemp -d workdir via common_test_workdir_init with an
# EXIT-trap cleanup, exit 0 all-pass / 1 any-fail / 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
HARVESTER="$SCRIPT_DIR/../plan-cloud-target-harvest.sh"
SCOPE_HARVESTER="$SCRIPT_DIR/../plan-file-scope-harvest.sh"

if [[ ! -f "$HARVESTER" ]]; then
  echo "ERROR: plan-cloud-target-harvest.sh not found at $HARVESTER" >&2
  exit 2
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required by this suite (to validate harvested JSON) and is not on PATH" >&2
  exit 2
fi

PASSED=0
FAILED=0

common_test_info "Driving harvester at: $HARVESTER"

common_test_workdir_init

assert_json_array_eq() {
  # $1 = actual JSON, $2 = expected JSON (both as compact arrays of objects), $3 = case label
  local actual="$1" expected="$2" label="$3"
  if ! echo "$actual" | jq -e 'type == "array"' >/dev/null 2>&1; then
    common_test_fail "$label: output is not a valid JSON array: $actual"
    return
  fi
  local norm_actual norm_expected
  norm_actual="$(echo "$actual" | jq -c 'sort')"
  norm_expected="$(echo "$expected" | jq -c 'sort')"
  if [[ "$norm_actual" == "$norm_expected" ]]; then
    common_test_pass "$label: harvested set matches expected ($norm_expected)"
  else
    common_test_fail "$label: expected $norm_expected, got $norm_actual"
  fi
}

# ── Case 1: no field at all ──────────────────────────────────────────────────────────────────
FIXTURE_1="$WORKDIR/case1.md"
cat > "$FIXTURE_1" << 'EOF'
### Phase 1: Example [NOT STARTED]

**Files to modify**:
- `scripts/foo.sh`

**Verification**:
- ok
EOF
OUT_1="$(bash "$HARVESTER" "$FIXTURE_1" 2>/dev/null)"
RC_1=$?
if [[ "$RC_1" -ne 0 ]]; then
  common_test_fail "Case 1 (no field): expected exit 0, got $RC_1"
else
  assert_json_array_eq "$OUT_1" '[]' "Case 1 (no field at all)"
fi

# ── Case 2: a single entry ───────────────────────────────────────────────────────────────────
FIXTURE_2="$WORKDIR/case2.md"
cat > "$FIXTURE_2" << 'EOF'
### Phase 1: Example [NOT STARTED]

**Cloud Offload Target**:
- `repoA | PackageA | TargetA`

**Verification**:
- ok
EOF
OUT_2="$(bash "$HARVESTER" "$FIXTURE_2" 2>/dev/null)"
assert_json_array_eq "$OUT_2" '[{"repo":"repoA","package":"PackageA","target":"TargetA"}]' "Case 2 (single entry)"

# ── Case 3: several entries across several phases, union and dedup ──────────────────────────
FIXTURE_3="$WORKDIR/case3.md"
cat > "$FIXTURE_3" << 'EOF'
### Phase 1: Example [NOT STARTED]

**Cloud Offload Target**:
- `repoA | PackageA | TargetA`
- `repoB | PackageB | TargetB`

**Verification**:
- ok

### Phase 2: Example2 [NOT STARTED]

**Cloud Offload Target**:
- `repoA | PackageA | TargetA`
- `repoC | PackageC | TargetC`

**Verification**:
- ok
EOF
OUT_3="$(bash "$HARVESTER" "$FIXTURE_3" 2>/dev/null)"
assert_json_array_eq "$OUT_3" \
  '[{"repo":"repoA","package":"PackageA","target":"TargetA"},{"repo":"repoB","package":"PackageB","target":"TargetB"},{"repo":"repoC","package":"PackageC","target":"TargetC"}]' \
  "Case 3 (multi-phase union and dedup)"

# ── Case 4: colon-outside-bold punctuation form ──────────────────────────────────────────────
FIXTURE_4="$WORKDIR/case4.md"
cat > "$FIXTURE_4" << 'EOF'
### Phase 1: Example [NOT STARTED]

**Cloud Offload Target**:
- `repoD | PackageD | TargetD`

**Verification**:
- ok
EOF
OUT_4="$(bash "$HARVESTER" "$FIXTURE_4" 2>/dev/null)"
assert_json_array_eq "$OUT_4" '[{"repo":"repoD","package":"PackageD","target":"TargetD"}]' "Case 4 (colon-outside-bold form)"

# ── Case 5: colon-inside-bold punctuation form ───────────────────────────────────────────────
FIXTURE_5="$WORKDIR/case5.md"
cat > "$FIXTURE_5" << 'EOF'
### Phase 1: Example [NOT STARTED]

**Cloud Offload Target:**
- `repoE | PackageE | TargetE`

**Verification**:
- ok
EOF
OUT_5="$(bash "$HARVESTER" "$FIXTURE_5" 2>/dev/null)"
assert_json_array_eq "$OUT_5" '[{"repo":"repoE","package":"PackageE","target":"TargetE"}]' "Case 5 (colon-inside-bold form)"

# ── Case 6: list-item-wrapped field form ─────────────────────────────────────────────────────
FIXTURE_6="$WORKDIR/case6.md"
cat > "$FIXTURE_6" << 'EOF'
### Phase 1: Example [NOT STARTED]

- **Cloud Offload Target**:
  - `repoF | PackageF | TargetF`
  - `repoG | PackageG | TargetG`

- **Verification**:
  - ok
EOF
OUT_6="$(bash "$HARVESTER" "$FIXTURE_6" 2>/dev/null)"
assert_json_array_eq "$OUT_6" \
  '[{"repo":"repoF","package":"PackageF","target":"TargetF"},{"repo":"repoG","package":"PackageG","target":"TargetG"}]' \
  "Case 6 (list-item-wrapped header form)"

# ── Case 7: malformed entry dropped with loud warning, exit still 0 ─────────────────────────
FIXTURE_7="$WORKDIR/case7.md"
cat > "$FIXTURE_7" << 'EOF'
### Phase 1: Example [NOT STARTED]

**Cloud Offload Target**:
- `repoH | PackageH | TargetH`
- `onlytwo | parts`
- `one`

**Verification**:
- ok
EOF
OUT_7="$(bash "$HARVESTER" "$FIXTURE_7" 2>"$WORKDIR/case7.stderr")"
RC_7=$?
if [[ "$RC_7" -ne 0 ]]; then
  common_test_fail "Case 7 (malformed entry): expected exit 0 despite malformed entries, got $RC_7"
else
  assert_json_array_eq "$OUT_7" '[{"repo":"repoH","package":"PackageH","target":"TargetH"}]' "Case 7 (malformed entries dropped, good entry survives)"
fi
if grep -q "WARNING" "$WORKDIR/case7.stderr" 2>/dev/null; then
  common_test_pass "Case 7: malformed entries produced a loud WARNING on stderr"
else
  common_test_fail "Case 7: expected a WARNING on stderr for malformed entries, found none" "$(cat "$WORKDIR/case7.stderr" 2>/dev/null)"
fi

# ── Case 8: missing argument exits non-zero ──────────────────────────────────────────────────
bash "$HARVESTER" >/dev/null 2>&1
RC_8=$?
if [[ "$RC_8" -ne 0 ]]; then
  common_test_pass "Case 8 (missing argument): exited non-zero ($RC_8) as expected"
else
  common_test_fail "Case 8 (missing argument): expected non-zero exit, got 0"
fi

# ── Case 9: nonexistent plan-file path exits non-zero ────────────────────────────────────────
bash "$HARVESTER" "$WORKDIR/does-not-exist.md" >/dev/null 2>&1
RC_9=$?
if [[ "$RC_9" -ne 0 ]]; then
  common_test_pass "Case 9 (missing file): exited non-zero ($RC_9) as expected"
else
  common_test_fail "Case 9 (missing file): expected non-zero exit, got 0"
fi

# ── Case 10: field-independence against plan-file-scope-harvest.sh ─────────────────────────
FIXTURE_10="$WORKDIR/case10.md"
cat > "$FIXTURE_10" << 'EOF'
### Phase 1: Example [NOT STARTED]

**Files to modify**:
- `a/b.sh` - does something
- `c/d.md`

**Cloud Offload Target**:
- `repoI | PackageI | TargetI`

**Verification**:
- ok
EOF
OUT_10_CLOUD="$(bash "$HARVESTER" "$FIXTURE_10" 2>/dev/null)"
assert_json_array_eq "$OUT_10_CLOUD" '[{"repo":"repoI","package":"PackageI","target":"TargetI"}]' "Case 10a (cloud harvest unaffected by sibling Files to modify field)"

if [[ -f "$SCOPE_HARVESTER" ]]; then
  OUT_10_SCOPE="$(bash "$SCOPE_HARVESTER" "$FIXTURE_10" 2>/dev/null)"
  norm_scope="$(echo "$OUT_10_SCOPE" | jq -c 'sort' 2>/dev/null)"
  norm_expected_scope='["a/b.sh","c/d.md"]'
  if [[ "$norm_scope" == "$norm_expected_scope" ]]; then
    common_test_pass "Case 10b (Files to modify harvest unaffected by sibling Cloud Offload Target field)"
  else
    common_test_fail "Case 10b: expected $norm_expected_scope, got $norm_scope"
  fi
else
  common_test_info "Case 10b skipped: plan-file-scope-harvest.sh not found at $SCOPE_HARVESTER"
fi

echo ""
echo "=== Summary ==="
echo "Passed: $PASSED"
echo "Failed: $FAILED"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0

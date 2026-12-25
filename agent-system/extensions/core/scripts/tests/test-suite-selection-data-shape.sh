#!/usr/bin/env bash
# test-suite-selection-data-shape.sh - Static shape suite for the two REAL, checked-in
# scripts/tests/suite-selection-map.data and scripts/tests/suite-selection-noclass.data files
# (never synthetic fixtures for the shape assertions themselves -- the whole point is to pin the
# actual checked-in rows' shape).
#
# THREE ASSERTIONS, run against each real file:
#   (i)   every non-comment, non-blank row has exactly three TAB-separated fields.
#   (ii)  every basename named in the row's middle field (`suites` for map.data, `lints` for
#         noclass.data; comma-separated, possibly several per row) exists on disk at either
#         scripts/tests/<name> or scripts/<name>.
#   (iii) every middle field is non-empty -- the one inertness condition
#         scripts/verify-touched.sh's own preflight does NOT catch, because an empty middle
#         field still parses as exactly three fields (two TABs, three segments, the middle one
#         zero-length). An inert noclass row silently falls every matching path through to OWED
#         (scripts/lib/unmapped-fallback-lib.sh's `_umf_noclass_lookup` returns the empty string
#         and `unmapped_fallback_classify`'s `[ -n ... ]` test then treats it as no row at all),
#         which looks like a declaration but behaves like nothing was declared.
#
# BOTH POLARITIES exercised per malformation class, against a MUTABLE COPY of each real file
# (never the real file itself): each class, injected alone, is confirmed to flip the check from
# PASS to FAIL, and removing it is confirmed to flip it back to PASS. The three malformation
# classes: (1) a two-field row (missing the reason field entirely); (2) a three-field row naming
# a suite/lint that does not exist anywhere on disk; (3) (noclass.data only) a three-field row
# with an empty middle field.
#
# DELIBERATELY NOT ASSERTED: that no row is already resolved by the default backend (the
# existing scripts/verify-touched.sh row in suite-selection-map.data is a documented, deliberate
# restatement of a working basename pairing -- asserting "no row restates a working pairing"
# would be red on arrival against that pre-existing row). This is a deliberate omission, not an
# oversight.
#
# Uses common_test_pass/common_test_fail/common_test_info directly (shape (b) of
# lint-test-harness-adoption.sh), never local pass()/fail()/info() definitions. Kept `unit`-safe:
# names none of the three heavyweight corpus-runner tool basenames anywhere, including comments.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

# shellcheck source=/dev/null
source "$SCRIPT_DIR/../lib/unmapped-fallback-lib.sh"
COVERED_BY_GATE_SENTINEL="${UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL:-__COVERED_BY_PROJECT_GATE__}"

if [ -z "$REPO_ROOT" ]; then
  echo "ERROR: test-suite-selection-data-shape.sh: could not resolve repo root from $SCRIPT_DIR" >&2
  exit 2
fi

MAP_DATA="$SCRIPT_DIR/suite-selection-map.data"
NOCLASS_DATA="$SCRIPT_DIR/suite-selection-noclass.data"

if [ ! -f "$MAP_DATA" ] || [ ! -f "$NOCLASS_DATA" ]; then
  echo "ERROR: test-suite-selection-data-shape.sh: expected both data files under $SCRIPT_DIR" >&2
  exit 2
fi

PASSED=0
FAILED=0

common_test_workdir_init

# ─── check_shape <file> <field_label> -- stdout: nothing on success; one line per violation on
# failure. Return code: 0 all rows well-shaped, 1 at least one violation. Pure read-only check,
# no mutation. ───────────────────────────────────────────────────────────────────────────────
check_shape() {
  local file="$1"
  local field_label="$2"
  local lineno=0
  local violations=0
  local glob middle field_count name found
  local reason

  # reason is read only to keep `middle` from absorbing the rest of the line; the shape check
  # never needs its content.
  # shellcheck disable=SC2034
  while IFS=$'\t' read -r glob middle reason || [ -n "${glob:-}" ]; do
    lineno=$((lineno + 1))
    case "$glob" in
      ""|"#"*) continue ;;
    esac

    # Field count: re-split the ORIGINAL raw line on TAB (never the three already-split
    # variables re-joined -- that always yields exactly 3 fields regardless of the source row's
    # real shape, which would silently hide a 2-field or 4-field row).
    local raw_line
    raw_line="$(sed -n "${lineno}p" "$file")"
    field_count="$(awk -F'\t' '{print NF}' <<< "$raw_line")"

    if [ "$field_count" -ne 3 ]; then
      echo "  line $lineno: expected 3 TAB-separated fields, found $field_count: $raw_line"
      violations=$((violations + 1))
      continue
    fi

    if [ -z "$middle" ]; then
      echo "  line $lineno: $field_label field is empty (inert -- falls through to OWED, never a real zero-suite declaration): $raw_line"
      violations=$((violations + 1))
      continue
    fi

    # The reserved COVERED-BY-GATE sentinel, when it is the ENTIRE lints field, is a correct
    # declaration (disposition (d), unmapped-fallback-lib.sh), never a suite/lint basename --
    # exempt it from the existence loop below. Only the "lints" column has a sentinel concept;
    # "suites" (map.data) does not, so this never applies there. A row MIXING the sentinel with
    # a real basename does NOT match this exact-equality test and falls through to the ordinary
    # existence loop, where the sentinel token itself fails existence and the row is rejected.
    if [ "$field_label" = "lints" ] && [ "$middle" = "$COVERED_BY_GATE_SENTINEL" ]; then
      continue
    fi

    while IFS= read -r name; do
      [ -n "$name" ] || continue
      found=0
      [ -f "$SCRIPT_DIR/$name" ] && found=1
      [ -f "$SCRIPT_DIR/../$name" ] && found=1
      if [ "$found" -eq 0 ]; then
        echo "  line $lineno: named $field_label '$name' not found at scripts/tests/$name or scripts/$name: $raw_line"
        violations=$((violations + 1))
      fi
    done < <(printf '%s\n' "$middle" | tr ',' '\n')
  done < "$file"

  [ "$violations" -eq 0 ]
}

# ─── Case (i)-(iii): both real files, as checked in, must be perfectly well-shaped today ──────
if out="$(check_shape "$MAP_DATA" "suites")"; then
  common_test_pass "suite-selection-map.data: every row well-shaped (3 fields, every named suite exists, middle field non-empty)"
else
  common_test_fail "suite-selection-map.data: shape violation(s) found" "$out"
fi

if out="$(check_shape "$NOCLASS_DATA" "lints")"; then
  common_test_pass "suite-selection-noclass.data: every row well-shaped (3 fields, every named suite exists, middle field non-empty)"
else
  common_test_fail "suite-selection-noclass.data: shape violation(s) found" "$out"
fi

# ─── Both polarities, per malformation class, against a mutable copy ───────────────────────────
run_polarity_case() {
  local desc="$1"
  local src="$2"
  local field_label="$3"
  local bad_row="$4"
  local copy
  copy="$WORKDIR/$(basename "$src").$$.tmp"

  cp "$src" "$copy"
  printf '%s\n' "$bad_row" >> "$copy"
  if check_shape "$copy" "$field_label" >/dev/null 2>&1; then
    common_test_fail "$desc: injecting the malformed row did NOT flip the check to FAIL (expected a violation)"
  else
    common_test_pass "$desc: injecting the malformed row flips the check to FAIL, as expected"
  fi

  # Remove the injected row and confirm the check passes again (same content as the real file).
  rm -f "$copy"
  cp "$src" "$copy"
  if check_shape "$copy" "$field_label" >/dev/null 2>&1; then
    common_test_pass "$desc: removing the malformed row flips the check back to PASS"
  else
    common_test_fail "$desc: removing the malformed row did NOT restore a PASS (unexpected -- the unmodified real file should already be well-shaped)"
  fi
  rm -f "$copy"
}

run_polarity_case "two-field row (map.data)" "$MAP_DATA" "suites" \
  $'agent-system/extensions/core/scripts/does-not-exist.sh\ttest-verify-touched.sh'

run_polarity_case "nonexistent-suite row (map.data)" "$MAP_DATA" "suites" \
  $'agent-system/extensions/core/scripts/does-not-exist.sh\ttest-this-suite-does-not-exist-anywhere.sh\tfixture malformation'

run_polarity_case "two-field row (noclass.data)" "$NOCLASS_DATA" "lints" \
  $'agent-system/extensions/*/does-not-exist/*.md\ttest-lint-agent-contracts.sh'

run_polarity_case "nonexistent-lint row (noclass.data)" "$NOCLASS_DATA" "lints" \
  $'agent-system/extensions/*/does-not-exist/*.md\ttest-this-lint-does-not-exist-anywhere.sh\tfixture malformation'

run_polarity_case "empty-lints row (noclass.data)" "$NOCLASS_DATA" "lints" \
  $'agent-system/extensions/*/does-not-exist/*.md\t\tfixture malformation: inert empty lints field'

# ─── Sentinel polarities (noclass.data only): the COVERED-BY-GATE sentinel is a CORRECT
# declaration, not a malformation -- a sentinel-only row must be ACCEPTED, and a row mixing it
# with a real basename must be REJECTED (the sentinel must be the entire field). ───────────────
sentinel_accept_copy="$WORKDIR/$(basename "$NOCLASS_DATA").sentinel-accept.$$.tmp"
cp "$NOCLASS_DATA" "$sentinel_accept_copy"
printf '%s\n' "agent-system/extensions/*/does-not-exist/sentinel-accept/*.lean	${COVERED_BY_GATE_SENTINEL}	fixture: covered-by-gate sentinel row, covering gate is lake build" \
  >> "$sentinel_accept_copy"
if out="$(check_shape "$sentinel_accept_copy" "lints")"; then
  common_test_pass "sentinel row (noclass.data): a lints field that is exactly the sentinel is accepted, not flagged as a nonexistent suite"
else
  common_test_fail "sentinel row (noclass.data): a correct sentinel-only row was rejected" "$out"
fi
rm -f "$sentinel_accept_copy"

sentinel_mixed_copy="$WORKDIR/$(basename "$NOCLASS_DATA").sentinel-mixed.$$.tmp"
cp "$NOCLASS_DATA" "$sentinel_mixed_copy"
printf '%s\n' "agent-system/extensions/*/does-not-exist/sentinel-mixed/*.lean	${COVERED_BY_GATE_SENTINEL},test-verify-touched.sh	fixture malformation: sentinel mixed with a real basename must be refused" \
  >> "$sentinel_mixed_copy"
if out="$(check_shape "$sentinel_mixed_copy" "lints")"; then
  common_test_fail "sentinel-mixed row (noclass.data): mixing the sentinel with a real basename was NOT rejected (expected a violation)"
else
  common_test_pass "sentinel-mixed row (noclass.data): mixing the sentinel with a real basename is rejected"
fi
rm -f "$sentinel_mixed_copy"

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

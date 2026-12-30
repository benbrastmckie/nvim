#!/usr/bin/env bash
# test-unmapped-fallback-lib.sh - Narrow, fixture-driven suite for
# scripts/lib/unmapped-fallback-lib.sh's three public functions.
#
# The library's two load-bearing invariants are asserted here directly, because a regression in
# either silently weakens verification coverage rather than failing loudly:
#
#   NEVER SILENT  -- every input path produces exactly one classification line. A path that
#                    vanished between input and output would be an unmapped path nobody pays for.
#   OWED IS NEVER FORGIVEN -- an owed row is appended, never deleted, and never duplicated while
#                    an OPEN row for the same path exists. The only sanctioned mutation is the
#                    discharge stamp, which belongs to the batch gate and is not exercised here.
#
# Fixtures use a per-case $WORKDIR task dir and a planted noclass data file steered through
# UNMAPPED_FALLBACK_NOCLASS_DATA, so the suite never reads the real checked-in data file (whose
# rows are expected to change) and never writes real task state.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
LIB_UNDER_TEST="$(common_test_resolve_subject "unmapped-fallback-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/unmapped-fallback-lib.sh" \
  "$SCRIPT_DIR/../lib/unmapped-fallback-lib.sh")" || exit 2
common_test_declare_subject "$LIB_UNDER_TEST"

PASSED=0
FAILED=0
common_test_workdir_init

# shellcheck source=/dev/null
source "$LIB_UNDER_TEST"

if ! command -v jq >/dev/null 2>&1; then
  common_test_info "jq unavailable; owed-record cases would exercise only the fail-open warning path"
fi

# A planted noclass fixture: TAB-separated <glob> <lints> <reason>.
NOCLASS="${WORKDIR}/noclass.data"
printf '%s\n' \
  '# comment row must be skipped' \
  '' \
  'docs/*.md	lint-markdown.sh	prose under docs cannot change a suite verdict' \
  '*.txt	lint-trailing-whitespace.sh,lint-eol.sh	records file read only by corpus-wide lints' \
  'specs/**	lint-records.sh	task records' \
  "*.lean	${UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL}	covered by the phase's own mandatory lake build" \
  "*.fixturelog	${UNMAPPED_FALLBACK_NO_GATE_SENTINEL}	no suite and no gate in this fixture reads a .fixturelog file at all" \
  "*.mixedfixture	${UNMAPPED_FALLBACK_NO_GATE_SENTINEL},lint-markdown.sh	a MIXED row: the no-gate sentinel beside a real basename" \
  > "$NOCLASS"
export UNMAPPED_FALLBACK_NOCLASS_DATA="$NOCLASS"

owed_file() { printf '%s\n' "$1/records/full-sweep-owed.jsonl"; }

# --- unmapped_fallback_cost_class -------------------------------------------------------------

out="$(unmapped_fallback_cost_class)"; rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "free" ]; then
  common_test_pass "cost_class: defaults to 'free'"
else
  common_test_fail "cost_class: defaults to 'free' (got rc=$rc out='$out')"
fi

out="$(UNMAPPED_FALLBACK_COST_CLASS=cheap bash -c \
  'source "$1"; unmapped_fallback_cost_class' _ "$LIB_UNDER_TEST")"
if [ "$out" = "cheap" ]; then
  common_test_pass "cost_class: honours an inherited UNMAPPED_FALLBACK_COST_CLASS override"
else
  common_test_fail "cost_class: override not honoured (got '$out')"
fi

# --- unmapped_fallback_classify: NO-SUITE-BY-CLASS --------------------------------------------

task_dir="${WORKDIR}/t-class"; mkdir -p "$task_dir"
out="$(unmapped_fallback_classify "$task_dir" sess_x 1 "docs/guide.md")"; rc=$?
expected="$(printf 'NO-SUITE-BY-CLASS\tdocs/guide.md\tlint-markdown.sh')"
if [ "$rc" -eq 0 ] && [ "$out" = "$expected" ]; then
  common_test_pass "classify: a class-matched path yields NO-SUITE-BY-CLASS with its lints"
else
  common_test_fail "classify: class-matched path (rc=$rc)"
  common_test_info "expected: $(printf '%q' "$expected")"
  common_test_info "actual:   $(printf '%q' "$out")"
fi

if [ ! -f "$(owed_file "$task_dir")" ]; then
  common_test_pass "classify: a NO-SUITE-BY-CLASS path writes NO owed record"
else
  common_test_fail "classify: a NO-SUITE-BY-CLASS path wrote an owed record it does not owe"
fi

out="$(unmapped_fallback_classify "$task_dir" sess_x 1 "notes.txt")"
expected="$(printf 'NO-SUITE-BY-CLASS\tnotes.txt\tlint-trailing-whitespace.sh,lint-eol.sh')"
if [ "$out" = "$expected" ]; then
  common_test_pass "classify: multi-lint class row returns the full comma-separated list"
else
  common_test_fail "classify: multi-lint class row"
  common_test_info "actual: $(printf '%q' "$out")"
fi

out="$(unmapped_fallback_classify "$task_dir" sess_x 1 "# comment row must be skipped")"
case "$out" in
  OWED*) common_test_pass "classify: a '#' row is a comment, never a matchable glob" ;;
  *) common_test_fail "classify: a '#' comment row was treated as a glob"; common_test_info "actual: $(printf '%q' "$out")" ;;
esac

# --- unmapped_fallback_classify: COVERED-BY-GATE (disposition (d)) ----------------------------

# Fixture path basenames here are deliberately FICTIONAL, never the real Lean filenames this
# task's own production row is measured against (the suite-selection-lib.sh stratum (b) grep
# pairs on a touched path's bare BASENAME against every real test-*.sh file's own TEXT content --
# reusing a real measurement filename here would plant an accidental basename-collision SELECT
# pairing that contaminates the real `verify-touched.sh` measurement over that real filename).
cbg_task_dir="${WORKDIR}/t-covered"; mkdir -p "$cbg_task_dir"
out="$(unmapped_fallback_classify "$cbg_task_dir" sess_cbg 1 "FixtureCoveredByGate.lean")"; rc=$?
expected="$(printf 'COVERED-BY-GATE\tFixtureCoveredByGate.lean\t%s' "covered by the phase's own mandatory lake build")"
if [ "$rc" -eq 0 ] && [ "$out" = "$expected" ]; then
  common_test_pass "classify: a sentinel-matched path yields COVERED-BY-GATE with the row's reason"
else
  common_test_fail "classify: sentinel-matched path (rc=$rc)"
  common_test_info "expected: $(printf '%q' "$expected")"
  common_test_info "actual:   $(printf '%q' "$out")"
fi

if [ ! -f "$(owed_file "$cbg_task_dir")" ]; then
  common_test_pass "classify: a COVERED-BY-GATE path writes NO owed record (never owed)"
else
  common_test_fail "classify: a COVERED-BY-GATE path wrote an owed record it does not owe"
fi

out="$(unmapped_fallback_classify "$cbg_task_dir" sess_cbg 1 "fixtures/nested/FixtureNested.lean")"
case "$out" in
  COVERED-BY-GATE*) common_test_pass "classify: '*.lean' glob crosses '/' and still classifies COVERED-BY-GATE" ;;
  *) common_test_fail "classify: nested .lean path did not classify COVERED-BY-GATE"; common_test_info "actual: $(printf '%q' "$out")" ;;
esac

# --- unmapped_fallback_classify: NO-GATE-BY-CLASS (disposition (e)) ---------------------------

ngc_task_dir="${WORKDIR}/t-no-gate"; mkdir -p "$ngc_task_dir"
out="$(unmapped_fallback_classify "$ngc_task_dir" sess_ngc 1 "build/output.fixturelog")"; rc=$?
expected="$(printf 'NO-GATE-BY-CLASS\tbuild/output.fixturelog\t%s' "no suite and no gate in this fixture reads a .fixturelog file at all")"
if [ "$rc" -eq 0 ] && [ "$out" = "$expected" ]; then
  common_test_pass "classify: a no-gate-sentinel-matched path yields NO-GATE-BY-CLASS with the row's reason"
else
  common_test_fail "classify: no-gate-sentinel-matched path (rc=$rc)"
  common_test_info "expected: $(printf '%q' "$expected")"
  common_test_info "actual:   $(printf '%q' "$out")"
fi

# The load-bearing property of (e): a class with no gate is RECORDED as having none, never
# carried as a standing debt. If this regresses, the owed ledger silently refills.
if [ ! -f "$(owed_file "$ngc_task_dir")" ]; then
  common_test_pass "classify: a NO-GATE-BY-CLASS path writes NO owed record (never owed)"
else
  common_test_fail "classify: a NO-GATE-BY-CLASS path wrote an owed record it does not owe"
  common_test_info "rows: $(cat "$(owed_file "$ngc_task_dir")")"
fi

# (e) and (d) are reported under DISTINCT tags -- collapsing them would make a no-coverage
# record read as coverage to every downstream reader.
ngc_out="$(unmapped_fallback_classify "$ngc_task_dir" sess_ngc 1 "a.fixturelog")"
cbg_out="$(unmapped_fallback_classify "$ngc_task_dir" sess_ngc 1 "a.lean")"
if [ "$(printf '%s' "$ngc_out" | cut -f1)" = "NO-GATE-BY-CLASS" ] \
   && [ "$(printf '%s' "$cbg_out" | cut -f1)" = "COVERED-BY-GATE" ]; then
  common_test_pass "classify: (e) and (d) carry distinct tags (a no-gate record never reads as coverage)"
else
  common_test_fail "classify: (e)/(d) tags collapsed"
  common_test_info "no-gate: $(printf '%q' "$ngc_out") covered: $(printf '%q' "$cbg_out")"
fi

# A MIXED row (sentinel beside a real basename) is NOT honoured as (e) by this library -- it
# falls through to the ordinary NO-SUITE-BY-CLASS branch, which is precisely what makes
# verify-touched.sh's preflight the SINGLE enforcement point that refuses such a row (that
# refusal itself is asserted in test-verify-touched.sh, not here).
out="$(unmapped_fallback_classify "$ngc_task_dir" sess_ngc 1 "thing.mixedfixture")"
case "$(printf '%s' "$out" | cut -f1)" in
  NO-GATE-BY-CLASS)
    common_test_fail "classify: a MIXED row was half-honoured as disposition (e)"
    common_test_info "actual: $(printf '%q' "$out")" ;;
  *)
    common_test_pass "classify: a MIXED sentinel row is never honoured as (e) (preflight is the single refusal point)" ;;
esac

# --- unmapped_fallback_class_census -----------------------------------------------------------

census_root="${WORKDIR}/census-repo"
mkdir -p "${census_root}/specs/201_alpha/records" "${census_root}/specs/202_beta/records" \
         "${census_root}/specs/archive/099_old/records" "${census_root}/src"
printf '%s\n' \
  '{"path":"docs/a.md","reason":"r","session_id":"s","dispatch_seq":1,"recorded_ts":"2026-01-01T00:00:00Z","discharged_ts":null}' \
  '{"path":"docs/b.md","reason":"r","session_id":"s","dispatch_seq":1,"recorded_ts":"2026-01-01T00:00:00Z","discharged_ts":null}' \
  '{"path":"tool.fixturelog","reason":"r","session_id":"s","dispatch_seq":1,"recorded_ts":"2026-01-01T00:00:00Z","discharged_ts":null}' \
  '{"path":"already/paid.md","reason":"r","session_id":"s","dispatch_seq":1,"recorded_ts":"2026-01-01T00:00:00Z","discharged_ts":"2026-02-02T00:00:00Z"}' \
  > "${census_root}/specs/201_alpha/records/full-sweep-owed.jsonl"
printf '%s\n' \
  '{"path":"script.unknownext","reason":"r","session_id":"s","dispatch_seq":1,"recorded_ts":"2026-01-01T00:00:00Z","discharged_ts":null}' \
  > "${census_root}/specs/202_beta/records/full-sweep-owed.jsonl"
# An ARCHIVED task's ledger must NOT be counted: specs/*/ deliberately does not reach
# specs/archive/<task>/, because an archived task is closed and its ledger is history.
printf '%s\n' \
  '{"path":"ancient/thing.archivedext","reason":"r","session_id":"s","dispatch_seq":1,"recorded_ts":"2026-01-01T00:00:00Z","discharged_ts":null}' \
  > "${census_root}/specs/archive/099_old/records/full-sweep-owed.jsonl"
: > "${census_root}/src/tree-only.treeext"

if command -v jq >/dev/null 2>&1; then
  census_out="$(unmapped_fallback_class_census "$census_root")"; rc=$?

  if [ "$rc" -eq 0 ] && [ -n "$census_out" ]; then
    common_test_pass "census: returns 0 and emits output for a fixture repository"
  else
    common_test_fail "census: empty output or non-zero rc (rc=$rc)"
  fi

  # Every line is exactly three TAB-separated fields.
  bad_shape="$(printf '%s\n' "$census_out" | awk -F'\t' 'NF != 3 {print; exit}')"
  if [ -z "$bad_shape" ]; then
    common_test_pass "census: every line is exactly 3 TAB-separated fields"
  else
    common_test_fail "census: a line is not 3 TAB-separated fields: $(printf '%q' "$bad_shape")"
  fi

  got_md="$(printf '%s\n' "$census_out" | awk -F'\t' '$1 == ".md" {print $2}')"
  if [ "$got_md" = "2" ]; then
    common_test_pass "census: counts only OPEN rows for a class (.md == 2, the discharged row excluded)"
  else
    common_test_fail "census: expected .md open count 2, got '${got_md}'"
  fi

  got_unknown="$(printf '%s\n' "$census_out" | awk -F'\t' '$1 == ".unknownext" {print $2}')"
  if [ "$got_unknown" = "1" ]; then
    common_test_pass "census: enumerates classes across MULTIPLE task directories' ledgers"
  else
    common_test_fail "census: expected .unknownext open count 1, got '${got_unknown}'"
  fi

  if ! printf '%s\n' "$census_out" | awk -F'\t' '$1 == ".archivedext"' | grep -q .; then
    common_test_pass "census: an ARCHIVED task's ledger is not counted (specs/*/ never reaches specs/archive/<task>/)"
  else
    common_test_fail "census: an archived task's ledger leaked into the census"
  fi

  got_tree="$(printf '%s\n' "$census_out" | awk -F'\t' '$1 == ".treeext" {print $2}')"
  if [ "$got_tree" = "0" ]; then
    common_test_pass "census: a class present only in the working tree is reported with a 0 open count"
  else
    common_test_fail "census: expected .treeext open count 0, got '${got_tree}'"
  fi

  got_disp="$(printf '%s\n' "$census_out" | awk -F'\t' '$1 == ".fixturelog" {print $3}')"
  if [ "$got_disp" = "NO-GATE-BY-CLASS" ]; then
    common_test_pass "census: reports the no-gate sentinel's own disposition for a declared class"
  else
    common_test_fail "census: expected .fixturelog disposition NO-GATE-BY-CLASS, got '${got_disp}'"
  fi

  got_disp="$(printf '%s\n' "$census_out" | awk -F'\t' '$1 == ".unknownext" {print $3}')"
  if [ "$got_disp" = "UNDECLARED" ]; then
    common_test_pass "census: an undeclared class carrying open rows reports UNDECLARED (never silently 'covered')"
  else
    common_test_fail "census: expected .unknownext disposition UNDECLARED, got '${got_disp}'"
  fi

  # Read-only: the census must not create, mutate, or discharge anything.
  before="$(find "$census_root" -type f | sort | xargs md5sum 2>/dev/null | md5sum)"
  unmapped_fallback_class_census "$census_root" >/dev/null
  after="$(find "$census_root" -type f | sort | xargs md5sum 2>/dev/null | md5sum)"
  if [ "$before" = "$after" ]; then
    common_test_pass "census: is read-only (no file created, mutated, or discharged)"
  else
    common_test_fail "census: mutated the fixture repository"
  fi
fi

# --- unmapped_fallback_classify: OWED ---------------------------------------------------------

task_dir="${WORKDIR}/t-owed"; mkdir -p "$task_dir"
out="$(unmapped_fallback_classify "$task_dir" sess_owed 7 "AGENTS.md")"; rc=$?
case "$out" in
  "OWED	AGENTS.md	"*) common_test_pass "classify: an unmatched path yields OWED with a stated reason" ;;
  *) common_test_fail "classify: unmatched path (rc=$rc)"; common_test_info "actual: $(printf '%q' "$out")" ;;
esac

case "$out" in
  *"--cost-class free"*) common_test_pass "classify: the OWED reason names the cost-class fallback set it ran" ;;
  *) common_test_fail "classify: OWED reason does not name the fallback set" ;;
esac

if command -v jq >/dev/null 2>&1; then
  f="$(owed_file "$task_dir")"
  if [ -f "$f" ] && [ "$(wc -l < "$f")" -eq 1 ]; then
    common_test_pass "classify: an OWED path appends exactly one owed row"
  else
    common_test_fail "classify: expected exactly one owed row, found $( [ -f "$f" ] && wc -l < "$f" || echo 0)"
  fi

  row="$(head -1 "$f")"
  if echo "$row" | jq -e '.path == "AGENTS.md" and .session_id == "sess_owed" and .dispatch_seq == 7 and .discharged_ts == null and (.recorded_ts | type == "string")' >/dev/null 2>&1; then
    common_test_pass "classify: the owed row carries path/session/dispatch_seq, open discharge, and a timestamp"
  else
    common_test_fail "classify: owed row field shape"
    common_test_info "row: $row"
  fi

  # Idempotence: re-classifying the same path while an OPEN row exists must not duplicate it.
  unmapped_fallback_classify "$task_dir" sess_owed 8 "AGENTS.md" >/dev/null
  if [ "$(wc -l < "$f")" -eq 1 ]; then
    common_test_pass "classify: re-classifying a path with an OPEN row is a no-op (no duplicate)"
  else
    common_test_fail "classify: re-classification duplicated an OPEN owed row ($(wc -l < "$f") rows)"
  fi

  # A DISCHARGED row must not suppress a fresh owed row for the same path: the debt recurs.
  jq -c '.discharged_ts = "2026-01-01T00:00:00Z"' "$f" > "${f}.tmp" && mv "${f}.tmp" "$f"
  unmapped_fallback_classify "$task_dir" sess_owed 9 "AGENTS.md" >/dev/null
  if [ "$(wc -l < "$f")" -eq 2 ]; then
    common_test_pass "classify: a path whose only row is DISCHARGED earns a new owed row"
  else
    common_test_fail "classify: discharged row did not permit a fresh owed row ($(wc -l < "$f") rows)"
  fi

  # Append-only: nothing above may have removed the discharged row.
  if [ "$(jq -s '[.[] | select(.discharged_ts != null)] | length' "$f")" -eq 1 ]; then
    common_test_pass "classify: owed records are append-only (the discharged row survives)"
  else
    common_test_fail "classify: the discharged row was mutated or removed"
  fi

  # record_owed creates records/ when absent.
  fresh="${WORKDIR}/t-fresh"; mkdir -p "$fresh"
  unmapped_fallback_record_owed "$fresh" "x/y.bin" "direct call" sess_d 3
  if [ -f "$(owed_file "$fresh")" ]; then
    common_test_pass "record_owed: creates records/ and the JSONL file when neither exists"
  else
    common_test_fail "record_owed: did not create records/full-sweep-owed.jsonl"
  fi
fi

# --- NEVER SILENT: one line in, one line out, order preserved ---------------------------------

task_dir="${WORKDIR}/t-mixed"; mkdir -p "$task_dir"
out="$(unmapped_fallback_classify "$task_dir" sess_m 1 \
  "docs/a.md" "AGENTS.md" "notes.txt" "src/thing.c" "specs/033/report.md")"
line_count="$(printf '%s\n' "$out" | grep -c .)"
if [ "$line_count" -eq 5 ]; then
  common_test_pass "classify: 5 input paths produce exactly 5 output lines (never silent)"
else
  common_test_fail "classify: expected 5 output lines, got $line_count"
  common_test_info "actual: $(printf '%q' "$out")"
fi

first_fields="$(printf '%s\n' "$out" | cut -f1 | tr '\n' ' ')"
if [ "$first_fields" = "NO-SUITE-BY-CLASS OWED NO-SUITE-BY-CLASS OWED NO-SUITE-BY-CLASS " ]; then
  common_test_pass "classify: verdicts are per-path and returned in input order"
else
  common_test_fail "classify: verdict order/content wrong: '$first_fields'"
fi

out="$(unmapped_fallback_classify "$task_dir" sess_m 1)"; rc=$?
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then
  common_test_pass "classify: zero paths is a silent no-op returning 0"
else
  common_test_fail "classify: zero-path call (rc=$rc out='$out')"
fi

# A path matching two globs takes the FIRST matching row, per _umf_noclass_lookup's contract.
out="$(unmapped_fallback_classify "$task_dir" sess_m 1 "specs/033/notes.txt")"
case "$out" in
  *"lint-trailing-whitespace.sh,lint-eol.sh"*) common_test_pass "classify: first matching class row wins over a later one" ;;
  *) common_test_fail "classify: first-match precedence"; common_test_info "actual: $(printf '%q' "$out")" ;;
esac

# First-match-wins ordering against the sentinel row is unchanged by disposition (d)'s addition:
# a NARROWER sentinel row placed BEFORE a BROADER non-sentinel row wins (sentinel first), and
# reversing the file order flips which row wins -- confirming the precedence mechanism itself
# drives the outcome, not merely the sentinel's own presence.
precedence_noclass="${WORKDIR}/precedence-noclass.data"
printf '%s\n' \
  "fixtures/*.lean	${UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL}	narrower sentinel row, placed first" \
  '*.lean	lint-markdown.sh	broader non-sentinel row, placed second' \
  > "$precedence_noclass"
out="$(UNMAPPED_FALLBACK_NOCLASS_DATA="$precedence_noclass" unmapped_fallback_classify "$task_dir" sess_prec 1 "fixtures/Sample.lean")"
case "$out" in
  COVERED-BY-GATE*) common_test_pass "classify: a narrower sentinel row placed first wins over a broader later row" ;;
  *) common_test_fail "classify: expected the first-placed sentinel row to win"; common_test_info "actual: $(printf '%q' "$out")" ;;
esac

printf '%s\n' \
  '*.lean	lint-markdown.sh	broader non-sentinel row, placed first' \
  "fixtures/*.lean	${UNMAPPED_FALLBACK_COVERED_BY_GATE_SENTINEL}	narrower sentinel row, now placed second" \
  > "$precedence_noclass"
out="$(UNMAPPED_FALLBACK_NOCLASS_DATA="$precedence_noclass" unmapped_fallback_classify "$task_dir" sess_prec 1 "fixtures/Sample.lean")"
case "$out" in
  NO-SUITE-BY-CLASS*) common_test_pass "classify: reversing row order flips the winner to the now-first broader row (precedence is order-driven, not sentinel-biased)" ;;
  *) common_test_fail "classify: expected the now-first broader row to win after reordering"; common_test_info "actual: $(printf '%q' "$out")" ;;
esac

# --- sourcing posture -------------------------------------------------------------------------

opts_before="$(set +o)"
# shellcheck source=/dev/null
source "$LIB_UNDER_TEST"
opts_after="$(set +o)"
if [ "$opts_before" = "$opts_after" ]; then
  common_test_pass "sourcing the library changes no shell option in the caller"
else
  common_test_fail "sourcing the library changed the caller's shell options"
fi

echo ""
echo "Passed: $PASSED"
echo "Failed: $FAILED"
[ "$FAILED" -eq 0 ] && exit 0 || exit 1

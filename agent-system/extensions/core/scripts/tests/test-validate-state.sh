#!/usr/bin/env bash
# test-validate-state.sh - Fixture-driven regression suite for scripts/validate-state.sh.
#
# Grew from four seeded defect fixtures (stray undocumented field, duplicate project_number,
# off-schema status, dangling dependency) into full coverage of every base-mode and --deep check
# the validator carries: field-shape checks (3/4/8/9/10/11), the base-mode unvalidatable-shape
# guard, --archive mode (Checks A1-A6), parentage integrity (D6), and Check 12 (archive-aware
# next_project_number staleness, base mode) plus the project_number uniqueness check's promotion
# from --deep-only to base mode -- each new check resolved via its own source-store-first
# "<CHECK>_VALIDATOR" candidate list (grepped for that check's identifier), info-SKIPPED loudly
# rather than failed when no candidate has it yet.
#
# Structural model: scripts/tests/test-validate-handoff.sh / test-phase-heading-patterns.sh
# (pass()/fail()/info() helpers, PASSED/FAILED integer counters, exit 0 on all-pass).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (validate-state.sh not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# REPO_ROOT resolution must work from BOTH invocation sites this suite supports: the
# source-store copy (agent-system/extensions/core/scripts/tests/) and the deployed copy
# (.claude/scripts/tests/), which sit at different depths below the repo root. A single
# fixed levels-up count cannot be correct for both depths at once, so resolve via the git
# worktree root first (depth-independent) and only fall back to the fixed-depth guess
# (matching the source-store depth) when SCRIPT_DIR is not inside a git work tree.
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

VALIDATOR="$(common_test_resolve_subject "validate-state.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/validate-state.sh" "$SCRIPT_DIR/../validate-state.sh")" || exit 2
common_test_declare_subject "$VALIDATOR"

# Every "<CHECK>_VALIDATOR" resolution below (D5, FS, SCOPE, ARCHIVE, C12, and further down
# WIDEN/D6/XREPO) targets this SAME file, validate-state.sh, under mode=source-store (opposite
# preference from VALIDATOR above): each check's fixtures must exercise the new check without
# depending on a prior deploy step, verified by grepping the resolved candidate for that check's
# own identifier before trusting it -- this is what prevents a stale deployed copy from
# producing a false green. One shared path pair, reused by every content-gated resolution
# below instead of ten separate copies of the same two literals.
VSTATE_DEPLOYED="$REPO_ROOT/.claude/scripts/validate-state.sh"
VSTATE_STORE="$SCRIPT_DIR/../validate-state.sh"

# resolve_content_gated <var_name> <desc> <grep-pattern...> -- sets <var_name> to whichever of
# VSTATE_STORE/VSTATE_DEPLOYED exists AND matches every <grep-pattern> (mode=source-store tried
# first, mode=deployed as fallback -- same effective order the original two-candidate loop
# used), declaring the winner via common_test_declare_subject. Sets <var_name> to "" and returns
# 1 if neither candidate qualifies (the caller's own existing info-skip block decides what that
# means). Builds on common_test_resolve_subject for the raw per-mode lookup, adding only the
# content gate these fixtures need that a pure existence check cannot express -- not a
# resolve_candidate duplicate.
resolve_content_gated() {
  local _rcg_var="$1" _rcg_desc="$2"; shift 2
  local _rcg_mode _rcg_candidate _rcg_ok _rcg_pat
  for _rcg_mode in source-store deployed; do
    _rcg_candidate="$(common_test_resolve_subject "$_rcg_desc" "$_rcg_mode" "$VSTATE_DEPLOYED" "$VSTATE_STORE" 2>/dev/null)" || continue
    _rcg_ok=true
    for _rcg_pat in "$@"; do
      grep -q "$_rcg_pat" "$_rcg_candidate" 2>/dev/null || { _rcg_ok=false; break; }
    done
    if $_rcg_ok; then
      printf -v "$_rcg_var" '%s' "$_rcg_candidate"
      common_test_declare_subject "$_rcg_candidate"
      return 0
    fi
  done
  printf -v "$_rcg_var" '%s' ""
  return 1
}

# --- D5 (per-type artifact-loss) validator resolution ---
resolve_content_gated D5_VALIDATOR "validate-state.sh (D5 check)" "Check D5"

# --- Check 8 / Check 9 (coarse + duplicate file_scope) validator resolution ---
resolve_content_gated FS_VALIDATOR "validate-state.sh (Check 8/9)" "Check 8" "Check 9"

# --- Check 10 / Check 11 (missing/null/empty + glob file_scope) validator resolution ---
resolve_content_gated SCOPE_VALIDATOR "validate-state.sh (Check 10/11)" "Check 10" "Check 11"

# --- --archive mode (Checks A1-A6, the base-mode unvalidatable-shape guard) validator
# resolution --- grepped for "Check A6" (the LAST archive check added, mirroring the existing
# precedent of grepping the last check in a batch) -- "Check A1" alone would also match the
# archive-mode top-level-key check's own "Check A1b" label, so A6 is the more specific anchor.
resolve_content_gated ARCHIVE_VALIDATOR "validate-state.sh (--archive mode, Check A6)" "Check A6"

# --- Check 12 (archive-aware next_project_number staleness, base mode) validator resolution ---
resolve_content_gated C12_VALIDATOR "validate-state.sh (Check 12)" "Check 12"

# --- Check 13 (roadmap entry integrity, base mode) validator resolution ---
resolve_content_gated C13_VALIDATOR "validate-state.sh (Check 13)" "Check 13"

PASSED=0
FAILED=0


WORKDIR="$(mktemp -d)"
cleanup() {
  [ -n "${WORKDIR:-}" ] && [ -d "$WORKDIR" ] && rm -rf "$WORKDIR"
  # FIX_FIXTURE_DIR is sited under the real repository's specs/ rather than inside WORKDIR,
  # so WORKDIR removal does not reach it and it needs its own line here. Without this, an
  # interrupt or an early exit between its mkdir and its happy-path rm -rf leaves a
  # _tmp_fso_fix_fixture_* directory behind in the versioned tree.
  [ -n "${FIX_FIXTURE_DIR:-}" ] && [ -d "$FIX_FIXTURE_DIR" ] && rm -rf "$FIX_FIXTURE_DIR"
  return 0
}
trap cleanup EXIT

# =====================================================================
# Positive fixture: valid state -> exit 0
# =====================================================================
cat > "$WORKDIR/valid-state.json" <<'JSON'
{
  "next_project_number": 3,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "alpha",
      "status": "completed",
      "task_type": "general",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "dependencies": []
    },
    {
      "project_number": 2,
      "project_name": "beta",
      "status": "not_started",
      "task_type": "general",
      "created": "2026-01-02T00:00:00Z",
      "last_updated": "2026-01-02T00:00:00Z",
      "dependencies": [1]
    }
  ]
}
JSON

out=$(bash "$VALIDATOR" "$WORKDIR/valid-state.json" 2>&1)
rc=$?
if [[ "$rc" -eq 0 ]]; then
  common_test_pass "positive fixture: valid state exits 0"
else
  common_test_fail "positive fixture: expected exit 0, got $rc"
  common_test_info "$out"
fi

out_deep=$(bash "$VALIDATOR" --deep "$WORKDIR/valid-state.json" 2>&1)
rc_deep=$?
if [[ "$rc_deep" -eq 0 ]]; then
  common_test_pass "positive fixture: valid state exits 0 under --deep"
else
  common_test_fail "positive fixture: expected exit 0 under --deep, got $rc_deep"
  common_test_info "$out_deep"
fi

# =====================================================================
# Positive fixture: hold status + the three new entry fields -> exit 0
# =====================================================================
cat > "$WORKDIR/hold-state.json" <<'JSON'
{
  "next_project_number": 3,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "alpha",
      "status": "hold",
      "task_type": "general",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "dependencies": [],
      "hold_reason": "Awaiting upstream decision",
      "held_at": "2026-01-01",
      "prior_status": "planned"
    }
  ]
}
JSON

out=$(bash "$VALIDATOR" "$WORKDIR/hold-state.json" 2>&1)
rc=$?
if [[ "$rc" -eq 0 ]]; then
  common_test_pass "positive fixture: status 'hold' + hold_reason/held_at/prior_status exits 0 (no off-schema-status FAIL, no unknown-entry-field FAIL)"
else
  common_test_fail "positive fixture: hold state expected exit 0, got $rc"
  common_test_info "$out"
fi

out_deep=$(bash "$VALIDATOR" --deep "$WORKDIR/hold-state.json" 2>&1)
rc_deep=$?
if [[ "$rc_deep" -eq 0 ]]; then
  common_test_pass "positive fixture: hold state exits 0 under --deep"
else
  common_test_fail "positive fixture: hold state expected exit 0 under --deep, got $rc_deep"
  common_test_info "$out_deep"
fi

# =====================================================================
# Defect fixture 1: stray undocumented field (top-level)
#
# NOTE: Checks 3/4 moved from hard-FAIL to an advisory-first WARN-by-default posture (see
# validate-state.sh's own PROMOTION CRITERION comment above Check 3). This fixture's expectation
# was updated accordingly: default mode now reports a named WARN with exit 0, and a companion
# --strict case proves the field is still detectable/escalatable, preserving this fixture's
# original detection intent without re-asserting the now-superseded hard-FAIL behavior.
# =====================================================================
cat > "$WORKDIR/stray-field.json" <<'JSON'
{
  "next_project_number": 3,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "alpha",
      "status": "completed",
      "task_type": "general",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "dependencies": []
    }
  ],
  "totally_undocumented_field": "should trigger a WARN (advisory-first, not FAIL)"
}
JSON

out=$(bash "$VALIDATOR" "$WORKDIR/stray-field.json" 2>&1)
rc=$?
if [[ "$rc" -eq 0 ]] && grep -q "\[WARN\].*Unknown top-level field: totally_undocumented_field" <<< "$out"; then
  common_test_pass "defect fixture: stray top-level field -> advisory WARN with named field, exit 0 (default mode)"
else
  common_test_fail "defect fixture: stray top-level field did not produce the expected WARN + exit 0 (rc=$rc)"
  common_test_info "$out"
fi

out=$(bash "$VALIDATOR" --strict "$WORKDIR/stray-field.json" 2>&1)
rc=$?
if [[ "$rc" -ne 0 ]] && grep -q "Unknown top-level field: totally_undocumented_field" <<< "$out"; then
  common_test_pass "defect fixture: stray top-level field -> nonzero exit with named error under --strict"
else
  common_test_fail "defect fixture: stray top-level field did not produce the expected nonzero exit + named error under --strict (rc=$rc)"
  common_test_info "$out"
fi

# =====================================================================
# Defect fixture 2: duplicate project_number (--deep)
# =====================================================================
cat > "$WORKDIR/dup-pnum.json" <<'JSON'
{
  "next_project_number": 3,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "alpha",
      "status": "completed",
      "task_type": "general",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "dependencies": []
    },
    {
      "project_number": 1,
      "project_name": "alpha-dup",
      "status": "not_started",
      "task_type": "general",
      "created": "2026-01-02T00:00:00Z",
      "last_updated": "2026-01-02T00:00:00Z",
      "dependencies": []
    }
  ]
}
JSON

out=$(bash "$VALIDATOR" --deep "$WORKDIR/dup-pnum.json" 2>&1)
rc=$?
if [[ "$rc" -ne 0 ]] && grep -q "Duplicate project_number: 1" <<< "$out"; then
  common_test_pass "defect fixture: duplicate project_number -> nonzero exit with named error"
else
  common_test_fail "defect fixture: duplicate project_number did not produce the expected nonzero exit + named error (rc=$rc)"
  common_test_info "$out"
fi

# =====================================================================
# Check 12 fixtures, plus Fixture (f) (the base-mode uniqueness promotion landed in the same
# phase pair as Check 12): next_project_number vs. max in-use project_number (archive-aware,
# base mode). C12_VALIDATOR resolved above (source-store-first, grepped for "Check 12"),
# info-SKIPPED loudly rather than failed when no candidate has the check yet. Deliberately
# source-store-first (not $VALIDATOR, which resolves the DEPLOYED copy first): both the
# base-mode uniqueness promotion and Check 12 exist only in the source store until the next
# deploy, so testing against $VALIDATOR would silently exercise the pre-promotion deployed copy
# and false-PASS on a stale target.
# =====================================================================
if [[ -z "$C12_VALIDATOR" ]]; then
  common_test_info "SKIPPING Check 12 / Fixture (f) fixtures: no candidate validate-state.sh contains \"Check 12\""
  common_test_info "Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
else
  common_test_info "Check 12 fixtures running against: $C12_VALIDATOR (confirmed to contain Check 12)"

  # --- Fixture (f): the same duplicate-project_number fixture run WITHOUT --deep -- the
  # base-mode promotion's regression guard (project_number uniqueness is no longer
  # --deep-only). ---
  out=$(bash "$C12_VALIDATOR" "$WORKDIR/dup-pnum.json" 2>&1)
  rc=$?
  if [[ "$rc" -ne 0 ]] && grep -q "Duplicate project_number: 1" <<< "$out"; then
    common_test_pass "Fixture (f): duplicate project_number fixture run WITHOUT --deep -> nonzero exit with the named finding (base-mode promotion regression guard)"
  else
    common_test_fail "Fixture (f): duplicate project_number WITHOUT --deep did not produce the expected nonzero exit + named error (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Fixture (a): counter strictly greater than the active max, no sibling archive -> exit 0,
  # Check 12 PASS line naming the counter and the combined max. ---
  mkdir -p "$WORKDIR/c12-a"
  cat > "$WORKDIR/c12-a/state.json" <<'JSON'
{
  "next_project_number": 6,
  "active_projects": [
    {"project_number": 5, "project_name": "c12a", "status": "not_started", "task_type": "meta"}
  ]
}
JSON
  out=$(bash "$C12_VALIDATOR" "$WORKDIR/c12-a/state.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 12: next_project_number (6) names a free number" <<< "$out"; then
    common_test_pass "Fixture (a): counter strictly greater than the active max, no sibling archive -> exit 0 and a Check 12 PASS line"
  else
    common_test_fail "Fixture (a): positive Check 12 shape did not produce the expected PASS line (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Fixture (b): the 2026-10-13 incident shape -- counter equal to a number already present
  # in active_projects -> nonzero exit, named Check 12 FAIL, correct max+1 value asserted. ---
  mkdir -p "$WORKDIR/c12-b"
  cat > "$WORKDIR/c12-b/state.json" <<'JSON'
{
  "next_project_number": 781,
  "active_projects": [
    {"project_number": 781, "project_name": "c12b-collision", "status": "researched", "task_type": "lean4"},
    {"project_number": 780, "project_name": "c12b-earlier", "status": "completed", "task_type": "lean4"}
  ]
}
JSON
  out=$(bash "$C12_VALIDATOR" "$WORKDIR/c12-b/state.json" 2>&1)
  rc=$?
  if [[ "$rc" -ne 0 ]] && grep -q "Check 12: next_project_number (781) is already in use in active_projects" <<< "$out" && grep -q "correct value is 782" <<< "$out"; then
    common_test_pass "Fixture (b): the 2026-10-13 incident shape -- counter equal to an in-use number -> nonzero exit, named FAIL, correct max+1 asserted"
  else
    common_test_fail "Fixture (b): incident-shape fixture did not produce the expected FAIL + correct value (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Fixture (c): an archive-held number above the counter does not make the counter stale --
  # counter greater than the active max, with a sibling archive/state.json whose numbers (7 in
  # archived_projects, 50 in completed_projects, abandoned_projects empty) sit above the active
  # max too -> PASS under the membership bound, since 10 is absent from the in-use set
  # {5, 7, 50} and above the active max 5. This is the inverse of what this fixture asserted
  # under the former max-based bound (there, 10 fell short of the archive's combined max 50 and
  # FAILed); the allocator this check guards never compares against a maximum either, so a
  # counter need not exceed every archived number to be valid. ---
  mkdir -p "$WORKDIR/c12-c/archive"
  cat > "$WORKDIR/c12-c/state.json" <<'JSON'
{
  "next_project_number": 10,
  "active_projects": [
    {"project_number": 5, "project_name": "c12c", "status": "not_started", "task_type": "meta"}
  ]
}
JSON
  cat > "$WORKDIR/c12-c/archive/state.json" <<'JSON'
{
  "archived_projects": [
    {"project_number": 7, "project_name": "c12c-archived-low"}
  ],
  "abandoned_projects": [],
  "completed_projects": [
    {"project_number": 50, "project_name": "c12c-completed-high"}
  ]
}
JSON
  out=$(bash "$C12_VALIDATOR" "$WORKDIR/c12-c/state.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 12: next_project_number (10) names a free number" <<< "$out"; then
    common_test_pass "Fixture (c): an archive-held number above the counter does not make the counter stale -- exit 0 and a Check 12 PASS line"
  else
    common_test_fail "Fixture (c): archive-held-number-does-not-block shape did not produce the expected PASS (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Fixture (d): re-derived, not assumed -- the same state as (c) but with the counter one
  # past the archive's own maximum. Still a PASS, but it no longer proves what it proved under
  # the former max-based bound ("(c) was the bound, not blanket archive-presence"): (c) is now
  # ALSO a PASS, for the identical membership reason. What (d) demonstrates now is that a counter
  # further above the active max than (c)'s is likewise free and PASSes the same way. ---
  mkdir -p "$WORKDIR/c12-d/archive"
  cat > "$WORKDIR/c12-d/state.json" <<'JSON'
{
  "next_project_number": 51,
  "active_projects": [
    {"project_number": 5, "project_name": "c12d", "status": "not_started", "task_type": "meta"}
  ]
}
JSON
  cp "$WORKDIR/c12-c/archive/state.json" "$WORKDIR/c12-d/archive/state.json"
  out=$(bash "$C12_VALIDATOR" "$WORKDIR/c12-d/state.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 12: next_project_number (51) names a free number" <<< "$out"; then
    common_test_pass "Fixture (d): counter further above the active max than fixture (c) is likewise free -> exit 0, same PASS shape as (c) under the membership bound"
  else
    common_test_fail "Fixture (d): counter-above-archive-bound shape did not produce the expected PASS (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Fixture (e): a non-numeric next_project_number -> FAIL (Check 2's presence test alone
  # would pass it). ---
  cat > "$WORKDIR/c12-e.json" <<'JSON'
{
  "next_project_number": "bogus",
  "active_projects": []
}
JSON
  out=$(bash "$C12_VALIDATOR" "$WORKDIR/c12-e.json" 2>&1)
  rc=$?
  if [[ "$rc" -ne 0 ]] && grep -q "Check 12: next_project_number is absent or not a number" <<< "$out"; then
    common_test_pass "Fixture (e): non-numeric next_project_number -> FAIL (Check 2's presence test alone would have passed it)"
  else
    common_test_fail "Fixture (e): non-numeric next_project_number did not produce the expected FAIL (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Fixture (g): layer-agreement guard, inverted -- fixture (c)'s state and archive, run
  # through the DEPLOYED state-write.sh with --allocate-into, asserting it now SUCCEEDS for the
  # same reason validate-state.sh's Check 12 PASSes (both consume the identical shared
  # lib/project-number-inuse.sh). Under the former max-based bound this fixture proved the two
  # sites agree on a REFUSAL; under the membership bound it proves they agree on an ALLOCATION
  # OUTCOME instead -- the deployed allocator issues the derived free number (6: the smallest
  # number absent from {5, 7, 50} above the active max 5), never fixture (c)'s own counter value
  # (10). Follows the suite's existing deployed-state-write.sh precedent (info-SKIP when no
  # deployed copy -- or no deployed copy with --allocate-into -- exists yet). ---
  if [[ -f "$REPO_ROOT/.claude/scripts/state-write.sh" ]] && grep -q -- "--allocate-into" "$REPO_ROOT/.claude/scripts/state-write.sh" 2>/dev/null; then
    mkdir -p "$WORKDIR/c12-g/archive"
    cp "$WORKDIR/c12-c/state.json" "$WORKDIR/c12-g/state.json"
    cp "$WORKDIR/c12-c/archive/state.json" "$WORKDIR/c12-g/archive/state.json"
    sw_out=$(cd "$WORKDIR/c12-g" && bash "$REPO_ROOT/.claude/scripts/state-write.sh" \
      '.active_projects += [{project_number: $new_num}] | .next_project_number = ($new_num + 1)' \
      --allocate-into new_num --session-id "sess_c12g" --state-file state.json 2>&1)
    sw_rc=$?
    if [[ "$sw_rc" -eq 0 ]] && jq -e '.active_projects[] | select(.project_number == 6)' "$WORKDIR/c12-g/state.json" >/dev/null 2>&1; then
      common_test_pass "Fixture (g): layer-agreement -- deployed state-write.sh --allocate-into succeeds on fixture (c)'s shape for the same reason validate-state.sh's Check 12 PASSes, issuing the derived free number (6)"
    else
      common_test_fail "Fixture (g): layer-agreement -- deployed state-write.sh --allocate-into did not succeed on fixture (c)'s shape as expected (rc=$sw_rc)"
      common_test_info "$sw_out"
    fi
  else
    common_test_info "SKIPPING Fixture (g): no deployed state-write.sh with --allocate-into at $REPO_ROOT/.claude/scripts/state-write.sh"
    common_test_info "(run bash .claude/scripts/deploy-headless.sh first, then re-run this suite)"
  fi

  # --- Fixture (h): the smallest-unused-number trap at the validator layer, in two parts. Both
  # share the same low-numbers-free-below-a-high-active-max shape (active_projects holds a low
  # in-use sibling, 3, and a high in-use number, 846; low gaps 1, 2, 4, and 5 are free but must
  # never be treated as "the" free number). ---

  # (h-i): counter sits just above the high active max (847, free, dense) -> PASS. Confirms Check
  # 12 accepts the dense value correctly in a shape where much lower free numbers also exist --
  # it must not spuriously FAIL just because lower numbers remain unused.
  mkdir -p "$WORKDIR/c12-h1"
  cat > "$WORKDIR/c12-h1/state.json" <<'JSON'
{
  "next_project_number": 847,
  "active_projects": [
    {"project_number": 3, "project_name": "c12h1-low-gap-sibling", "status": "not_started", "task_type": "meta"},
    {"project_number": 846, "project_name": "c12h1-high", "status": "not_started", "task_type": "meta"}
  ]
}
JSON
  out=$(bash "$C12_VALIDATOR" "$WORKDIR/c12-h1/state.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 12: next_project_number (847) names a free number" <<< "$out"; then
    common_test_pass "Fixture (h-i): the smallest-unused-number trap at the validator layer -- a dense counter (847) just above a high active max (846) PASSes even though much lower numbers (1, 2, 4, 5) are also free"
  else
    common_test_fail "Fixture (h-i): dense-counter-above-high-active-max shape did not produce the expected PASS (rc=$rc)"
    common_test_info "$out"
  fi

  # (h-ii): counter collides with the HIGH in-use number (846) itself -> FAIL, and the reported
  # repair value must be the dense 847, never a recycled low gap (1, 2, 4, or 5).
  mkdir -p "$WORKDIR/c12-h2"
  cat > "$WORKDIR/c12-h2/state.json" <<'JSON'
{
  "next_project_number": 846,
  "active_projects": [
    {"project_number": 3, "project_name": "c12h2-low-gap-sibling", "status": "not_started", "task_type": "meta"},
    {"project_number": 846, "project_name": "c12h2-high", "status": "not_started", "task_type": "meta"}
  ]
}
JSON
  out=$(bash "$C12_VALIDATOR" "$WORKDIR/c12-h2/state.json" 2>&1)
  rc=$?
  if [[ "$rc" -ne 0 ]] && grep -q "Check 12: next_project_number (846) is already in use in active_projects" <<< "$out" && grep -q "correct value is 847" <<< "$out" && ! grep -qE "correct value is (1|2|4|5)\b" <<< "$out"; then
    common_test_pass "Fixture (h-ii): the reported repair value for the same trap shape is the dense 847, never a recycled low gap"
  else
    common_test_fail "Fixture (h-ii): smallest-unused-number trap fixture did not produce the expected FAIL + dense repair value (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Fixture (i): dual-membership -- a project_number present in BOTH active_projects and the
  # sibling archive's archived_projects. pnum_inuse_set's fold order determines which array name
  # the diagnostic names; this asserts the active-wins outcome lib/project-number-inuse.sh's own
  # header comment claims (active entries are built into the object LAST, so the later duplicate
  # key wins under from_entries -- pre-fix, the archive term was built in last and the message
  # read "archived_projects" instead). Driven via $C12_VALIDATOR, resolved source-store-first
  # above, so this fixture sees the edited lib rather than a stale deployed copy. ---
  mkdir -p "$WORKDIR/c12-i/archive"
  cat > "$WORKDIR/c12-i/state.json" <<'JSON'
{
  "next_project_number": 900,
  "active_projects": [
    {"project_number": 900, "project_name": "c12i-dual-membership", "status": "not_started", "task_type": "meta"}
  ]
}
JSON
  cat > "$WORKDIR/c12-i/archive/state.json" <<'JSON'
{
  "archived_projects": [
    {"project_number": 900, "project_name": "c12i-dual-membership-archived"}
  ],
  "abandoned_projects": [],
  "completed_projects": []
}
JSON
  out=$(bash "$C12_VALIDATOR" "$WORKDIR/c12-i/state.json" 2>&1)
  rc=$?
  if [[ "$rc" -ne 0 ]] && grep -q "Check 12: next_project_number (900) is already in use in active_projects" <<< "$out"; then
    common_test_pass "Fixture (i): a number live in both active_projects and archived_projects is labelled active_projects, matching pnum_inuse_set's documented active-wins intent"
  else
    common_test_fail "Fixture (i): dual-membership fixture did not report active_projects as the FAIL location (rc=$rc)"
    common_test_info "$out"
  fi
fi

# =====================================================================
# Check 13 (roadmap entry integrity, base mode) fixtures: flat shape first, milestone shape after
# =====================================================================
if [[ -z "$C13_VALIDATOR" ]]; then
  common_test_info "SKIPPING Check 13 fixtures: no candidate validator (source-store or deployed)"
  common_test_info "contains \"Check 13\" (grepped). Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
else
  common_test_info "Check 13 fixtures running against: $C13_VALIDATOR (confirmed to contain Check 13)"

  # --- clean pass: one well-formed batch, every sub-condition satisfied ---
  cat > "$WORKDIR/c13-clean.json" <<'JSON'
{
  "next_project_number": 3,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"},
    {"project_number": 2, "project_name": "b", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ],
  "roadmap_batches": [
    {"task_ids": [1, 2], "description": "A short, bounded description of this batch"}
  ]
}
JSON
  out=$(bash "$C13_VALIDATOR" "$WORKDIR/c13-clean.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 13: roadmap entries are well-formed" <<< "$out"; then
    common_test_pass "Check 13 clean-pass fixture: a well-formed batch produces the Check 13 PASS line, exit 0"
  else
    common_test_fail "Check 13 clean-pass fixture: expected exit 0 with the Check 13 PASS line (rc=$rc)"
    common_test_info "$out"
  fi

  # --- absent key: no roadmap_batches at all -> clean pass, not a warning ---
  cat > "$WORKDIR/c13-absent.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ]
}
JSON
  out=$(bash "$C13_VALIDATOR" "$WORKDIR/c13-absent.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 13: roadmap entries are well-formed" <<< "$out"; then
    common_test_pass "Check 13 absent-key fixture: no roadmap_batches key -> clean pass, not a warning"
  else
    common_test_fail "Check 13 absent-key fixture: expected exit 0 with the Check 13 PASS line (rc=$rc)"
    common_test_info "$out"
  fi

  # --- terminal member: a batch names an already-terminal task_ids member -> WARN, exit 0 (WARN-only, base mode) ---
  cat > "$WORKDIR/c13-terminal.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "completed", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ],
  "roadmap_batches": [
    {"task_ids": [1], "description": "names an already-terminal member"}
  ]
}
JSON
  out=$(bash "$C13_VALIDATOR" "$WORKDIR/c13-terminal.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "Check 13: roadmap_batches\[0\] names task_ids member 1, which is already terminal" <<< "$out" \
      && grep -q "STATE VALIDATION PASSED WITH WARNINGS" <<< "$out"; then
    common_test_pass "Check 13 terminal-member fixture: a terminal task_ids member fires the named WARN, exit 0"
  else
    common_test_fail "Check 13 terminal-member fixture: expected exit 0 with the named WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- duplicated member: the same id appears in two batches -> WARN naming the id ---
  cat > "$WORKDIR/c13-duplicate.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ],
  "roadmap_batches": [
    {"task_ids": [1], "description": "first batch holding member one"},
    {"task_ids": [1], "description": "second batch, also holding member one"}
  ]
}
JSON
  out=$(bash "$C13_VALIDATOR" "$WORKDIR/c13-duplicate.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 13: task id 1 appears in more than one roadmap_batches entry" <<< "$out"; then
    common_test_pass "Check 13 duplicate-member fixture: a shared id across two batches fires the named WARN"
  else
    common_test_fail "Check 13 duplicate-member fixture: expected the named duplicate-member WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- over-long description: a description over 100 characters -> WARN naming the length ---
  cat > "$WORKDIR/c13-overlong.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ],
  "roadmap_batches": [
    {"task_ids": [1], "description": "This description is deliberately written to run well past the one hundred character bound that Check 13 enforces on every batch"}
  ]
}
JSON
  out=$(bash "$C13_VALIDATOR" "$WORKDIR/c13-overlong.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -qE "Check 13: roadmap_batches\[0\]\.description is [0-9]+ characters, over the 100-character bound" <<< "$out"; then
    common_test_pass "Check 13 over-long-description fixture: a >100-char description fires the named WARN with its length"
  else
    common_test_fail "Check 13 over-long-description fixture: expected the named over-long WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- flat key present: the named migration WARN fires alongside the entry PASS line ---
  out=$(bash "$C13_VALIDATOR" "$WORKDIR/c13-clean.json" 2>&1)
  if grep -q "Check 13: flat roadmap key(s) present (roadmap_batches).*migrate-roadmap-to-milestones.sh" <<< "$out"; then
    common_test_pass "Check 13 flat-key fixture: a flat roadmap_batches key fires the WARN naming the migration script"
  else
    common_test_fail "Check 13 flat-key fixture: expected the named flat-key WARN"
    common_test_info "$out"
  fi
  out=$(bash "$C13_VALIDATOR" "$WORKDIR/c13-absent.json" 2>&1)
  if ! grep -q "Check 13: flat roadmap key" <<< "$out"; then
    common_test_pass "Check 13 flat-key fixture: no flat key -> no migration WARN"
  else
    common_test_fail "Check 13 flat-key fixture: migration WARN fired with no flat key present"
  fi

  # ---- milestone shape ----
  # c13_nested NAME MILESTONES_JSON : writes $WORKDIR/c13n-NAME/state.json (four tasks: 1 open,
  # 2 completed, 3 abandoned, 4 expanded) with a sibling archive holding entry 9 (completed), runs
  # the validator, and leaves its output in $out and exit code in $rc.
  c13_nested() {
    local milestones="$2" d="$WORKDIR/c13n-$1"
    mkdir -p "$d/archive"
    cat > "$d/archive/state.json" <<'JSON'
{"archived_projects": [{"project_number": 9, "project_name": "old", "status": "completed"}], "completed_projects": []}
JSON
    cat > "$d/state.json" <<JSON
{
  "next_project_number": 20,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"},
    {"project_number": 2, "project_name": "b", "status": "completed", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"},
    {"project_number": 3, "project_name": "c", "status": "abandoned", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"},
    {"project_number": 4, "project_name": "d", "status": "expanded", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ],
  "roadmap_milestones": $milestones
}
JSON
    out=$(bash "$C13_VALIDATOR" "$d/state.json" 2>&1)
    rc=$?
  }
  # c13_expect LABEL fire|clean PATTERN : asserts the Check 13 WARN matching PATTERN is present
  # (fire) or that no Check 13 WARN at all was emitted (clean); exit code must be 0 either way.
  c13_expect() {
    local label="$1" mode="$2" pat="${3:-}"
    if [[ "$mode" == "fire" ]]; then
      if [[ "$rc" -eq 0 ]] && grep -qE "WARN.*Check 13: $pat" <<< "$out"; then
        common_test_pass "Check 13 nested $label: named WARN fires, exit 0"
      else
        common_test_fail "Check 13 nested $label: expected WARN matching '$pat' (rc=$rc)"
        common_test_info "$out"
      fi
    else
      if [[ "$rc" -eq 0 ]] && grep -q "Check 13: roadmap entries are well-formed" <<< "$out" \
          && ! grep -q "WARN.*Check 13" <<< "$out"; then
        common_test_pass "Check 13 nested $label: clean, PASS line and no Check 13 WARN"
      else
        common_test_fail "Check 13 nested $label: expected a clean Check 13 pass (rc=$rc)"
        common_test_info "$out"
      fi
    fi
  }
  _ms_open='"progress": {"status": "active"}'
  _ms_closed='"progress": {"status": "closed", "closed": "2026-02-01"}'

  # completed member (active and archived) of an OPEN milestone: clean
  c13_nested open-completed '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1, 2, 9], "description": "open and done members together"}]}]'
  c13_expect "completed member of an open milestone" clean
  # terminal member of a CLOSED milestone: fires
  c13_nested closed-terminal '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_closed"', "batches": [{"task_ids": [2], "description": "done member left in a closed milestone"}]}]'
  c13_expect "terminal member of a closed milestone" fire 'roadmap_milestones\[0\]\.batches\[0\] names task_ids member 2, a terminal member of a closed milestone'
  # closed milestone with no batches left: clean
  c13_nested closed-empty '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_closed"', "batches": []}]'
  c13_expect "closed milestone with its done members dropped" clean
  # abandoned / expanded member: fires even in an open milestone
  c13_nested abandoned '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [3], "description": "x"}, {"task_ids": [4], "description": "y"}]}]'
  c13_expect "abandoned member" fire 'roadmap_milestones\[0\]\.batches\[0\] names task_ids member 3, which is abandoned'
  c13_expect "expanded member" fire 'roadmap_milestones\[0\]\.batches\[1\] names task_ids member 4, which is expanded'
  # unresolvable member: fires
  c13_nested unresolvable '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [77], "description": "x"}]}]'
  c13_expect "unresolvable member" fire 'roadmap_milestones\[0\]\.batches\[0\] names task_ids member 77, which is in neither active_projects nor the archive'
  # task id in two batches across two milestones: fires; disjoint: clean
  c13_nested dup-member '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1], "description": "x"}]}, {"id": "M2", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1], "description": "y"}]}]'
  c13_expect "task id in two batches across milestones" fire 'task id 1 appears in more than one roadmap_milestones batch'
  c13_nested disjoint '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1], "description": "x"}]}, {"id": "M2", "title": "T", "aim": "A", "progress": {"status": "planned"}, "batches": [{"task_ids": [2], "description": "y"}]}]'
  c13_expect "disjoint batches, unique ids" clean
  # duplicate milestone id: fires
  c13_nested dup-id '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": []}, {"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": []}]'
  c13_expect "duplicate milestone id" fire 'milestone id "M1" appears in more than one roadmap_milestones entry'
  # title / aim empty and over bound: fire
  _long=$(printf 'x%.0s' $(seq 1 301))
  c13_nested bad-title-aim '[{"id": "M1", "title": "", "aim": "'"$_long"'", '"$_ms_open"', "batches": []}, {"id": "M2", "title": "'"$_long"'", "aim": "", '"$_ms_open"', "batches": []}]'
  c13_expect "empty title" fire 'roadmap_milestones\[0\]\.title is missing or empty'
  c13_expect "over-bound aim" fire 'roadmap_milestones\[0\]\.aim is 301 characters, over the 300-character bound'
  c13_expect "over-bound title" fire 'roadmap_milestones\[1\]\.title is 301 characters, over the 80-character bound'
  c13_expect "empty aim" fire 'roadmap_milestones\[1\]\.aim is missing or empty'
  # The closure date is OPTIONAL and unrendered, so only one direction fires: a date present on
  # a non-closed milestone is a real contradiction, while its ABSENCE on a closed one is not a
  # finding at all -- no consumer reads the field, and demanding it only invited a guessed date
  # into a durable record.
  c13_nested closed-no-date '[{"id": "M1", "title": "T", "aim": "A", "progress": {"status": "closed"}, "batches": []}]'
  c13_expect "closed without a closure date" clean
  c13_nested date-not-closed '[{"id": "M1", "title": "T", "aim": "A", "progress": {"status": "active", "closed": "2026-02-01"}, "batches": []}]'
  c13_expect "closure date on an open milestone" fire 'roadmap_milestones\[0\]\.progress\.closed is present but progress\.status is not closed'

  # ---- active+merged stale-combination WARN, and the done_ids shape checks ----
  c13_nested stale-active-merged '[{"id": "M1", "title": "T", "aim": "A", "progress": {"status": "active"}, "review": {"state": "merged"}, "batches": [{"task_ids": [1], "description": "x"}]}]'
  c13_expect "active milestone with a stale merged review" fire 'roadmap_milestones\[0\]\.progress\.status is active but review\.state is merged'
  c13_nested closed-merged-clean '[{"id": "M1", "title": "T", "aim": "A", "progress": {"status": "closed", "closed": "2026-02-01"}, "review": {"state": "merged"}, "batches": []}]'
  c13_expect "a closed milestone with review merged is not the stale combination" clean
  c13_nested active-no-review-clean '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1], "description": "x"}]}]'
  c13_expect "an active milestone with no review at all" clean

  # ---- landed-aware successor to clause (o) (specs/931) ----
  # c13_nested_declared NAME MILESTONES_JSON LANDING_LINES_JSON : like c13_nested, but nests
  # state.json under specs/ (the production shape batch_admission_landing_lines resolves
  # against: .claude-extensions.json sits at specs/'s own parent) and writes the given
  # landing_lines declaration there. Reuses c13_nested's fixed four-task active_projects/archive
  # shape by composing the same JSON inline rather than re-deriving it.
  c13_nested_declared() {
    local milestones="$2" lines="$3" d="$WORKDIR/c13d-$1"
    mkdir -p "$d/specs/archive"
    cat > "$d/specs/archive/state.json" <<'JSON'
{"archived_projects": [{"project_number": 9, "project_name": "old", "status": "completed"}], "completed_projects": []}
JSON
    cat > "$d/specs/state.json" <<JSON
{
  "next_project_number": 20,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"},
    {"project_number": 2, "project_name": "b", "status": "completed", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ],
  "roadmap_milestones": $milestones
}
JSON
    printf '{"landing_lines": %s}' "$lines" > "$d/.claude-extensions.json"
    out=$(bash "$C13_VALIDATOR" "$d/specs/state.json" 2>&1)
    rc=$?
  }
  _two_lines='[{"id": "dev", "remote": "", "branch": "dev", "mode": "squash"}, {"id": "release", "remote": "", "branch": "release", "mode": "pr"}]'

  # A CLOSED milestone whose landed[] covers only one of two declared lines: fires, naming the
  # missing line.
  c13_nested_declared closed-partial-landed \
    '[{"id": "M1", "title": "T", "aim": "A", "progress": {"status": "closed", "closed": "2026-02-01"}, "landed": [{"line": "dev", "target": "/dev", "series": "s1", "at": "2026-02-01"}], "batches": []}]' \
    "$_two_lines"
  c13_expect "closed milestone landed on only one of two declared lines" fire \
    'roadmap_milestones\[0\]\.progress\.status is closed but landed\[\] does not cover every declared landing line \(missing: release\)'

  # A CLOSED milestone whose landed[] covers BOTH declared lines: clean.
  c13_nested_declared closed-fully-landed \
    '[{"id": "M1", "title": "T", "aim": "A", "progress": {"status": "closed", "closed": "2026-02-01"}, "landed": [{"line": "dev", "target": "/dev", "series": "s1", "at": "2026-02-01"}, {"line": "release", "target": "/release", "series": "s2", "at": "2026-02-01"}], "batches": []}]' \
    "$_two_lines"
  c13_expect "closed milestone landed on both declared lines" clean

  # A landed[] entry naming a line that matches neither a declared id nor its own target (a
  # stale reference -- a renamed/removed declaration or a hand edit): fires. The legitimate
  # free-entry shape (line == target, e.g. a cut against an undeclared branch) stays clean.
  c13_nested_declared landed-stale-line \
    '[{"id": "M1", "title": "T", "aim": "A", "progress": {"status": "closed", "closed": "2026-02-01"}, "landed": [{"line": "dev", "target": "/dev", "series": "s1", "at": "2026-02-01"}, {"line": "retired-line", "target": "/some-branch", "series": "s9", "at": "2026-02-01"}, {"line": "release", "target": "/release", "series": "s2", "at": "2026-02-01"}], "batches": []}]' \
    "$_two_lines"
  c13_expect "a landed[] entry naming a stale line neither declared nor equal to its own target" fire \
    'roadmap_milestones\[0\]\.landed\[\] names line "retired-line" \(target /some-branch\), which is neither a declared landing_lines id nor the literal target'
  c13_nested_declared landed-free-entry-clean \
    '[{"id": "M1", "title": "T", "aim": "A", "progress": {"status": "active"}, "landed": [{"line": "/feature-x", "target": "/feature-x", "series": "s1", "at": "2026-02-01"}], "batches": [{"task_ids": [1], "description": "x"}]}]' \
    "$_two_lines"
  c13_expect "a free-entry landed[] entry (line == target) is never the stale-line finding" clean

  # A wholly-pruned batch (task_ids empty, every member already in done_ids) is never the
  # "empty or missing task_ids array" finding -- that batch is done, not empty.
  c13_nested wholly-pruned '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [], "done_ids": [2], "description": "x"}]}]'
  c13_expect "a wholly-pruned batch (task_ids empty, done_ids non-empty)" clean

  # done_ids shape: present-and-array, every member resolvable, disjoint from task_ids.
  c13_nested done-ids-not-array '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1], "done_ids": "not-an-array", "description": "x"}]}]'
  c13_expect "done_ids present but not an array" fire 'roadmap_milestones\[0\]\.batches\[0\]\.done_ids is present but not an array'
  c13_nested done-ids-unresolvable '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1], "done_ids": [88], "description": "x"}]}]'
  c13_expect "a done_ids member resolvable in neither active_projects nor the archive" fire 'roadmap_milestones\[0\]\.batches\[0\] names done_ids member 88, which is in neither active_projects nor the archive'
  c13_nested done-ids-overlap '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1, 2], "done_ids": [2], "description": "x"}]}]'
  c13_expect "an id present in both task_ids and done_ids" fire 'roadmap_milestones\[0\]\.batches\[0\] names 2 in both task_ids and done_ids'
  c13_nested done-ids-wellformed-clean '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1], "done_ids": [2], "description": "x"}]}]'
  c13_expect "a well-formed done_ids with no overlap" clean

  # nested batch description bound and empty task_ids: fire
  c13_nested bad-batch '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [], "description": "'"$_long"'"}]}]'
  c13_expect "empty task_ids" fire 'roadmap_milestones\[0\]\.batches\[0\] has an empty or missing task_ids array'
  c13_expect "over-long batch description" fire 'roadmap_milestones\[0\]\.batches\[0\]\.description is 301 characters, over the 100-character bound'
  # batch flags bound -- the one authored string the rendered /orchestrate line carries besides
  # the member ids. At the bound: clean. One character over: fires. Absent: clean (optional).
  _flags60=$(printf 'f%.0s' $(seq 1 60))
  _flags61=$(printf 'f%.0s' $(seq 1 61))
  c13_nested flags-at-bound '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1], "description": "x", "flags": "'"$_flags60"'"}]}]'
  c13_expect "batch flags at the 60-character bound" clean
  c13_nested flags-over-bound '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1], "description": "x", "flags": "'"$_flags61"'"}]}]'
  c13_expect "batch flags one character over the bound" fire 'roadmap_milestones\[0\]\.batches\[0\]\.flags is 61 characters, over the 60-character bound'
  c13_nested flags-absent '[{"id": "M1", "title": "T", "aim": "A", '"$_ms_open"', "batches": [{"task_ids": [1], "description": "x"}]}]'
  c13_expect "batch flags absent" clean

  # ---- goal shape -- primary_goals[i], gated on select(type == "object") ----
  # c13_goals NAME GOALS_JSON MILESTONES_JSON : writes $WORKDIR/c13g-NAME/state.json with the
  # given primary_goals and roadmap_milestones arrays, runs the validator, leaves output in
  # $out and exit code in $rc. Reuses c13_expect above.
  c13_goals() {
    local goals="$2" milestones="$3" d="$WORKDIR/c13g-$1"
    mkdir -p "$d"
    cat > "$d/state.json" <<JSON
{
  "next_project_number": 2,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ],
  "primary_goals": $goals,
  "roadmap_milestones": $milestones
}
JSON
    out=$(bash "$C13_VALIDATOR" "$d/state.json" 2>&1)
    rc=$?
  }
  _gm_closed='[{"id": "GA", "title": "T", "aim": "A", "progress": {"status": "closed", "closed": "2026-02-01"}, "batches": []}]'

  # a well-formed goal object: clean (no new finding)
  c13_goals well-formed '[{"id": "G1", "title": "Goal", "aim": "A goal.", "gate": "Met.", "milestone_ids": ["GA"]}]' "$_gm_closed"
  c13_expect "well-formed goal object" clean

  # a bare-string primary_goals array (the unmigrated shape): clean, exactly as before this
  # phase -- the byte-identical-findings regression lock for every unmigrated store
  c13_goals unmigrated-strings '["Ship the thing", "Keep it simple"]' "$_gm_closed"
  c13_expect "unmigrated all-string primary_goals" clean

  # duplicate goal id: fires exactly one new WARN
  c13_goals dup-id '[{"id": "G1", "title": "Goal one", "aim": "A."}, {"id": "G1", "title": "Goal two", "aim": "B."}]' '[]'
  c13_expect "duplicate goal id" fire 'goal id "G1" appears in more than one primary_goals entry'
  if [[ "$(grep -cE 'WARN.*Check 13:' <<< "$out")" -eq 1 ]]; then
    common_test_pass "Check 13 nested duplicate goal id: fires exactly one new WARN"
  else
    common_test_fail "Check 13 nested duplicate goal id: expected exactly one WARN ($(grep -E 'WARN.*Check 13:' <<< "$out" | tr '\n' ';'))"
  fi

  # a goal naming a milestone that does not exist: fires exactly one new WARN, D5 (the dangling
  # id itself is reported here, but it never counts toward derived maturity at render time)
  c13_goals dangling '[{"id": "G1", "title": "Goal", "aim": "A.", "milestone_ids": ["GA", "NOPE"]}]' "$_gm_closed"
  c13_expect "goal naming a nonexistent milestone" fire 'primary_goals\[0\]\.milestone_ids names NOPE, which is not an existing roadmap_milestones\[\]\.id'
  if [[ "$(grep -cE 'WARN.*Check 13:' <<< "$out")" -eq 1 ]]; then
    common_test_pass "Check 13 nested dangling milestone id: fires exactly one new WARN"
  else
    common_test_fail "Check 13 nested dangling milestone id: expected exactly one WARN ($(grep -E 'WARN.*Check 13:' <<< "$out" | tr '\n' ';'))"
  fi

  # id / title / aim / gate bounds and milestone_ids-not-an-array: fire
  c13_goals empty-id '[{"id": "", "title": "T", "aim": "A."}]' '[]'
  c13_expect "goal with empty id" fire 'primary_goals\[0\]\.id is missing or empty'
  c13_goals empty-title '[{"id": "G1", "title": "", "aim": "A."}]' '[]'
  c13_expect "goal with empty title" fire 'primary_goals\[0\]\.title is missing or empty'
  _long_goal=$(printf 'x%.0s' $(seq 1 501))
  c13_goals over-bound-aim '[{"id": "G1", "title": "T", "aim": "'"$_long_goal"'"}]' '[]'
  c13_expect "goal with over-bound aim" fire 'primary_goals\[0\]\.aim is 501 characters, over the 500-character bound'
  _long_gate=$(printf 'x%.0s' $(seq 1 401))
  c13_goals over-bound-gate '[{"id": "G1", "title": "T", "aim": "A.", "gate": "'"$_long_gate"'"}]' '[]'
  c13_expect "goal with over-bound gate" fire 'primary_goals\[0\]\.gate is 401 characters, over the 400-character bound'
  c13_goals ids-not-array '[{"id": "G1", "title": "T", "aim": "A.", "milestone_ids": "GA"}]' "$_gm_closed"
  c13_expect "goal with milestone_ids not an array" fire 'primary_goals\[0\]\.milestone_ids is present but not an array'

  # no new clause can fail a store or change the script's exit status in base mode
  if [[ "$rc" -eq 0 ]]; then
    common_test_pass "Check 13 goal shape: base-mode exit status stays 0 across every goal-shape fixture"
  else
    common_test_fail "Check 13 goal shape: base-mode exit status should stay 0 (got $rc)"
  fi

  # --- schema-to-validator drift case for the roadmap field names (roadmap_batches,
  # roadmap_notes, roadmap_annotation, roadmap_ext_blocked, primary_goals, roadmap_milestones,
  # roadmap_context) -- a minimal fixture using all of them
  # must not itself produce an "Unknown ... field" WARN (Check 3/4), independent of the general
  # drift test further below ---
  cat > "$WORKDIR/c13-drift-fields.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z",
     "roadmap_annotation": "blocked on review", "roadmap_ext_blocked": true}
  ],
  "roadmap_batches": [
    {"task_ids": [1], "description": "exercises all four new field names at once"}
  ],
  "roadmap_notes": {"next_preamble": ["p1"], "next_postamble": ["p2"], "open_work_trailer": []},
  "primary_goals": ["one goal"],
  "roadmap_milestones": [],
  "roadmap_context": {"overview": ["o"], "rules": ["r"], "conventions": ["c"], "output_path": "docs/ROADMAP.md"}
}
JSON
  out=$(bash "$C13_VALIDATOR" "$WORKDIR/c13-drift-fields.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && ! grep -q "Unknown top-level field\|Unknown entry field" <<< "$out"; then
    common_test_pass "Check 13 field-drift fixture: every roadmap field name recognized, no Unknown-field WARN"
  else
    common_test_fail "Check 13 field-drift fixture: expected no Unknown-field WARN for the roadmap field names (rc=$rc)"
    common_test_info "$out"
  fi
fi

# =====================================================================
# Defect fixture 3: off-schema status
# =====================================================================
cat > "$WORKDIR/bad-status.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "alpha",
      "status": "foobar",
      "task_type": "general",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "dependencies": []
    }
  ]
}
JSON

out=$(bash "$VALIDATOR" "$WORKDIR/bad-status.json" 2>&1)
rc=$?
if [[ "$rc" -ne 0 ]] && grep -q "off-schema status 'foobar'" <<< "$out"; then
  common_test_pass "defect fixture: off-schema status -> nonzero exit with named error"
else
  common_test_fail "defect fixture: off-schema status did not produce the expected nonzero exit + named error (rc=$rc)"
  common_test_info "$out"
fi

# =====================================================================
# Defect fixture 4: dangling dependency (--deep)
# =====================================================================
cat > "$WORKDIR/dangling-dep.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "alpha",
      "status": "not_started",
      "task_type": "general",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "dependencies": [999]
    }
  ]
}
JSON

out=$(bash "$VALIDATOR" --deep "$WORKDIR/dangling-dep.json" 2>&1)
rc=$?
if [[ "$rc" -ne 0 ]] && grep -q "Dangling dependency reference: 1 -> 999" <<< "$out"; then
  common_test_pass "defect fixture: dangling dependency -> nonzero exit with named error"
else
  common_test_fail "defect fixture: dangling dependency did not produce the expected nonzero exit + named error (rc=$rc)"
  common_test_info "$out"
fi

# =====================================================================
# Bonus: self-referential dependency and cycle detection (--deep), beyond the four required
# fixtures but exercising the same D3 code path.
# =====================================================================
cat > "$WORKDIR/self-ref.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "alpha",
      "status": "not_started",
      "task_type": "general",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "dependencies": [1]
    }
  ]
}
JSON
out=$(bash "$VALIDATOR" --deep "$WORKDIR/self-ref.json" 2>&1)
rc=$?
if [[ "$rc" -ne 0 ]] && grep -q "Self-referential dependencies" <<< "$out"; then
  common_test_pass "bonus fixture: self-referential dependency -> nonzero exit with named error"
else
  common_test_fail "bonus fixture: self-referential dependency did not produce the expected result (rc=$rc)"
  common_test_info "$out"
fi

cat > "$WORKDIR/cycle.json" <<'JSON'
{
  "next_project_number": 3,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "alpha",
      "status": "not_started",
      "task_type": "general",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "dependencies": [2]
    },
    {
      "project_number": 2,
      "project_name": "beta",
      "status": "not_started",
      "task_type": "general",
      "created": "2026-01-02T00:00:00Z",
      "last_updated": "2026-01-02T00:00:00Z",
      "dependencies": [1]
    }
  ]
}
JSON
out=$(bash "$VALIDATOR" --deep "$WORKDIR/cycle.json" 2>&1)
rc=$?
if [[ "$rc" -ne 0 ]] && grep -q "Dependency cycle detected" <<< "$out"; then
  common_test_pass "bonus fixture: dependency cycle -> nonzero exit with named error"
else
  common_test_fail "bonus fixture: dependency cycle did not produce the expected result (rc=$rc)"
  common_test_info "$out"
fi

# =====================================================================
# D5 per-type artifact-loss invariant fixtures (git-backed, both directions of the verification
# bar: rejection and the same write accepted under --allow-artifact-removal), plus regression,
# pure-append, untyped-entry, and scoped-flag cases.
# =====================================================================
if [[ -z "$D5_VALIDATOR" ]]; then
  common_test_info "SKIPPING D5 fixtures: no candidate validator (source-store or deployed) contains the D5"
  common_test_info "per-type artifact-loss check (grepped for \"Check D5\"). Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
  common_test_info "Ensure agent-system/extensions/core/scripts/validate-state.sh is up to date (and, for the"
  common_test_info "deployed candidate, that a deploy has run) before re-running this suite."
else
  common_test_info "D5 fixtures running against: $D5_VALIDATOR (confirmed to contain the D5 check)"

  # Creates a fresh git-backed fixture repo under $1 with a committed baseline state.json
  # containing project_number 42 with: 1 report, 1 plan, 5 summaries (mirroring the observed
  # 5-dropped incident shape), and 2 untyped entries (no .type field). Required because D5 reads
  # the *prior committed* version via git show -- a non-git fixture cannot exercise it.
  make_d5_baseline() {
    local repo_dir="$1"
    mkdir -p "$repo_dir/specs"
    cat > "$repo_dir/specs/state.json" <<'JSON'
{
  "next_project_number": 43,
  "active_projects": [
    {
      "project_number": 42,
      "project_name": "d5-fixture",
      "status": "implementing",
      "task_type": "general",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "dependencies": [],
      "artifacts": [
        {"path": "specs/042_d5/reports/01_r1.md", "type": "report", "summary": "r1"},
        {"path": "specs/042_d5/plans/01_p1.md", "type": "plan", "summary": "p1"},
        {"path": "specs/042_d5/summaries/01_s1.md", "type": "summary", "summary": "s1"},
        {"path": "specs/042_d5/summaries/02_s2.md", "type": "summary", "summary": "s2"},
        {"path": "specs/042_d5/summaries/03_s3.md", "type": "summary", "summary": "s3"},
        {"path": "specs/042_d5/summaries/04_s4.md", "type": "summary", "summary": "s4"},
        {"path": "specs/042_d5/summaries/05_s5.md", "type": "summary", "summary": "s5"},
        {"path": "specs/042_d5/notes/01_n1.md", "summary": "n1"},
        {"path": "specs/042_d5/notes/02_n2.md", "summary": "n2"}
      ]
    }
  ]
}
JSON
    git -C "$repo_dir" init -q
    git -C "$repo_dir" config user.email "d5-fixture@example.com"
    git -C "$repo_dir" config user.name "D5 Fixture"
    git -C "$repo_dir" add specs/state.json
    git -C "$repo_dir" commit -q -m "baseline"
  }

  # --- Negative fixture (rejection): raw jq-composed write dropping all 5 summaries, adding 2 ---
  # This mirrors the observed 5-dropped/2-added incident shape, and the mutation is a literal,
  # hand-composed `jq '... .artifacts = [...]' > tmp && mv tmp state.json` sequence -- not a
  # helper call -- which is what proves the check is writer-agnostic.
  d5_neg_dir="$WORKDIR/d5-negative"
  make_d5_baseline "$d5_neg_dir"
  d5_neg_state="$d5_neg_dir/specs/state.json"
  d5_tmp="$(mktemp)"
  jq '(.active_projects[0]).artifacts =
        [(.active_projects[0]).artifacts[] | select(.type == "summary" | not)]
        + [{"path":"specs/042_d5/summaries/06_s6.md","type":"summary","summary":"s6"},
           {"path":"specs/042_d5/summaries/07_s7.md","type":"summary","summary":"s7"}]' \
    "$d5_neg_state" > "$d5_tmp" && mv "$d5_tmp" "$d5_neg_state"

  out=$(bash "$D5_VALIDATOR" --deep "$d5_neg_state" 2>&1)
  rc=$?
  if [[ "$rc" -ne 0 ]] && grep -q "Artifact loss: project_number 42, type 'summary'" <<< "$out" \
      && grep -q "removed=5 added=2" <<< "$out"; then
    common_test_pass "D5 negative fixture: 5-dropped/2-added summary loss (raw jq write) -> FAIL naming project, type, counts, paths"
  else
    common_test_fail "D5 negative fixture: expected FAIL naming project 42/type summary/removed=5 added=2 (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Positive fixture (opt-in accepted): the IDENTICAL mutated fixture, re-run with the flag ---
  out=$(bash "$D5_VALIDATOR" --deep --allow-artifact-removal 42 "$d5_neg_state" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "ALLOWED by --allow-artifact-removal" <<< "$out"; then
    common_test_pass "D5 positive fixture: identical mutation accepted under --allow-artifact-removal 42, opt-in line logged"
  else
    common_test_fail "D5 positive fixture: expected exit 0 with opt-in line under --allow-artifact-removal 42 (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Regression fixture (sanctioned supersession): 1-for-1 same-type (report) replacement ---
  d5_reg_dir="$WORKDIR/d5-regression"
  make_d5_baseline "$d5_reg_dir"
  d5_reg_state="$d5_reg_dir/specs/state.json"
  d5_tmp="$(mktemp)"
  jq '(.active_projects[0]).artifacts =
        [(.active_projects[0]).artifacts[] | select(.type == "report" | not)]
        + [{"path":"specs/042_d5/reports/02_r2.md","type":"report","summary":"r2"}]' \
    "$d5_reg_state" > "$d5_tmp" && mv "$d5_tmp" "$d5_reg_state"

  out=$(bash "$D5_VALIDATOR" --deep "$d5_reg_state" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && ! grep -q "Artifact loss" <<< "$out"; then
    common_test_pass "D5 regression fixture: 1-for-1 same-type (report) supersession passes with no finding"
  else
    common_test_fail "D5 regression fixture: expected exit 0 with no artifact-loss finding for 1-for-1 report supersession (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Pure-append fixture: adding one artifact with nothing removed ---
  d5_app_dir="$WORKDIR/d5-append"
  make_d5_baseline "$d5_app_dir"
  d5_app_state="$d5_app_dir/specs/state.json"
  d5_tmp="$(mktemp)"
  jq '(.active_projects[0]).artifacts += [{"path":"specs/042_d5/reports/02_r2.md","type":"report","summary":"r2"}]' \
    "$d5_app_state" > "$d5_tmp" && mv "$d5_tmp" "$d5_app_state"

  out=$(bash "$D5_VALIDATOR" --deep "$d5_app_state" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && ! grep -q "Artifact loss" <<< "$out"; then
    common_test_pass "D5 pure-append fixture: adding one artifact with nothing removed passes with no finding"
  else
    common_test_fail "D5 pure-append fixture: expected exit 0 with no artifact-loss finding (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Untyped-entry fixture: dropping both untyped entries, adding none ---
  d5_unt_dir="$WORKDIR/d5-untyped"
  make_d5_baseline "$d5_unt_dir"
  d5_unt_state="$d5_unt_dir/specs/state.json"
  d5_tmp="$(mktemp)"
  jq '(.active_projects[0]).artifacts =
        [(.active_projects[0]).artifacts[] | select(has("type"))]' \
    "$d5_unt_state" > "$d5_tmp" && mv "$d5_tmp" "$d5_unt_state"

  out=$(bash "$D5_VALIDATOR" --deep "$d5_unt_state" 2>&1)
  rc=$?
  if [[ "$rc" -ne 0 ]] && grep -q "type '(untyped)'" <<< "$out" && grep -q "removed=2 added=0" <<< "$out"; then
    common_test_pass "D5 untyped-entry fixture: dropping 2 untyped entries with none added -> FAIL under sentinel grouping"
  else
    common_test_fail "D5 untyped-entry fixture: expected FAIL naming type (untyped), removed=2 added=0 (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Scoped-flag fixture: wrong-type opt-in must not over-permit a different type's loss ---
  d5_scoped_dir="$WORKDIR/d5-scoped"
  make_d5_baseline "$d5_scoped_dir"
  d5_scoped_state="$d5_scoped_dir/specs/state.json"
  d5_tmp="$(mktemp)"
  jq '(.active_projects[0]).artifacts =
        [(.active_projects[0]).artifacts[] | select(.type == "summary" | not)]
        + [{"path":"specs/042_d5/summaries/06_s6.md","type":"summary","summary":"s6"},
           {"path":"specs/042_d5/summaries/07_s7.md","type":"summary","summary":"s7"}]' \
    "$d5_scoped_state" > "$d5_tmp" && mv "$d5_tmp" "$d5_scoped_state"

  out=$(bash "$D5_VALIDATOR" --deep --allow-artifact-removal 42:report "$d5_scoped_state" 2>&1)
  rc=$?
  if [[ "$rc" -ne 0 ]] && grep -q "Artifact loss: project_number 42, type 'summary'" <<< "$out"; then
    common_test_pass "D5 scoped-flag fixture: --allow-artifact-removal 42:report does not over-permit a summary-type loss"
  else
    common_test_fail "D5 scoped-flag fixture: expected FAIL for summary loss even with --allow-artifact-removal 42:report (rc=$rc)"
    common_test_info "$out"
  fi
fi

# =====================================================================
# Check 8 (coarse blast-radius) / Check 9 (duplicate) / --fix fixtures
# =====================================================================
if [[ -z "$FS_VALIDATOR" ]]; then
  common_test_info "SKIPPING Check 8/Check 9/--fix fixtures: no candidate validator (source-store or"
  common_test_info "deployed) contains BOTH Check 8 and Check 9 (grepped for \"Check 8\" and \"Check 9\")."
  common_test_info "Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
  common_test_info "Ensure agent-system/extensions/core/scripts/validate-state.sh is up to date (and, for the"
  common_test_info "deployed candidate, that a deploy has run) before re-running this suite."
else
  common_test_info "Check 8/Check 9/--fix fixtures running against: $FS_VALIDATOR (confirmed to contain Check 8 and Check 9)"

  # --- Check 8 fixture: one directory-shaped entry overlapping >= 3 non-terminal tasks ---
  # project_number 1 declares "shared/lib/" (trailing slash); 2, 3, 4 each declare a distinct
  # file underneath it, so scopes_overlap_first fires for all three -> blast radius 3, meeting the
  # N=3 default threshold.
  cat > "$WORKDIR/coarse-fixture.json" <<'JSON'
{
  "next_project_number": 5,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z",
     "file_scope": ["shared/lib/"]},
    {"project_number": 2, "project_name": "b", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z",
     "file_scope": ["shared/lib/foo.sh"]},
    {"project_number": 3, "project_name": "c", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z",
     "file_scope": ["shared/lib/bar.sh"]},
    {"project_number": 4, "project_name": "d", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z",
     "file_scope": ["shared/lib/baz.sh"]}
  ]
}
JSON
  out=$(bash "$FS_VALIDATOR" "$WORKDIR/coarse-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Coarse file_scope declaration: project_number 1, entry 'shared/lib/' overlaps 3 distinct non-terminal task(s): 2,3,4" <<< "$out"; then
    common_test_pass "Check 8 fixture: coarse directory-shaped entry overlapping 3 non-terminal tasks -> named WARN, exit 0"
  else
    common_test_fail "Check 8 fixture: expected exit 0 with the named Check 8 WARN line (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Threshold fixture: same coarse fixture, FILE_SCOPE_COARSE_MIN_OVERLAP above the measured
  # radius (3) -> no Coarse WARN ---
  out=$(FILE_SCOPE_COARSE_MIN_OVERLAP=4 bash "$FS_VALIDATOR" "$WORKDIR/coarse-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && ! grep -q "Coarse file_scope declaration" <<< "$out"; then
    common_test_pass "Check 8 threshold fixture: FILE_SCOPE_COARSE_MIN_OVERLAP=4 (above the measured radius of 3) suppresses the WARN"
  else
    common_test_fail "Check 8 threshold fixture: expected exit 0 with no Coarse WARN under min-overlap=4 (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 9 fixture: one exact duplicate (Class A) and one normalization-equivalent pair
  # (Class B) in the same file_scope array -> both classes fire with distinct labels, exit 0 ---
  cat > "$WORKDIR/dup-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z",
     "file_scope": ["docs/README.md", "docs/README.md", "src/foo/", "src/foo"]}
  ]
}
JSON
  out=$(bash "$FS_VALIDATOR" "$WORKDIR/dup-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "Duplicate file_scope entry (Class A, exact -- repairable by --fix): project_number 1, entry 'docs/README.md' appears 2 times" <<< "$out" \
      && grep -q "Duplicate file_scope entry (Class B, normalization-equivalent -- NOT auto-repaired): project_number 1, entries 'src/foo' and 'src/foo/' collide after normalization" <<< "$out"; then
    common_test_pass "Check 9 fixture: exact duplicate (Class A) and normalization-equivalent (Class B) both fire with distinct labels, exit 0"
  else
    common_test_fail "Check 9 fixture: expected exit 0 with both Class A and Class B WARN lines (rc=$rc)"
    common_test_info "$out"
  fi

  # --- --fix fixture: exact duplicates removed order-preservingly (project 1, Class A),
  # Class B untouched (project 2), null-valued file_scope untouched (project 3 -- this is the
  # crash-triggering shape: has("file_scope") is true for a literal null, so a has()-gated
  # mutation filter aborts jq mid-reduce on this entry), absent-key file_scope untouched
  # (project 4), other fields unchanged. D3 requires --fix to write ONLY through a DEPLOYED
  # state-write.sh, so this fixture's state file is placed inside THIS repo's own git tree
  # (under specs/) rather than the generic $WORKDIR (which sits outside the repo, under /tmp,
  # where no deployed tree can resolve) -- letting the D3 git-toplevel candidate reach the real
  # deployed .claude/scripts/state-write.sh, exactly as a real invocation would. Gracefully
  # SKIPPED (not FAILED) when no deployed state-write.sh exists yet (e.g. before a first deploy).
  if [[ -f "$REPO_ROOT/.claude/scripts/state-write.sh" ]]; then
    FIX_FIXTURE_DIR="$REPO_ROOT/specs/_tmp_fso_fix_fixture_$$"
    mkdir -p "$FIX_FIXTURE_DIR"
    cat > "$FIX_FIXTURE_DIR/state.json" <<'JSON'
{
  "next_project_number": 5,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z",
     "dependencies": [],
     "file_scope": ["docs/README.md", "src/foo.lua", "docs/README.md", "src/bar.lua", "src/foo.lua"]},
    {"project_number": 2, "project_name": "b", "status": "not_started", "task_type": "general",
     "created": "2026-01-02T00:00:00Z", "last_updated": "2026-01-02T00:00:00Z",
     "dependencies": [],
     "file_scope": ["src/foo/", "src/foo"]},
    {"project_number": 3, "project_name": "c", "status": "not_started", "task_type": "general",
     "created": "2026-01-03T00:00:00Z", "last_updated": "2026-01-03T00:00:00Z",
     "dependencies": [],
     "file_scope": null},
    {"project_number": 4, "project_name": "d", "status": "not_started", "task_type": "general",
     "created": "2026-01-04T00:00:00Z", "last_updated": "2026-01-04T00:00:00Z",
     "dependencies": []}
  ]
}
JSON
    cp "$FIX_FIXTURE_DIR/state.json" "$FIX_FIXTURE_DIR/state.json.orig"

    out=$(bash "$FS_VALIDATOR" --fix "$FIX_FIXTURE_DIR/state.json" 2>&1)
    rc=$?
    fix_fs1=$(jq -c '.active_projects[] | select(.project_number==1) | .file_scope' "$FIX_FIXTURE_DIR/state.json" 2>/dev/null)
    fix_fs2=$(jq -c '.active_projects[] | select(.project_number==2) | .file_scope' "$FIX_FIXTURE_DIR/state.json" 2>/dev/null)
    fix_p3_null=$(jq -r '.active_projects[] | select(.project_number==3) | [has("file_scope"), (.file_scope == null)] | @tsv' "$FIX_FIXTURE_DIR/state.json" 2>/dev/null)
    fix_p4_has_key=$(jq -r '.active_projects[] | select(.project_number==4) | has("file_scope")' "$FIX_FIXTURE_DIR/state.json" 2>/dev/null)
    fix_other_diff=$(diff <(jq -S 'del(.active_projects[].file_scope)' "$FIX_FIXTURE_DIR/state.json.orig") \
                           <(jq -S 'del(.active_projects[].file_scope)' "$FIX_FIXTURE_DIR/state.json"))
    # rc is 1, not 0: project 3's file_scope stays a literal null (the whole point of this
    # fixture -- --fix must not mutate it), and null_value is FAIL-promoted (2026-10-03), so the
    # validation pass --fix runs before writing now reports exit 1. This is Check 10's FAIL firing
    # correctly on exactly the shape --fix deliberately leaves untouched, not a --fix regression.
    if [[ "$rc" -eq 1 ]] \
        && [[ "$fix_fs1" == '["docs/README.md","src/foo.lua","src/bar.lua"]' ]] \
        && [[ "$fix_fs2" == '["src/foo/","src/foo"]' ]] \
        && [[ "$fix_p3_null" == $'true\ttrue' ]] \
        && [[ "$fix_p4_has_key" == "false" ]] \
        && [[ -z "$fix_other_diff" ]] \
        && grep -q "file_scope null_value: project_number 3 (c)" <<< "$out" \
        && ! grep -q -- '--fix: state-write.sh failed' <<< "$out"; then
      common_test_pass "--fix fixture: exact duplicates removed order-preservingly (project 1), Class B untouched (project 2), null-valued file_scope untouched (project 3, now FAIL-promoted and correctly reported), absent-key file_scope untouched (project 4), other fields unchanged"
    else
      common_test_fail "--fix fixture: expected order-preserving dedup on project 1, untouched Class B on project 2, null-valued project 3 untouched and FAIL-reported, absent-key project 4 untouched, unchanged other fields, and no state-write.sh failure (rc=$rc)"
      common_test_info "$out"
      common_test_info "project 1 file_scope: $fix_fs1"
      common_test_info "project 2 file_scope: $fix_fs2"
      common_test_info "project 3 has(file_scope)\\tis-null: $fix_p3_null"
      common_test_info "project 4 has(file_scope): $fix_p4_has_key"
      common_test_info "other-fields diff: $fix_other_diff"
    fi
    rm -rf "$FIX_FIXTURE_DIR"
  else
    common_test_info "SKIPPING --fix fixture: no deployed state-write.sh at $REPO_ROOT/.claude/scripts/state-write.sh"
    common_test_info "(run bash .claude/scripts/deploy-headless.sh first, then re-run this suite)"
  fi
fi

# =====================================================================
# Check 10 (missing/null/empty file_scope) / Check 11 (glob file_scope) / --strict / --fix
# non-manufacture fixtures
# =====================================================================
if [[ -z "$SCOPE_VALIDATOR" ]]; then
  common_test_info "SKIPPING Check 10/Check 11/--strict fixtures: no candidate validator (source-store or"
  common_test_info "deployed) contains BOTH Check 10 and Check 11 (grepped for \"Check 10\" and \"Check 11\")."
  common_test_info "Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
  common_test_info "Ensure agent-system/extensions/core/scripts/validate-state.sh is up to date (and, for the"
  common_test_info "deployed candidate, that a deploy has run) before re-running this suite."
else
  common_test_info "Check 10/Check 11/--strict fixtures running against: $SCOPE_VALIDATOR (confirmed to contain Check 10 and Check 11)"

  # --- Check 10 fixture: one entry each of missing_key / null_value / empty_array / a concrete
  # (unaffected) entry, all non-terminal -> all three sub-state lines plus the summary counts.
  # null_value is now FAIL-promoted (2026-10-03): this blended fixture exits 1, not 0, and carries
  # both the per-finding FAIL line and the aggregate "file_scope literal-null: N finding(s)" FAIL
  # line, alongside the unpromoted missing_key/empty_array WARN lines ---
  cat > "$WORKDIR/scope10-fixture.json" <<'JSON'
{
  "next_project_number": 5,
  "active_projects": [
    {"project_number": 1, "project_name": "cand-missing", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"},
    {"project_number": 2, "project_name": "cand-null", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": null},
    {"project_number": 3, "project_name": "cand-empty", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": []},
    {"project_number": 4, "project_name": "cand-ok", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["a/b.sh"]}
  ]
}
JSON
  out=$(bash "$SCOPE_VALIDATOR" "$WORKDIR/scope10-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 1 ]] \
      && grep -q "file_scope missing_key: project_number 1 (cand-missing)" <<< "$out" \
      && grep -q "file_scope null_value: project_number 2 (cand-null)" <<< "$out" \
      && grep -q "file_scope empty_array: project_number 3 (cand-empty)" <<< "$out" \
      && grep -q "file_scope visibility: 1 missing-key, 1 literal-null, 1 empty-array, out of 4 non-terminal task(s)" <<< "$out" \
      && grep -q "file_scope literal-null: 1 finding(s)" <<< "$out" \
      && grep -q "STATE VALIDATION FAILED" <<< "$out"; then
    common_test_pass "Check 10 fixture: missing_key/null_value/empty_array all fire with distinct sub-state lines plus a summary count line and the promoted null_value FAIL, exit 1"
  else
    common_test_fail "Check 10 fixture: expected exit 1 with all three sub-state lines, the summary line, and the null_value FAIL lines (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 10 pure-null_value fixture: a single non-terminal entry with a literal null
  # file_scope, no missing_key or empty_array entries at all -- pins the FAIL independently of
  # the blended fixture above, confirming the promotion fires on its own rather than only in
  # combination with the other two sub-states ---
  cat > "$WORKDIR/scope10-nullonly-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {"project_number": 1, "project_name": "cand-null-only", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": null}
  ]
}
JSON
  out=$(bash "$SCOPE_VALIDATOR" "$WORKDIR/scope10-nullonly-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 1 ]] \
      && grep -q "file_scope null_value: project_number 1 (cand-null-only)" <<< "$out" \
      && grep -q "file_scope literal-null: 1 finding(s)" <<< "$out" \
      && ! grep -q "missing_key\|empty_array" <<< "$out" \
      && grep -q "STATE VALIDATION FAILED" <<< "$out"; then
    common_test_pass "Check 10 pure-null_value fixture: a lone literal-null entry FAILs on its own, no missing_key/empty_array finding present"
  else
    common_test_fail "Check 10 pure-null_value fixture: expected exit 1 with the FAIL lines and no missing_key/empty_array finding (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 10 display-cap fixture: 12 missing_key entries (sorted ahead by project_number,
  # exceeding the 10-item WARN display cap) plus one null_value entry at a HIGH project_number
  # that sorts past the cap -- regression guard for the display-cap exemption. Without the
  # exemption, a null_value finding sorting past the cap would emit no FAIL line and the
  # promotion would silently regress to cosmetic the moment missing_key findings outnumber 10 ---
  {
    echo '{'
    echo '  "next_project_number": 1000,'
    echo '  "active_projects": ['
    for i in $(seq 1 12); do
      echo "    {\"project_number\": $i, \"project_name\": \"cand-missing-$i\", \"status\": \"not_started\", \"task_type\": \"general\", \"created\": \"2026-01-01T00:00:00Z\", \"last_updated\": \"2026-01-01T00:00:00Z\"},"
    done
    echo '    {"project_number": 999, "project_name": "cand-null-high", "status": "not_started", "task_type": "general", "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": null}'
    echo '  ]'
    echo '}'
  } > "$WORKDIR/scope10-displaycap-fixture.json"
  out=$(bash "$SCOPE_VALIDATOR" "$WORKDIR/scope10-displaycap-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 1 ]] \
      && grep -q "file_scope null_value: project_number 999 (cand-null-high)" <<< "$out" \
      && grep -q "file_scope literal-null: 1 finding(s)" <<< "$out" \
      && grep -q "more file_scope visibility finding(s) not shown" <<< "$out"; then
    common_test_pass "Check 10 display-cap fixture: a null_value finding sorting past the 10-item WARN cap still produces a FAIL line"
  else
    common_test_fail "Check 10 display-cap fixture: expected exit 1 with the high-project_number null_value FAIL line surviving the display cap (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 10 negative fixture: the sole non-terminal entry declares a concrete non-empty
  # file_scope -> the log_pass negative fires, no Check 10 WARN ---
  cat > "$WORKDIR/scope10-negative-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {"project_number": 1, "project_name": "cand-ok", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["a/b.sh"]}
  ]
}
JSON
  out=$(bash "$SCOPE_VALIDATOR" "$WORKDIR/scope10-negative-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "No missing/null/empty file_scope found among 1 non-terminal task(s)" <<< "$out" \
      && ! grep -q "file_scope visibility:" <<< "$out"; then
    common_test_pass "Check 10 negative fixture: every non-terminal entry declares a non-empty file_scope -> log_pass, no WARN"
  else
    common_test_fail "Check 10 negative fixture: expected exit 0 with the log_pass negative and no Check 10 WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 10 terminal-exclusion fixture: a completed entry with no file_scope key must NOT
  # produce a finding (confirming the non-terminal filter); the sole non-terminal entry declares
  # a concrete scope, so the log_pass negative fires against a denominator of 1, not 2 ---
  cat > "$WORKDIR/scope10-terminal-fixture.json" <<'JSON'
{
  "next_project_number": 3,
  "active_projects": [
    {"project_number": 1, "project_name": "cand-terminal", "status": "completed", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"},
    {"project_number": 2, "project_name": "cand-ok", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["a/b.sh"]}
  ]
}
JSON
  out=$(bash "$SCOPE_VALIDATOR" "$WORKDIR/scope10-terminal-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "No missing/null/empty file_scope found among 1 non-terminal task(s)" <<< "$out" \
      && ! grep -q "cand-terminal" <<< "$out"; then
    common_test_pass "Check 10 terminal-exclusion fixture: a completed entry with no file_scope produces no finding"
  else
    common_test_fail "Check 10 terminal-exclusion fixture: expected the terminal entry excluded from both the finding set and the denominator (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 11 fixture: a glob-shaped entry fires the named WARN; a non-glob control entry
  # must not ---
  cat > "$WORKDIR/scope11-fixture.json" <<'JSON'
{
  "next_project_number": 3,
  "active_projects": [
    {"project_number": 1, "project_name": "cand-glob", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["*/agents/**"]},
    {"project_number": 2, "project_name": "cand-plain", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["a/b/c.sh"]}
  ]
}
JSON
  out=$(bash "$SCOPE_VALIDATOR" "$WORKDIR/scope11-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "Glob-shaped file_scope entry: project_number 1, entry '\*/agents/\*\*'" <<< "$out" \
      && ! grep -q "Glob-shaped file_scope entry: project_number 2" <<< "$out"; then
    common_test_pass "Check 11 fixture: glob-shaped entry fires the named WARN, non-glob control entry does not, exit 0"
  else
    common_test_fail "Check 11 fixture: expected the named Check 11 WARN for project 1 only (rc=$rc)"
    common_test_info "$out"
  fi

  # --- WARN-only fixture: one missing_key entry, one empty_array entry, one concrete-scope
  # control, all non-terminal, deliberately NO null_value entry -- this is the fixture the
  # --strict assertion below exercises, since scope10-fixture.json now FAILs in default mode
  # (null_value is FAIL-promoted) and would take the plain "STATE VALIDATION FAILED" branch
  # before the --strict summary branch is ever reached, silently stopping the --strict assertion
  # from testing what it claims to test ---
  cat > "$WORKDIR/scope10-warnonly-fixture.json" <<'JSON'
{
  "next_project_number": 4,
  "active_projects": [
    {"project_number": 1, "project_name": "cand-missing", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"},
    {"project_number": 2, "project_name": "cand-empty", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": []},
    {"project_number": 3, "project_name": "cand-ok", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["a/b.sh"]}
  ]
}
JSON
  out=$(bash "$SCOPE_VALIDATOR" "$WORKDIR/scope10-warnonly-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "file_scope missing_key: project_number 1 (cand-missing)" <<< "$out" \
      && grep -q "file_scope empty_array: project_number 2 (cand-empty)" <<< "$out" \
      && ! grep -q "null_value\|literal-null: " <<< "$out"; then
    common_test_pass "Check 10 WARN-only fixture: missing_key/empty_array fire as WARN with no null_value, exit 0"
  else
    common_test_fail "Check 10 WARN-only fixture: expected exit 0 with missing_key/empty_array WARN lines and no null_value finding (rc=$rc)"
    common_test_info "$out"
  fi

  # --- --strict fixtures: the WARN-only Check 10 fixture becomes exit 1 under --strict; the
  # warning-free negative fixture stays exit 0 under --strict ---
  out=$(bash "$SCOPE_VALIDATOR" --strict "$WORKDIR/scope10-warnonly-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 1 ]] && grep -q "STATE VALIDATION FAILED (--strict:" <<< "$out"; then
    common_test_pass "--strict fixture: a WARN-only Check 10 finding becomes exit 1 under --strict"
  else
    common_test_fail "--strict fixture: expected exit 1 with the strict-mode summary line against the WARN-only Check 10 fixture (rc=$rc)"
    common_test_info "$out"
  fi

  out=$(bash "$SCOPE_VALIDATOR" --strict "$WORKDIR/scope10-negative-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]]; then
    common_test_pass "--strict fixture: a warning-free fixture still exits 0 under --strict"
  else
    common_test_fail "--strict fixture: expected exit 0 against a warning-free fixture under --strict (rc=$rc)"
    common_test_info "$out"
  fi

  # --- --fix non-manufacture fixture (D4): an entry with no file_scope key must still have no
  # file_scope key after --fix, alongside a sibling entry with an exact duplicate so --fix
  # actually performs a repair in the same run. Placed inside THIS repo's own git tree (matching
  # the existing --fix fixture above), since --fix writes only through a DEPLOYED
  # state-write.sh. Gracefully SKIPPED (not FAILED) when no deployed state-write.sh exists yet.
  if [[ -f "$REPO_ROOT/.claude/scripts/state-write.sh" ]]; then
    NOMFG_FIXTURE_DIR="$REPO_ROOT/specs/_tmp_scope_nomfg_fixture_$$"
    mkdir -p "$NOMFG_FIXTURE_DIR"
    cat > "$NOMFG_FIXTURE_DIR/state.json" <<'JSON'
{
  "next_project_number": 3,
  "active_projects": [
    {"project_number": 1, "project_name": "a", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z",
     "dependencies": [],
     "file_scope": ["docs/README.md", "docs/README.md", "src/foo.lua"]},
    {"project_number": 2, "project_name": "b", "status": "not_started", "task_type": "general",
     "created": "2026-01-02T00:00:00Z", "last_updated": "2026-01-02T00:00:00Z",
     "dependencies": []}
  ]
}
JSON
    out=$(bash "$SCOPE_VALIDATOR" --fix "$NOMFG_FIXTURE_DIR/state.json" 2>&1)
    rc=$?
    nomfg_fs1=$(jq -c '.active_projects[] | select(.project_number==1) | .file_scope' "$NOMFG_FIXTURE_DIR/state.json" 2>/dev/null)
    nomfg_p2_has_key=$(jq -r '.active_projects[] | select(.project_number==2) | has("file_scope")' "$NOMFG_FIXTURE_DIR/state.json" 2>/dev/null)
    if [[ "$rc" -eq 0 ]] \
        && [[ "$nomfg_fs1" == '["docs/README.md","src/foo.lua"]' ]] \
        && [[ "$nomfg_p2_has_key" == "false" ]]; then
      common_test_pass "--fix non-manufacture fixture (D4): project 1's exact duplicate is repaired, project 2 still has no file_scope key"
    else
      common_test_fail "--fix non-manufacture fixture: expected project 1 deduped and project 2 to remain keyless (rc=$rc)"
      common_test_info "$out"
      common_test_info "project 1 file_scope: $nomfg_fs1"
      common_test_info "project 2 has file_scope key: $nomfg_p2_has_key"
    fi
    rm -rf "$NOMFG_FIXTURE_DIR"
  else
    common_test_info "SKIPPING --fix non-manufacture fixture: no deployed state-write.sh at $REPO_ROOT/.claude/scripts/state-write.sh"
    common_test_info "(run bash .claude/scripts/deploy-headless.sh first, then re-run this suite)"
  fi
fi

# =====================================================================
# Check 11 widened-population fixtures (terminal tasks + the scope statement)
# =====================================================================
# Gated on a NEW token pair unique to the widened validator, deliberately NOT reusing the
# "Check 10"/"Check 11" gate above: those two labels exist in every historical copy of this
# script, so a pre-widening deployed candidate would satisfy them and these fixtures would fail
# spuriously against it instead of skipping. Same precedent as ARCHIVE_VALIDATOR's "Check A6"
# gate -- grep the most specific string the change actually introduced. Both tokens are drawn
# from text that exists only after the widening: the scope statement's own phrasing and the
# terminal-population WARN.
resolve_content_gated C11WIDE_VALIDATOR "validate-state.sh (Check 11 widened population)" \
  "terminal active_projects file_scope entry" "Glob-shaped file_scope entry on a terminal task"

if [[ -z "$C11WIDE_VALIDATOR" ]]; then
  common_test_info "SKIPPING Check 11 widened-population fixtures: no candidate validator (source-store or"
  common_test_info "deployed) contains both the widened scope statement and the terminal-population WARN text."
  common_test_info "Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
  common_test_info "Ensure agent-system/extensions/core/scripts/validate-state.sh is up to date (and, for the"
  common_test_info "deployed candidate, that a deploy has run) before re-running this suite."
else
  common_test_info "Check 11 widened-population fixtures running against: $C11WIDE_VALIDATOR (confirmed to contain the widened scope statement and the terminal-population WARN)"

  # --- Terminal-glob fixture: the regression this check exists to catch. A COMPLETED (terminal)
  # task carries a trailing-asterisk file_scope entry -- the `ls -F` executable-marker artifact
  # shape, not a deliberate glob. Before the widening this entry was structurally invisible to
  # Check 11 and the run reported PASS over it. Assertions: the terminal-population WARN fires
  # for it; the non-terminal control still draws the ORIGINAL message verbatim (its text is
  # deliberately parallel to orchestrate-predispatch-review.sh's Class G message and must not
  # drift); the plain-path control draws neither; base-mode exit stays 0 (Check 11 is WARN-only
  # in default mode, and the widening does not change that) ---
  cat > "$WORKDIR/scope11-terminal-fixture.json" <<'JSON'
{
  "next_project_number": 4,
  "active_projects": [
    {"project_number": 1, "project_name": "cand-terminal-glob", "status": "completed", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["tests/test_foo.py*"]},
    {"project_number": 2, "project_name": "cand-nonterminal-glob", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["*/agents/**"]},
    {"project_number": 3, "project_name": "cand-plain", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["a/b/c.sh"]}
  ]
}
JSON
  out=$(bash "$C11WIDE_VALIDATOR" "$WORKDIR/scope11-terminal-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "Glob-shaped file_scope entry on a terminal task: project_number 1, entry 'tests/test_foo\.py\*'" <<< "$out" \
      && grep -q "Glob-shaped file_scope entry: project_number 2, entry '\*/agents/\*\*'" <<< "$out" \
      && ! grep -q "project_number 3, entry" <<< "$out"; then
    common_test_pass "Check 11 terminal fixture: a trailing-asterisk entry on a COMPLETED task fires the terminal-population WARN, the non-terminal control keeps the original message, exit 0"
  else
    common_test_fail "Check 11 terminal fixture: expected the terminal-population WARN for project 1, the verbatim original WARN for project 2, and nothing for project 3 (rc=$rc)"
    common_test_info "$out"
  fi

  # --- The terminal finding joins the --strict promotion path like every other Check 11 finding:
  # exit 1 under --strict against the SAME fixture that exits 0 without it. This is the one real
  # behavioural change of the widening, and it is pinned here rather than left to prose ---
  out=$(bash "$C11WIDE_VALIDATOR" --strict "$WORKDIR/scope11-terminal-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 1 ]] && grep -q "STATE VALIDATION FAILED (--strict:" <<< "$out"; then
    common_test_pass "Check 11 terminal fixture under --strict: a terminal-task glob finding becomes exit 1, same promotion path as a non-terminal one"
  else
    common_test_fail "Check 11 terminal fixture under --strict: expected exit 1 with the strict-mode summary line (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Scope-statement fixture: zero glob entries across a MIXED terminal/non-terminal
  # population. This is what makes the PASS line's scope statement falsifiable rather than
  # cosmetic -- it pins the two counts (which require the terminal population to actually be
  # counted) and the archive-exclusion clause, and confirms a clean store still exits 0 under
  # --strict, i.e. that the scope statement rides log_pass and never increments WARNINGS ---
  cat > "$WORKDIR/scope11-scopestatement-fixture.json" <<'JSON'
{
  "next_project_number": 3,
  "active_projects": [
    {"project_number": 1, "project_name": "cand-terminal-plain", "status": "completed", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["a/b.sh", "c/d.sh"]},
    {"project_number": 2, "project_name": "cand-nonterminal-plain", "status": "not_started", "task_type": "general",
     "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z", "file_scope": ["e/f.sh"]}
  ]
}
JSON
  out=$(bash "$C11WIDE_VALIDATOR" "$WORKDIR/scope11-scopestatement-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "No glob-shaped file_scope entries found -- scanned 1 non-terminal and 2 terminal active_projects file_scope entry(ies)" <<< "$out" \
      && grep -q "archived_projects/completed_projects are covered by no check" <<< "$out"; then
    common_test_pass "Check 11 scope-statement fixture: the PASS line names both populations it scanned (1 non-terminal, 2 terminal) and the uncovered archive arrays"
  else
    common_test_fail "Check 11 scope-statement fixture: expected the PASS line to name both entry counts and the archive exclusion (rc=$rc)"
    common_test_info "$out"
  fi

  out=$(bash "$C11WIDE_VALIDATOR" --strict "$WORKDIR/scope11-scopestatement-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]]; then
    common_test_pass "Check 11 scope-statement fixture under --strict: the scope statement rides log_pass, so a glob-free store still exits 0"
  else
    common_test_fail "Check 11 scope-statement fixture under --strict: expected exit 0 -- a nonzero exit here means the scope statement was emitted as a WARN (rc=$rc)"
    common_test_info "$out"
  fi
fi

# =====================================================================
# Widened-field ruling fixtures (Checks 3/4 advisory-first posture) + schema/validator drift test
# =====================================================================
# mode=source-store resolution (same precedent as D5_VALIDATOR/FS_VALIDATOR/SCOPE_VALIDATOR
# above, via resolve_content_gated): these fixtures exercise the widened fields and the
# advisory-first posture without depending on a prior deploy step. A candidate is trusted only
# after grepping for both "resume_phase" (confirms the schema-widening-mirroring
# KNOWN_ENTRY_FIELDS entry landed) and "model it there and in KNOWN_TOP_LEVEL_FIELDS" (confirms
# Check 3's advisory WARN message landed), so a stale deployed copy that has neither cannot
# produce a false green.
resolve_content_gated WIDEN_VALIDATOR "validate-state.sh (widened-field fixtures)" \
  "resume_phase" "model it there and in KNOWN_TOP_LEVEL_FIELDS"

if [[ -z "$WIDEN_VALIDATOR" ]]; then
  common_test_info "SKIPPING widened-field fixtures: no candidate validator (source-store or deployed)"
  common_test_info "contains both the resume_phase known-field name and the Check 3 advisory WARN message."
  common_test_info "Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
else
  common_test_info "Widened-field fixtures running against: $WIDEN_VALIDATOR (confirmed to contain the widened fields and the advisory posture)"

  # --- Positive fixture: all five widened fields with realistic values -> exit 0, no Check 3/4
  # finding of any severity ---
  cat > "$WORKDIR/widen-positive-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_goal": "Close the residual repository-hygiene backlog",
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "widened",
      "status": "blocked",
      "task_type": "general",
      "title": "Widened fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "blockers": ["waiting on a Hugging Face write token"],
      "previous_status": "implementing",
      "resume_phase": 1,
      "researched": "2026-06-09T06:07:43Z"
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-positive-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && ! grep -q "Unknown top-level field" <<< "$out" \
      && ! grep -q "Unknown entry field" <<< "$out"; then
    common_test_pass "widened-field positive fixture: active_goal, blockers (array), previous_status, resume_phase, researched all accepted, exit 0, no Check 3/4 finding"
  else
    common_test_fail "widened-field positive fixture: expected exit 0 with no Check 3/4 finding (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Legacy scalar-string blockers tolerated in default mode (transitional tolerance) ---
  cat > "$WORKDIR/widen-scalar-blockers-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "legacy-blockers",
      "status": "blocked",
      "task_type": "general",
      "title": "Legacy scalar blockers",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "blockers": "a plain legacy string, not yet migrated to an array"
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-scalar-blockers-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && ! grep -q "Unknown entry field: blockers" <<< "$out"; then
    common_test_pass "legacy scalar-string blockers fixture: accepted in default mode (transitional tolerance), exit 0"
  else
    common_test_fail "legacy scalar-string blockers fixture: expected exit 0 with no unknown-field finding for blockers (rc=$rc)"
    common_test_info "$out"
  fi

  # --- research_questions on an entry -> no Check 4 finding (regression guard for the
  # pre-existing schema/validator drift this phase closed) ---
  cat > "$WORKDIR/widen-research-questions-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "needs-research",
      "status": "researching",
      "task_type": "general",
      "title": "Research questions fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "research_questions": ["what is x?", "what is y?"]
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-research-questions-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && ! grep -q "Unknown entry field: research_questions" <<< "$out"; then
    common_test_pass "research_questions fixture: no Check 4 finding (regression guard for the pre-existing schema/validator drift)"
  else
    common_test_fail "research_questions fixture: expected exit 0 with no unknown-field finding for research_questions (rc=$rc)"
    common_test_info "$out"
  fi

  # --- route_verdict / route_verdict_history allowlist fixture: an entry carrying both new
  # fields with a well-formed shape produces no Check 4 unknown-entry-field finding and no
  # Check 15 shape finding ---
  cat > "$WORKDIR/widen-route-verdict-positive-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "route-verdict-fixture",
      "status": "planned",
      "task_type": "general",
      "title": "Route verdict fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "route_verdict": {"verdict": "implement", "rationale": "ready", "evidence": ["all phases verified"]},
      "route_verdict_history": [
        {"verdict": "phased_plan", "phase": "research", "dispatch_seq": 3, "timestamp": "2026-01-01T00:00:00Z", "disposition": "accepted"},
        {"verdict": "implement", "phase": "plan", "dispatch_seq": 6, "timestamp": "2026-01-02T00:00:00Z", "disposition": "accepted"}
      ]
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-route-verdict-positive-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && ! grep -q "Unknown entry field: route_verdict" <<< "$out" \
      && ! grep -q "WARN.*Check 15:" <<< "$out"; then
    common_test_pass "route_verdict/route_verdict_history positive fixture: no Check 4 unknown-field finding, no Check 15 shape finding, exit 0"
  else
    common_test_fail "route_verdict/route_verdict_history positive fixture: expected exit 0 with no Check 4/15 finding (rc=$rc)"
    common_test_info "$out"
  fi

  # --- route_verdict shape fixture: an off-enum verdict value WARNs via Check 15 (never FAILs,
  # advisory-first per every neighbouring entry-field check) ---
  cat > "$WORKDIR/widen-route-verdict-bad-value-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "route-verdict-bad-value",
      "status": "planned",
      "task_type": "general",
      "title": "Route verdict bad value fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "route_verdict": {"verdict": "frobnicated", "rationale": "x", "evidence": []}
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-route-verdict-bad-value-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 15:.*route_verdict.verdict 'frobnicated' is not a member of either closed set" <<< "$out"; then
    common_test_pass "route_verdict off-enum-value fixture: Check 15 WARNs (never FAILs), exit still 0"
  else
    common_test_fail "route_verdict off-enum-value fixture: expected exit 0 with a Check 15 WARN naming the off-enum value (rc=$rc)"
    common_test_info "$out"
  fi

  # --- route_verdict shape fixture: hold_until with no condition WARNs via Check 15 ---
  cat > "$WORKDIR/widen-route-verdict-conditionless-hold-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "route-verdict-conditionless-hold",
      "status": "planned",
      "task_type": "general",
      "title": "Route verdict conditionless hold fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "route_verdict": {"verdict": "hold_until", "rationale": "x", "evidence": []}
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-route-verdict-conditionless-hold-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 15:.*hold_until.*but carries no condition" <<< "$out"; then
    common_test_pass "route_verdict conditionless-hold_until fixture: Check 15 WARNs (never FAILs), exit still 0"
  else
    common_test_fail "route_verdict conditionless-hold_until fixture: expected exit 0 with a Check 15 WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- route_verdict_history shape fixture: an entry missing a required key WARNs via Check 15 ---
  cat > "$WORKDIR/widen-route-verdict-history-malformed-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "route-verdict-history-malformed",
      "status": "planned",
      "task_type": "general",
      "title": "Route verdict history malformed fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "route_verdict_history": [
        {"verdict": "implement", "phase": "plan", "dispatch_seq": 6, "timestamp": "2026-01-02T00:00:00Z"}
      ]
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-route-verdict-history-malformed-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 15:.*route_verdict_history entry is missing required key(s): disposition" <<< "$out"; then
    common_test_pass "route_verdict_history malformed-entry fixture: Check 15 WARNs naming the missing key, exit still 0"
  else
    common_test_fail "route_verdict_history malformed-entry fixture: expected exit 0 with a Check 15 WARN naming 'disposition' (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 16 positive fixture: a well-formed blocked_cause on a blocked entry produces no
  # Check 4 unknown-field finding and no Check 16 shape finding ---
  cat > "$WORKDIR/widen-blocked-cause-positive-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "blocked-cause-fixture",
      "status": "blocked",
      "task_type": "general",
      "title": "Blocked cause fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "blocked_cause": {"kind": "needs_human", "detail": "task is needs_human"}
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-blocked-cause-positive-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && ! grep -q "Unknown entry field: blocked_cause" <<< "$out" \
      && ! grep -q "WARN.*Check 16:" <<< "$out"; then
    common_test_pass "blocked_cause positive fixture: no Check 4 unknown-field finding, no Check 16 shape finding, exit 0"
  else
    common_test_fail "blocked_cause positive fixture: expected exit 0 with no Check 4/16 finding (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 16: an orphaned blocked_cause (status is NOT blocked) WARNs ---
  cat > "$WORKDIR/widen-blocked-cause-orphaned-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "blocked-cause-orphaned",
      "status": "implementing",
      "task_type": "general",
      "title": "Blocked cause orphaned fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "blocked_cause": {"kind": "failed", "detail": "x"}
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-blocked-cause-orphaned-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 16:.*blocked_cause is present but status is 'implementing', not 'blocked'" <<< "$out"; then
    common_test_pass "blocked_cause orphaned fixture: Check 16 WARNs (never FAILs), exit still 0"
  else
    common_test_fail "blocked_cause orphaned fixture: expected exit 0 with a Check 16 WARN naming the orphan (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 16: an off-enum kind WARNs ---
  cat > "$WORKDIR/widen-blocked-cause-bad-kind-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "blocked-cause-bad-kind",
      "status": "blocked",
      "task_type": "general",
      "title": "Blocked cause bad kind fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "blocked_cause": {"kind": "dependency", "detail": "x"}
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-blocked-cause-bad-kind-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 16:.*blocked_cause.kind 'dependency' is not a member of the closed enum" <<< "$out"; then
    common_test_pass "blocked_cause off-enum-kind fixture: Check 16 WARNs (never FAILs), exit still 0 -- 'dependency' is deliberately excluded (re-derived every cycle, never durable)"
  else
    common_test_fail "blocked_cause off-enum-kind fixture: expected exit 0 with a Check 16 WARN naming the off-enum kind (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 16: an empty detail WARNs ---
  cat > "$WORKDIR/widen-blocked-cause-empty-detail-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "blocked-cause-empty-detail",
      "status": "blocked",
      "task_type": "general",
      "title": "Blocked cause empty detail fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "blocked_cause": {"kind": "failed", "detail": ""}
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-blocked-cause-empty-detail-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 16:.*blocked_cause.detail is empty or missing" <<< "$out"; then
    common_test_pass "blocked_cause empty-detail fixture: Check 16 WARNs (never FAILs), exit still 0"
  else
    common_test_fail "blocked_cause empty-detail fixture: expected exit 0 with a Check 16 WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 17 positive fixture: a well-formed external_prerequisites array produces no
  # Check 4 unknown-field finding and no Check 17 shape finding ---
  cat > "$WORKDIR/widen-external-prereq-positive-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "external-prereq-fixture",
      "status": "not_started",
      "task_type": "general",
      "title": "External prerequisite fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "external_prerequisites": [
        {"repo": "sapience-hackathon", "anchor": "offload-transport-proof", "note": "waiting on the real-control proof there"}
      ]
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-external-prereq-positive-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && ! grep -q "Unknown entry field: external_prerequisites" <<< "$out" \
      && ! grep -q "WARN.*Check 17:" <<< "$out"; then
    common_test_pass "external_prerequisites positive fixture: no Check 4 unknown-field finding, no Check 17 shape finding, exit 0"
  else
    common_test_fail "external_prerequisites positive fixture: expected exit 0 with no Check 4/17 finding (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 17: a non-array external_prerequisites value WARNs ---
  cat > "$WORKDIR/widen-external-prereq-nonarray-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "external-prereq-nonarray",
      "status": "not_started",
      "task_type": "general",
      "title": "External prerequisite non-array fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "external_prerequisites": "sapience-hackathon"
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-external-prereq-nonarray-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 17:.*external_prerequisites is a JSON string, not an array" <<< "$out"; then
    common_test_pass "external_prerequisites non-array fixture: Check 17 WARNs (never FAILs), exit still 0"
  else
    common_test_fail "external_prerequisites non-array fixture: expected exit 0 with a Check 17 WARN naming the non-array type (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 17: a non-object entry WARNs ---
  cat > "$WORKDIR/widen-external-prereq-nonobject-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "external-prereq-nonobject",
      "status": "not_started",
      "task_type": "general",
      "title": "External prerequisite non-object entry fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "external_prerequisites": ["sapience-hackathon"]
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-external-prereq-nonobject-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 17:.*external_prerequisites\[0\] is a JSON string, not an object" <<< "$out"; then
    common_test_pass "external_prerequisites non-object-entry fixture: Check 17 WARNs (never FAILs), exit still 0"
  else
    common_test_fail "external_prerequisites non-object-entry fixture: expected exit 0 with a Check 17 WARN naming the non-object entry (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 17: a missing key WARNs ---
  cat > "$WORKDIR/widen-external-prereq-missing-key-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "external-prereq-missing-key",
      "status": "not_started",
      "task_type": "general",
      "title": "External prerequisite missing-key fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "external_prerequisites": [
        {"repo": "sapience-hackathon", "anchor": "offload-transport-proof"}
      ]
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-external-prereq-missing-key-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 17:.*external_prerequisites\[0\].note is missing or empty" <<< "$out"; then
    common_test_pass "external_prerequisites missing-key fixture: Check 17 WARNs (never FAILs), exit still 0"
  else
    common_test_fail "external_prerequisites missing-key fixture: expected exit 0 with a Check 17 WARN naming the missing 'note' key (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Check 17: an empty key WARNs ---
  cat > "$WORKDIR/widen-external-prereq-empty-key-fixture.json" <<'JSON'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "external-prereq-empty-key",
      "status": "not_started",
      "task_type": "general",
      "title": "External prerequisite empty-key fixture",
      "created": "2026-01-01T00:00:00Z",
      "last_updated": "2026-01-01T00:00:00Z",
      "external_prerequisites": [
        {"repo": "", "anchor": "offload-transport-proof", "note": "waiting on the proof"}
      ]
    }
  ]
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-external-prereq-empty-key-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 17:.*external_prerequisites\[0\].repo is missing or empty" <<< "$out"; then
    common_test_pass "external_prerequisites empty-key fixture: Check 17 WARNs (never FAILs), exit still 0"
  else
    common_test_fail "external_prerequisites empty-key fixture: expected exit 0 with a Check 17 WARN naming the empty 'repo' key (rc=$rc)"
    common_test_info "$out"
  fi

  # --- --strict promotes the Check 17 non-array WARN to exit-blocking, same promotion path as
  # every other advisory check above ---
  out=$(bash "$WIDEN_VALIDATOR" --strict "$WORKDIR/widen-external-prereq-nonarray-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 1 ]] && grep -q "STATE VALIDATION FAILED (--strict:" <<< "$out"; then
    common_test_pass "external_prerequisites non-array fixture under --strict: WARN promotes to exit 1"
  else
    common_test_fail "external_prerequisites non-array fixture under --strict: expected exit 1 with the strict-mode summary line (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Negative fixture: the three retired top-level fields still produce an unknown-field WARN
  # (not silence, not FAIL) -- guards against re-admitting them as "known" ---
  cat > "$WORKDIR/widen-retired-fixture.json" <<'JSON'
{
  "next_project_number": 1,
  "artifacts": [{"path": "specs/000_example/plans/implementation-001.md", "type": "plan"}],
  "metadata": {"generated_at": "2026-08-24T21:34:14.522352", "total_tasks": 44},
  "last_updated": "2026-09-29T05:45:37Z",
  "active_projects": []
}
JSON
  out=$(bash "$WIDEN_VALIDATOR" "$WORKDIR/widen-retired-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "\[WARN\].*Unknown top-level field: artifacts" <<< "$out" \
      && grep -q "\[WARN\].*Unknown top-level field: metadata" <<< "$out" \
      && grep -q "\[WARN\].*Unknown top-level field: last_updated" <<< "$out" \
      && ! grep -q "\[FAIL\].*Unknown top-level field" <<< "$out"; then
    common_test_pass "retired top-level fields fixture: artifacts/metadata/last_updated each produce a WARN (not FAIL, not silence), exit 0"
  else
    common_test_fail "retired top-level fields fixture: expected exit 0 with a WARN (not FAIL) for each retired field (rc=$rc)"
    common_test_info "$out"
  fi

  # --- --strict promotes the retired-fields WARN to exit-blocking ---
  out=$(bash "$WIDEN_VALIDATOR" --strict "$WORKDIR/widen-retired-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 1 ]] && grep -q "STATE VALIDATION FAILED (--strict:" <<< "$out"; then
    common_test_pass "retired top-level fields fixture under --strict: the WARN is promoted to exit-blocking"
  else
    common_test_fail "retired top-level fields fixture under --strict: expected exit 1 (rc=$rc)"
    common_test_info "$out"
  fi
fi

# =====================================================================
# Check 14 fixtures: dependency_rationale key consistency (orphaned key, off-enum kind,
# empty-consumes semantic entry). mode=source-store resolution (same precedent as the other
# resolve_content_gated callers above): a candidate is trusted only after grepping for the
# Check 14 signature comment, so a stale deployed copy cannot produce a false green.
# =====================================================================
resolve_content_gated C14_VALIDATOR "validate-state.sh (Check 14)" "Check 14: dependency_rationale key consistency"

if [[ -z "$C14_VALIDATOR" ]]; then
  common_test_info "SKIPPING Check 14 fixtures: no candidate validator (source-store or deployed) contains"
  common_test_info "the 'Check 14: dependency_rationale key consistency' signature comment."
  common_test_info "Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
else
  common_test_info "Check 14 fixtures running against: $C14_VALIDATOR (confirmed to contain Check 14)"

  # --- C14a: well-formed dependency_rationale (semantic, with consumes) -> no Check 14 finding,
  # no Check 4 finding (regression guard: dependency_rationale is a known entry field) ---
  cat > "$WORKDIR/c14-wellformed-fixture.json" <<'JSON'
{
  "next_project_number": 999702,
  "active_projects": [
    {"project_number": 999700, "project_name": "c14-wellformed", "status": "not_started", "task_type": "meta", "title": "wellformed", "description": "d", "dependencies": [999701], "dependency_rationale": {"999701": {"kind": "semantic", "consumes": "the fixture declaration"}}},
    {"project_number": 999701, "project_name": "c14-predecessor", "status": "not_started", "task_type": "meta", "title": "predecessor", "description": "d", "dependencies": []}
  ]
}
JSON
  out=$(bash "$C14_VALIDATOR" "$WORKDIR/c14-wellformed-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "Check 14: dependency_rationale key consistency" <<< "$out" \
      && ! grep -q "Check 14:.*orphaned rationale" <<< "$out" \
      && ! grep -q "Unknown entry field: dependency_rationale" <<< "$out"; then
    common_test_pass "C14a: well-formed semantic dependency_rationale draws no Check 14 finding and no Check 4 finding"
  else
    common_test_fail "C14a: well-formed fixture unexpectedly produced a finding (rc=$rc)"
    common_test_info "$out"
  fi

  # --- C14b: orphaned key -- dependency_rationale names a predecessor absent from this same
  # entry's own dependencies[] ---
  cat > "$WORKDIR/c14-orphan-fixture.json" <<'JSON'
{
  "next_project_number": 999704,
  "active_projects": [
    {"project_number": 999703, "project_name": "c14-orphan", "status": "not_started", "task_type": "meta", "title": "orphan", "description": "d", "dependencies": [], "dependency_rationale": {"999799": {"kind": "serialization"}}}
  ]
}
JSON
  out=$(bash "$C14_VALIDATOR" "$WORKDIR/c14-orphan-fixture.json" 2>&1)
  rc=$?
  orphan_count=$(grep -c "orphaned rationale" <<< "$out")
  if [[ "$rc" -eq 0 ]] && [[ "$orphan_count" -eq 1 ]] \
      && grep -q 'dependency_rationale key "999799" is not a member of this entry dependencies\[\] (orphaned rationale)' <<< "$out"; then
    common_test_pass "C14b: orphaned dependency_rationale key draws exactly one named WARN"
  else
    common_test_fail "C14b: orphan fixture did not produce exactly the expected WARN (rc=$rc, orphan_count=$orphan_count)"
    common_test_info "$out"
  fi

  # --- C14c: off-enum kind ---
  cat > "$WORKDIR/c14-offenum-fixture.json" <<'JSON'
{
  "next_project_number": 999707,
  "active_projects": [
    {"project_number": 999705, "project_name": "c14-offenum", "status": "not_started", "task_type": "meta", "title": "offenum", "description": "d", "dependencies": [999706], "dependency_rationale": {"999706": {"kind": "bogus"}}},
    {"project_number": 999706, "project_name": "c14-offenum-pred", "status": "not_started", "task_type": "meta", "title": "pred", "description": "d", "dependencies": []}
  ]
}
JSON
  out=$(bash "$C14_VALIDATOR" "$WORKDIR/c14-offenum-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q 'dependency_rationale\["999706"\].kind is "bogus", not a member of the semantic|serialization enum' <<< "$out"; then
    common_test_pass "C14c: off-enum kind draws exactly the expected named WARN"
  else
    common_test_fail "C14c: off-enum fixture did not produce the expected WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- C14d: semantic kind with empty consumes ---
  cat > "$WORKDIR/c14-emptyconsumes-fixture.json" <<'JSON'
{
  "next_project_number": 999709,
  "active_projects": [
    {"project_number": 999707, "project_name": "c14-emptyconsumes", "status": "not_started", "task_type": "meta", "title": "emptyconsumes", "description": "d", "dependencies": [999708], "dependency_rationale": {"999708": {"kind": "semantic", "consumes": ""}}},
    {"project_number": 999708, "project_name": "c14-emptyconsumes-pred", "status": "not_started", "task_type": "meta", "title": "pred", "description": "d", "dependencies": []}
  ]
}
JSON
  out=$(bash "$C14_VALIDATOR" "$WORKDIR/c14-emptyconsumes-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q 'dependency_rationale\["999708"\] has kind semantic but an absent or empty consumes' <<< "$out"; then
    common_test_pass "C14d: semantic kind with empty consumes draws exactly the expected named WARN"
  else
    common_test_fail "C14d: empty-consumes fixture did not produce the expected WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- C14e: a dependencies[] member with NO dependency_rationale entry at all draws nothing --
  # absence means unlabelled by design, never flagged ---
  cat > "$WORKDIR/c14-norationale-fixture.json" <<'JSON'
{
  "next_project_number": 999711,
  "active_projects": [
    {"project_number": 999709, "project_name": "c14-norationale", "status": "not_started", "task_type": "meta", "title": "norationale", "description": "d", "dependencies": [999710]},
    {"project_number": 999710, "project_name": "c14-norationale-pred", "status": "not_started", "task_type": "meta", "title": "pred", "description": "d", "dependencies": []}
  ]
}
JSON
  out=$(bash "$C14_VALIDATOR" "$WORKDIR/c14-norationale-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check 14: dependency_rationale key consistency" <<< "$out"; then
    common_test_pass "C14e: a dependencies[] member with no dependency_rationale entry draws nothing (absence means unlabelled)"
  else
    common_test_fail "C14e: no-rationale fixture did not pass cleanly (rc=$rc)"
    common_test_info "$out"
  fi

  # --- C14f: a string-valued dependency_rationale (the malformed shape a jq crash previously
  # read as a clean PASS) draws a named WARN and the run still exits 0 ---
  cat > "$WORKDIR/c14-string-fixture.json" <<'JSON'
{
  "next_project_number": 999713,
  "active_projects": [
    {"project_number": 999711, "project_name": "c14-string", "status": "not_started", "task_type": "meta", "title": "string", "description": "d", "dependencies": [999712], "dependency_rationale": "a string, not an object"},
    {"project_number": 999712, "project_name": "c14-string-pred", "status": "not_started", "task_type": "meta", "title": "pred", "description": "d", "dependencies": []}
  ]
}
JSON
  out=$(bash "$C14_VALIDATOR" "$WORKDIR/c14-string-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q 'dependency_rationale is a JSON string, not an object' <<< "$out"; then
    common_test_pass "C14f: a string-valued dependency_rationale draws a named WARN and the run still exits 0"
  else
    common_test_fail "C14f: string-valued fixture did not produce the expected WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- C14g: an explicit null dependency_rationale draws no finding (same as absence) ---
  cat > "$WORKDIR/c14-null-fixture.json" <<'JSON'
{
  "next_project_number": 999715,
  "active_projects": [
    {"project_number": 999713, "project_name": "c14-null", "status": "not_started", "task_type": "meta", "title": "null", "description": "d", "dependencies": [999714], "dependency_rationale": null},
    {"project_number": 999714, "project_name": "c14-null-pred", "status": "not_started", "task_type": "meta", "title": "pred", "description": "d", "dependencies": []}
  ]
}
JSON
  out=$(bash "$C14_VALIDATOR" "$WORKDIR/c14-null-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "Check 14: dependency_rationale key consistency" <<< "$out" \
      && ! grep -q "dependency_rationale is a JSON" <<< "$out"; then
    common_test_pass "C14g: an explicit null dependency_rationale draws no finding (treated like absence)"
  else
    common_test_fail "C14g: null-valued fixture unexpectedly produced a finding (rc=$rc)"
    common_test_info "$out"
  fi

  # --- C14-strict: the orphan WARN from C14b is promoted to exit-blocking under --strict ---
  out=$(bash "$C14_VALIDATOR" --strict "$WORKDIR/c14-orphan-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 1 ]] \
      && grep -q "STATE VALIDATION FAILED (--strict:" <<< "$out" \
      && grep -q "orphaned rationale" <<< "$out"; then
    common_test_pass "C14-strict: orphaned-key WARN is promoted to exit-blocking under --strict"
  else
    common_test_fail "C14-strict: expected exit 1 under --strict with the orphan WARN present (rc=$rc)"
    common_test_info "$out"
  fi
fi

# =====================================================================
# Check D6 fixtures: parentage integrity (self-parent, orphaned-parent, cyclic-parentage).
# mode=source-store resolution (same precedent as D5_VALIDATOR/FS_VALIDATOR/SCOPE_VALIDATOR/
# WIDEN_VALIDATOR above, via resolve_content_gated): a candidate is trusted only after grepping
# for a signature confirming the Check D6 code actually landed, so a stale deployed copy cannot
# produce a false green.
# =====================================================================
resolve_content_gated D6_VALIDATOR "validate-state.sh (Check D6)" "Check D6: parentage integrity"

if [[ -z "$D6_VALIDATOR" ]]; then
  common_test_info "SKIPPING Check D6 fixtures: no candidate validator (source-store or deployed) contains"
  common_test_info "the 'Check D6: parentage integrity' signature comment."
  common_test_info "Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
else
  common_test_info "Check D6 fixtures running against: $D6_VALIDATOR (confirmed to contain Check D6)"

  # Shared sibling archive/state.json for the archived-parent fixture below. Lives once in
  # $WORKDIR (shared across every fixture in this suite), using a project-number range
  # (999210) that no other fixture in this file touches, so its presence cannot interfere with
  # any other check's known-number set.
  mkdir -p "$WORKDIR/archive"
  cat > "$WORKDIR/archive/state.json" <<'JSON'
{
  "completed_projects": [
    {"project_number": 999210, "project_name": "archived-parent", "status": "completed"}
  ],
  "abandoned_projects": [],
  "archived_projects": []
}
JSON

  # --- D6a: clean parentage -- not_started and blocked children under a still-active parent.
  # Regression-guards the "never examine parent/child status combinations" ruling, and doubles
  # as the Check 4 regression guard (an entry carrying parent_task produces no unknown-entry-
  # field WARN). ---
  cat > "$WORKDIR/d6-clean-fixture.json" <<'JSON'
{
  "next_project_number": 999211,
  "active_projects": [
    {"project_number": 999100, "project_name": "d6-parent", "status": "implementing", "task_type": "meta", "title": "parent", "description": "d", "dependencies": []},
    {"project_number": 999101, "project_name": "d6-child-a", "status": "not_started", "task_type": "meta", "title": "child a", "description": "d", "dependencies": [], "parent_task": 999100},
    {"project_number": 999102, "project_name": "d6-child-b", "status": "blocked", "task_type": "meta", "title": "child b", "description": "d", "dependencies": [], "parent_task": 999100}
  ]
}
JSON
  out=$(bash "$D6_VALIDATOR" --deep "$WORKDIR/d6-clean-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] \
      && grep -q "No self-referential parent_task values" <<< "$out" \
      && grep -q "No orphaned parent_task references" <<< "$out" \
      && grep -q "No parentage cycles detected among active_projects" <<< "$out" \
      && ! grep -q "Unknown entry field: parent_task" <<< "$out"; then
    common_test_pass "D6a: clean parentage (not_started + blocked children under an active parent) -> all three PASS, no Check 4 finding"
  else
    common_test_fail "D6a: clean parentage fixture did not produce the expected three PASS lines (rc=$rc)"
    common_test_info "$out"
  fi

  # --- D6b: archived parent is expected, settled lineage -- not a finding (Ruling 3) ---
  cat > "$WORKDIR/d6-archived-fixture.json" <<'JSON'
{
  "next_project_number": 999211,
  "active_projects": [
    {"project_number": 999200, "project_name": "d6-archived-child", "status": "not_started", "task_type": "meta", "title": "child", "description": "d", "dependencies": [], "parent_task": 999210}
  ]
}
JSON
  out=$(bash "$D6_VALIDATOR" --deep "$WORKDIR/d6-archived-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "No orphaned parent_task references" <<< "$out" && ! grep -q "Orphaned parent_task" <<< "$out"; then
    common_test_pass "D6b: parent present only in the sibling archive's terminal arrays -> PASS, not an orphan finding"
  else
    common_test_fail "D6b: archived-parent fixture unexpectedly produced an orphan finding (rc=$rc)"
    common_test_info "$out"
  fi

  # --- D6c: orphan -- parent_task present in neither active_projects nor the archive ---
  cat > "$WORKDIR/d6-orphan-fixture.json" <<'JSON'
{
  "next_project_number": 999301,
  "active_projects": [
    {"project_number": 999300, "project_name": "d6-orphan-child", "status": "not_started", "task_type": "meta", "title": "child", "description": "d", "dependencies": [], "parent_task": 999399}
  ]
}
JSON
  out=$(bash "$D6_VALIDATOR" --deep "$WORKDIR/d6-orphan-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Orphaned parent_task reference: 999300 -> 999399" <<< "$out"; then
    common_test_pass "D6c: orphaned parent_task (999300 -> 999399) names both numbers in a single WARN"
  else
    common_test_fail "D6c: orphan fixture did not produce the expected named WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- D6c-strict: the same orphan fixture exits 1 under --strict, 0 without it. Asserts the
  # orphan WARN text specifically (not just overall exit 1), since an unrelated WARN on this
  # minimal fixture -- e.g. a missing file_scope key -- could otherwise promote to exit 1 under
  # --strict even with Check D6 entirely absent, making the assertion vacuous. ---
  out=$(bash "$D6_VALIDATOR" --deep --strict "$WORKDIR/d6-orphan-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 1 ]] \
      && grep -q "STATE VALIDATION FAILED (--strict:" <<< "$out" \
      && grep -q "Orphaned parent_task reference: 999300 -> 999399" <<< "$out"; then
    common_test_pass "D6c-strict: orphan WARN is promoted to exit-blocking under --strict"
  else
    common_test_fail "D6c-strict: expected exit 1 under --strict with the orphan WARN present (rc=$rc)"
    common_test_info "$out"
  fi

  # --- D6d: self-parent -- parent_task == project_number. Exactly one WARN, no orphan, no cycle
  # (self-parent edges are excluded from the cycle-walk map, so they never double-report). ---
  cat > "$WORKDIR/d6-selfparent-fixture.json" <<'JSON'
{
  "next_project_number": 999401,
  "active_projects": [
    {"project_number": 999400, "project_name": "d6-self-parent", "status": "not_started", "task_type": "meta", "title": "self", "description": "d", "dependencies": [], "parent_task": 999400}
  ]
}
JSON
  out=$(bash "$D6_VALIDATOR" --deep "$WORKDIR/d6-selfparent-fixture.json" 2>&1)
  rc=$?
  self_warn_count=$(grep -c "Self-referential parent_task" <<< "$out")
  if [[ "$rc" -eq 0 ]] \
      && [[ "$self_warn_count" -eq 1 ]] \
      && grep -q "Self-referential parent_task on project_number(s): 999400" <<< "$out" \
      && grep -q "No orphaned parent_task references" <<< "$out" \
      && grep -q "No parentage cycles detected among active_projects" <<< "$out"; then
    common_test_pass "D6d: self-parent produces exactly one WARN, no orphan, no degenerate 1-node cycle"
  else
    common_test_fail "D6d: self-parent fixture did not produce exactly the expected single WARN (rc=$rc, self_warn_count=$self_warn_count)"
    common_test_info "$out"
  fi

  # --- D6e: two-node parentage cycle (A parents B, B parents A) -- names both numbers, and the
  # chain walk terminates (no hang), asserted via an explicit timeout wrapper. ---
  cat > "$WORKDIR/d6-cycle2-fixture.json" <<'JSON'
{
  "next_project_number": 999502,
  "active_projects": [
    {"project_number": 999500, "project_name": "d6-cycle2-a", "status": "not_started", "task_type": "meta", "title": "a", "description": "d", "dependencies": [], "parent_task": 999501},
    {"project_number": 999501, "project_name": "d6-cycle2-b", "status": "blocked", "task_type": "meta", "title": "b", "description": "d", "dependencies": [], "parent_task": 999500}
  ]
}
JSON
  out=$(timeout 10 bash "$D6_VALIDATOR" --deep "$WORKDIR/d6-cycle2-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 124 ]]; then
    common_test_fail "D6e: two-node cycle fixture HUNG (timeout 10s exceeded) -- the seen-set chain walk did not terminate"
  elif [[ "$rc" -eq 0 ]] && grep -q "Parentage cycle detected among project_number(s): 999500,999501" <<< "$out"; then
    common_test_pass "D6e: two-node parentage cycle detected, names both numbers, chain walk terminates"
  else
    common_test_fail "D6e: two-node cycle fixture did not produce the expected named WARN (rc=$rc)"
    common_test_info "$out"
  fi

  # --- D6f: three-node parentage cycle (A -> B -> C -> A) -- names all three numbers, and
  # likewise terminates. ---
  cat > "$WORKDIR/d6-cycle3-fixture.json" <<'JSON'
{
  "next_project_number": 999603,
  "active_projects": [
    {"project_number": 999600, "project_name": "d6-cycle3-a", "status": "not_started", "task_type": "meta", "title": "a", "description": "d", "dependencies": [], "parent_task": 999601},
    {"project_number": 999601, "project_name": "d6-cycle3-b", "status": "not_started", "task_type": "meta", "title": "b", "description": "d", "dependencies": [], "parent_task": 999602},
    {"project_number": 999602, "project_name": "d6-cycle3-c", "status": "blocked", "task_type": "meta", "title": "c", "description": "d", "dependencies": [], "parent_task": 999600}
  ]
}
JSON
  out=$(timeout 10 bash "$D6_VALIDATOR" --deep "$WORKDIR/d6-cycle3-fixture.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 124 ]]; then
    common_test_fail "D6f: three-node cycle fixture HUNG (timeout 10s exceeded) -- the seen-set chain walk did not terminate"
  elif [[ "$rc" -eq 0 ]] && grep -q "Parentage cycle detected among project_number(s): 999600,999601,999602" <<< "$out"; then
    common_test_pass "D6f: three-node parentage cycle detected, names all three numbers, chain walk terminates"
  else
    common_test_fail "D6f: three-node cycle fixture did not produce the expected named WARN (rc=$rc)"
    common_test_info "$out"
  fi
fi

# =====================================================================
# Schema-to-validator drift test: state-schema.json's property key sets must be byte-equal (as
# sorted sets, both directions) to validate-state.sh's KNOWN_TOP_LEVEL_FIELDS/KNOWN_ENTRY_FIELDS.
# Modelled on test-status-vocabulary.sh's library/schema anti-drift assertion -- the in-repo
# precedent for exactly this pattern, applied here to a different hand-maintained pair.
# =====================================================================
SCHEMA_STORE="$SCRIPT_DIR/../../context/schemas/state-schema.json"
SCHEMA_DEPLOYED="$REPO_ROOT/.claude/context/schemas/state-schema.json"
SCHEMA="$(common_test_resolve_subject "state-schema.json" "source-store" \
  "$SCHEMA_DEPLOYED" "$SCHEMA_STORE" 2>/dev/null)" || SCHEMA=""
[[ -n "$SCHEMA" ]] && common_test_declare_subject "$SCHEMA"

if [[ -z "$SCHEMA" ]]; then
  common_test_info "SKIPPING schema-to-validator drift test: state-schema.json not found at any of:"
  common_test_info "  $SCHEMA_STORE"
  common_test_info "  $SCHEMA_DEPLOYED"
elif [[ -z "$WIDEN_VALIDATOR" ]]; then
  common_test_info "SKIPPING schema-to-validator drift test: no validator candidate confirmed to contain the widened fields (see above)."
elif ! command -v jq >/dev/null 2>&1; then
  common_test_info "SKIPPING schema-to-validator drift test: jq not available."
else
  # Extract KNOWN_TOP_LEVEL_FIELDS / KNOWN_ENTRY_FIELDS array bodies from the validator by
  # sourcing it in a subshell with its own main-body logic disabled -- not attempted here, since
  # the arrays are declared before any early-exit path; instead, extract them textually via awk,
  # matching the array literal's own `NAME=(\n ... \n)` shape.
  top_schema_sorted=$(jq -r '.properties | keys[]' "$SCHEMA" | sort)
  entry_schema_sorted=$(jq -r '.definitions.projectEntry.properties | keys[]' "$SCHEMA" | sort)

  top_validator_sorted=$(awk '/^KNOWN_TOP_LEVEL_FIELDS=\(/,/^\)/' "$WIDEN_VALIDATOR" | grep -v '(' | grep -v ')' | tr -s ' \t\n' '\n' | sed '/^$/d' | sort)
  entry_validator_sorted=$(awk '/^KNOWN_ENTRY_FIELDS=\(/,/^\)/' "$WIDEN_VALIDATOR" | grep -v '(' | grep -v ')' | tr -s ' \t\n' '\n' | sed '/^$/d' | sort)

  if [[ "$top_schema_sorted" == "$top_validator_sorted" ]]; then
    common_test_pass "drift test: state-schema.json top-level properties == validate-state.sh KNOWN_TOP_LEVEL_FIELDS (sorted sets)"
  else
    common_test_fail "drift test: top-level DRIFT detected between state-schema.json and KNOWN_TOP_LEVEL_FIELDS"
    common_test_info "schema (sorted):"
    common_test_info "$top_schema_sorted"
    common_test_info "validator (sorted):"
    common_test_info "$top_validator_sorted"
    common_test_info "in schema but not validator:"
    common_test_info "$(comm -23 <(echo "$top_schema_sorted") <(echo "$top_validator_sorted"))"
    common_test_info "in validator but not schema:"
    common_test_info "$(comm -13 <(echo "$top_schema_sorted") <(echo "$top_validator_sorted"))"
  fi

  if [[ "$entry_schema_sorted" == "$entry_validator_sorted" ]]; then
    common_test_pass "drift test: state-schema.json definitions.projectEntry.properties == validate-state.sh KNOWN_ENTRY_FIELDS (sorted sets)"
  else
    common_test_fail "drift test: entry-field DRIFT detected between state-schema.json and KNOWN_ENTRY_FIELDS"
    common_test_info "schema (sorted):"
    common_test_info "$entry_schema_sorted"
    common_test_info "validator (sorted):"
    common_test_info "$entry_validator_sorted"
    common_test_info "in schema but not validator:"
    common_test_info "$(comm -23 <(echo "$entry_schema_sorted") <(echo "$entry_validator_sorted"))"
    common_test_info "in validator but not schema:"
    common_test_info "$(comm -13 <(echo "$entry_schema_sorted") <(echo "$entry_validator_sorted"))"
  fi
fi

# =====================================================================
# Omitted-argument default resolution (XREPO) fixtures: proves the omitted-argument STATE_FILE
# default is script-anchored, never CWD-relative, and that the explicit-positional-argument path
# (including argument-relative sibling lookups) is unaffected.
#
# mode=source-store resolution (same precedent as D5_VALIDATOR/FS_VALIDATOR/SCOPE_VALIDATOR/
# WIDEN_VALIDATOR/D6_VALIDATOR above, via resolve_content_gated): a candidate is trusted only
# after grepping for the "default-resolution: script-anchored" marker comment, so a stale
# deployed copy predating this fix cannot produce a false green.
# =====================================================================
resolve_content_gated XREPO_VALIDATOR "validate-state.sh (XREPO default resolution)" \
  "default-resolution: script-anchored"

if [[ -z "$XREPO_VALIDATOR" ]]; then
  common_test_info "SKIPPING XREPO fixtures: no candidate validator (source-store or deployed) contains the"
  common_test_info "'default-resolution: script-anchored' marker comment. Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
  common_test_info "Ensure agent-system/extensions/core/scripts/validate-state.sh is up to date (and, for the"
  common_test_info "deployed candidate, that a deploy has run) before re-running this suite."
else
  common_test_info "XREPO fixtures running against: $XREPO_VALIDATOR (confirmed to contain the"
  common_test_info "default-resolution: script-anchored marker)"

  # Foreign CWD used by both cases below: a directory outside this repository entirely, so any
  # output naming a path under it proves the validator read something it should not have.
  OTHER_CWD="$WORKDIR/other-repo"
  mkdir -p "$OTHER_CWD/specs"

  # --- Case A: cross-repo omitted-argument invocation (Acceptance #1, #2) ---
  # Non-vacuity device: $OTHER_CWD/specs/state.json is DELIBERATELY malformed JSON. The bare
  # pre-fix default ("specs/state.json" relative to CWD) would read exactly this file and fail
  # Check 1 with the script's own "VALIDATION FAILED (invalid JSON)" exit-1 message -- a failure
  # signature that cannot occur by coincidence from this repository's own (valid) specs/state.json.
  # Pre-fix, this case fails by construction: the bare relative default resolves to
  # $OTHER_CWD/specs/state.json and trips that exact signature. Post-fix, the omitted-argument
  # default is script-anchored, so this signature must never appear.
  cat > "$OTHER_CWD/specs/state.json" <<'JSON'
{ "sentinel": XREPO_CASE_A_OTHER_CWD_MALFORMED_PAYLOAD this is not valid JSON
JSON

  out=$(cd "$OTHER_CWD" && bash "$XREPO_VALIDATOR" 2>&1)
  rc=$?
  if ! grep -qF "$OTHER_CWD" <<< "$out" \
      && ! grep -q "VALIDATION FAILED (invalid JSON)" <<< "$out" \
      && grep -qE '(Validating state file: /.*specs/state\.json|File not found: /.*specs/state\.json)' <<< "$out"; then
    common_test_pass "XREPO Case A: cross-repo omitted-argument invocation never reads \$OTHER_CWD's state.json (names an absolute path under the script-anchored repo instead, rc=$rc)"
  else
    common_test_fail "XREPO Case A: cross-repo omitted-argument invocation contaminated by \$OTHER_CWD or failed to name an absolute script-anchored path (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Case B: explicit-argument argument-relativity regression (Acceptance #3), run from the
  # same foreign $OTHER_CWD so the property under test is isolated from the ambient CWD ---
  ARGREL_DIR="$WORKDIR/argrel"
  mkdir -p "$ARGREL_DIR/archive"
  cat > "$ARGREL_DIR/state.json" <<'JSON'
{
  "next_project_number": 999701,
  "active_projects": [
    {"project_number": 999700, "project_name": "argrel-case", "status": "not_started", "task_type": "meta", "title": "t", "description": "d", "dependencies": [999710]}
  ]
}
JSON
  cat > "$ARGREL_DIR/archive/state.json" <<'JSON'
{
  "completed_projects": [
    {"project_number": 999710, "project_name": "argrel-archived-dep", "status": "completed"}
  ],
  "abandoned_projects": [],
  "archived_projects": []
}
JSON

  # Sub-case B1: sibling archive present -> dependency on 999710 resolves, no dangling finding.
  out=$(cd "$OTHER_CWD" && bash "$XREPO_VALIDATOR" --deep "$ARGREL_DIR/state.json" 2>&1)
  rc=$?
  if grep -q "No dangling dependency references" <<< "$out" && ! grep -q "Dangling dependency reference" <<< "$out"; then
    common_test_pass "XREPO Case B1: explicit-argument dependency resolves via the ARGUMENT-relative sibling archive (archive present), run from a foreign CWD"
  else
    common_test_fail "XREPO Case B1: explicit-argument invocation did not resolve the sibling archive relative to the argument (rc=$rc)"
    common_test_info "$out"
  fi

  # Sub-case B2: same invocation with the sibling archive removed -> the same dependency is now
  # dangling. The flip (B1 pass, B2 fail on an otherwise-identical fixture) proves the archive was
  # located relative to the ARGUMENT's own directory, not to CWD or any repo root.
  mv "$ARGREL_DIR/archive" "$ARGREL_DIR/archive.moved-aside"
  out=$(cd "$OTHER_CWD" && bash "$XREPO_VALIDATOR" --deep "$ARGREL_DIR/state.json" 2>&1)
  rc=$?
  if grep -q "Dangling dependency reference: 999700 -> 999710" <<< "$out"; then
    common_test_pass "XREPO Case B2: removing the argument-relative sibling archive makes the SAME dependency dangling (confirms B1 was not coincidental)"
  else
    common_test_fail "XREPO Case B2: removing the sibling archive did not produce the expected dangling-dependency finding (rc=$rc)"
    common_test_info "$out"
  fi
  mv "$ARGREL_DIR/archive.moved-aside" "$ARGREL_DIR/archive"

  # Sub-case B3: no sibling TODO.md next to the fixture -> warning names the FIXTURE's own path,
  # not a path under $OTHER_CWD and not this repository's specs/TODO.md.
  argrel_abs="$(cd "$ARGREL_DIR" && pwd)/state.json"
  out=$(cd "$OTHER_CWD" && bash "$XREPO_VALIDATOR" --deep "$ARGREL_DIR/state.json" 2>&1)
  rc=$?
  if grep -qF "No sibling TODO.md next to $argrel_abs" <<< "$out"; then
    common_test_pass "XREPO Case B3: missing-sibling-TODO.md warning names the explicit argument's own (ARGUMENT-relative) path"
  else
    common_test_fail "XREPO Case B3: missing-sibling-TODO.md warning did not name the fixture's own absolute path (rc=$rc)"
    common_test_info "$out"
  fi

  # Sub-case B4: with a sibling TODO.md created next to the fixture, that warning is absent.
  # Asserts WHICH sibling was addressed without depending on generate-todo.sh's deploy-root guard
  # succeeding (the sync check's PASS/FAIL outcome itself is not asserted here).
  : > "$ARGREL_DIR/TODO.md"
  out=$(cd "$OTHER_CWD" && bash "$XREPO_VALIDATOR" --deep "$ARGREL_DIR/state.json" 2>&1)
  rc=$?
  if ! grep -qF "No sibling TODO.md next to" <<< "$out"; then
    common_test_pass "XREPO Case B4: missing-sibling-TODO.md warning is absent once a sibling TODO.md exists next to the fixture"
  else
    common_test_fail "XREPO Case B4: missing-sibling-TODO.md warning still present despite a sibling TODO.md existing (rc=$rc)"
    common_test_info "$out"
  fi
  rm -f "$ARGREL_DIR/TODO.md"

  # Sub-case B5: the banner for this explicit-argument invocation prints an absolute path equal
  # to the fixture's own absolute path (Acceptance #2, explicit-argument side).
  out=$(cd "$OTHER_CWD" && bash "$XREPO_VALIDATOR" "$ARGREL_DIR/state.json" 2>&1)
  rc=$?
  if grep -qF "Validating state file: $argrel_abs" <<< "$out"; then
    common_test_pass "XREPO Case B5: explicit-argument banner prints the absolute fixture path"
  else
    common_test_fail "XREPO Case B5: explicit-argument banner did not print the expected absolute fixture path (rc=$rc)"
    common_test_info "$out"
  fi
fi

# =====================================================================
# --archive mode (Checks A1-A6, the base-mode unvalidatable-shape guard) fixtures
# =====================================================================
if [[ -z "$ARCHIVE_VALIDATOR" ]]; then
  common_test_info "SKIPPING --archive fixtures: no candidate validator (source-store or deployed) contains"
  common_test_info "Check A6 (grepped for \"Check A6\"). Candidates checked:"
  common_test_info "  $VSTATE_STORE"
  common_test_info "  $VSTATE_DEPLOYED"
  common_test_info "Ensure agent-system/extensions/core/scripts/validate-state.sh is up to date (and, for the"
  common_test_info "deployed candidate, that a deploy has run) before re-running this suite."
else
  common_test_info "--archive fixtures running against: $ARCHIVE_VALIDATOR (confirmed to contain Check A6)"

  # --- Fixture (a): positive archive shape -- archived_projects + completed_projects, each with
  # a few well-formed entries -> exit 0 under --archive.
  cat > "$WORKDIR/archive-a-positive.json" <<'JSON'
{
  "archived_projects": [
    {"project_number": 501, "project_name": "alpha-archived", "status": "abandoned",
     "task_type": "general", "created": "2026-01-01T00:00:00Z",
     "last_updated": "2026-01-01T00:00:00Z", "archived_at": "2026-01-02T00:00:00Z"}
  ],
  "completed_projects": [
    {"project_number": 502, "project_name": "beta-completed", "status": "completed",
     "task_type": "general", "created": "2026-01-01T00:00:00Z",
     "last_updated": "2026-01-01T00:00:00Z", "archived_at": "2026-01-02T00:00:00Z"}
  ]
}
JSON
  out=$(bash "$ARCHIVE_VALIDATOR" --archive "$WORKDIR/archive-a-positive.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]]; then
    common_test_pass "Fixture (a): positive archive shape exits 0 under --archive"
  else
    common_test_fail "Fixture (a): positive archive shape expected exit 0 under --archive, got $rc"
    common_test_info "$out"
  fi

  # --- Fixture (b): the literal /task --abandon write shape -- a completed_projects entry with
  # status: "abandoned" and an "abandoned" timestamp key, NO archived_at -> exit 0 under
  # --archive. This is the exact write named in this task's description.
  cat > "$WORKDIR/archive-b-task-abandon.json" <<'JSON'
{
  "archived_projects": [],
  "completed_projects": [
    {"project_number": 503, "project_name": "gamma-task-abandon", "status": "abandoned",
     "task_type": "general", "created": "2026-01-01T00:00:00Z",
     "last_updated": "2026-01-01T00:00:00Z", "abandoned": "2026-01-03T00:00:00Z"}
  ]
}
JSON
  out=$(bash "$ARCHIVE_VALIDATOR" --archive "$WORKDIR/archive-b-task-abandon.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]]; then
    common_test_pass "Fixture (b): literal /task --abandon write shape (completed_projects + status=abandoned + 'abandoned' timestamp key, no archived_at) exits 0 under --archive"
  else
    common_test_fail "Fixture (b): /task --abandon write shape expected exit 0 under --archive, got $rc"
    common_test_info "$out"
  fi

  # --- Fixture (c): archive defect -- a non-numeric project_number (Check A2, FAIL-level per the
  # Phase 3 live measurement) plus a status outside even the widened archive vocabulary (Check
  # A4, WARN-level) -> nonzero exit and a named Check A2 error line under plain --archive (no
  # --strict needed, since A2 is FAIL-level, not WARN).
  cat > "$WORKDIR/archive-c-defect.json" <<'JSON'
{
  "completed_projects": [
    {"project_number": "not-a-number", "project_name": "delta-defect", "status": "totally_bogus_status",
     "task_type": "general", "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ]
}
JSON
  out=$(bash "$ARCHIVE_VALIDATOR" --archive "$WORKDIR/archive-c-defect.json" 2>&1)
  rc=$?
  if [[ "$rc" -ne 0 ]] && grep -q "Check A2" <<< "$out" && grep -qF "non-numeric project_number" <<< "$out"; then
    common_test_pass "Fixture (c): non-numeric project_number produces a nonzero exit and a named Check A2 error under --archive"
  else
    common_test_fail "Fixture (c): expected nonzero exit + named Check A2 error, got rc=$rc"
    common_test_info "$out"
  fi

  # --- Fixture (d): base-mode regression guard -- an archive-shaped file validated WITHOUT
  # --archive asserts (i) Check 2's two required-field FAILs are still reported, (ii) the Phase 2
  # "could not validate" FAIL is reported, and (iii) NONE of the three
  # "All active_projects[]..." PASS lines appear. This is the assertion that catches a regression
  # to the false-PASS pattern this task exists to close.
  out=$(bash "$ARCHIVE_VALIDATOR" "$WORKDIR/archive-a-positive.json" 2>&1)
  rc=$?
  if grep -qF "Required top-level field missing: next_project_number" <<< "$out" \
     && grep -qF "Required top-level field missing: active_projects" <<< "$out" \
     && grep -qF "Cannot validate: active_projects is absent or not an array" <<< "$out" \
     && ! grep -q "All active_projects\[\]" <<< "$out"; then
    common_test_pass "Fixture (d): base-mode regression guard -- archive-shaped file validated without --archive reports both Check 2 FAILs + the Phase 2 'could not validate' FAIL, and zero 'All active_projects[]...' PASS lines"
  else
    common_test_fail "Fixture (d): base-mode regression guard assertions not all satisfied (rc=$rc)"
    common_test_info "$out"
  fi

  # --- Fixture (e): cross-array duplicate project_number -- Check A6, WARN-only (never FAIL) --
  # exits 0 with a named WARN under plain --archive (confirming A6 does not regress against live
  # data), and exits 1 under --archive --strict.
  cat > "$WORKDIR/archive-e-crossdup.json" <<'JSON'
{
  "archived_projects": [
    {"project_number": 600, "project_name": "epsilon-dup", "status": "abandoned",
     "task_type": "general", "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ],
  "completed_projects": [
    {"project_number": 600, "project_name": "epsilon-dup", "status": "completed",
     "task_type": "general", "created": "2026-01-01T00:00:00Z", "last_updated": "2026-01-01T00:00:00Z"}
  ]
}
JSON
  out=$(bash "$ARCHIVE_VALIDATOR" --archive "$WORKDIR/archive-e-crossdup.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -q "Check A6" <<< "$out"; then
    common_test_pass "Fixture (e): cross-array duplicate project_number exits 0 with a named Check A6 WARN under plain --archive"
  else
    common_test_fail "Fixture (e): expected exit 0 + named Check A6 WARN under plain --archive, got rc=$rc"
    common_test_info "$out"
  fi
  out_strict=$(bash "$ARCHIVE_VALIDATOR" --archive --strict "$WORKDIR/archive-e-crossdup.json" 2>&1)
  rc_strict=$?
  if [[ "$rc_strict" -eq 1 ]]; then
    common_test_pass "Fixture (e): cross-array duplicate project_number exits 1 under --archive --strict (WARN promoted)"
  else
    common_test_fail "Fixture (e): expected exit 1 under --archive --strict, got $rc_strict"
    common_test_info "$out_strict"
  fi

  # --- Fixture (f): abandoned_projects tolerance -- three variants (absent, present-and-empty,
  # present-with-entries) each exit 0 under --archive, pinning the dead-vocabulary decision.
  cat > "$WORKDIR/archive-f-absent.json" <<'JSON'
{"completed_projects": []}
JSON
  cat > "$WORKDIR/archive-f-empty.json" <<'JSON'
{"completed_projects": [], "abandoned_projects": []}
JSON
  cat > "$WORKDIR/archive-f-entries.json" <<'JSON'
{"completed_projects": [], "abandoned_projects": [
  {"project_number": 700, "project_name": "zeta-abandoned-vocab", "status": "abandoned"}
]}
JSON
  for f_variant in absent empty entries; do
    out=$(bash "$ARCHIVE_VALIDATOR" --archive "$WORKDIR/archive-f-${f_variant}.json" 2>&1)
    rc=$?
    if [[ "$rc" -eq 0 ]]; then
      common_test_pass "Fixture (f): abandoned_projects $f_variant variant exits 0 under --archive"
    else
      common_test_fail "Fixture (f): abandoned_projects $f_variant variant expected exit 0 under --archive, got $rc"
      common_test_info "$out"
    fi
  done

  # --- Fixture (g): flag-combination posture -- --archive --fix exits 2 with a named refusal;
  # --archive --deep exits 0 with the named "no --deep checks in archive mode" notice.
  out=$(bash "$ARCHIVE_VALIDATOR" --archive --fix "$WORKDIR/archive-a-positive.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 2 ]] && grep -qF "ERROR: --archive --fix is not supported" <<< "$out"; then
    common_test_pass "Fixture (g): --archive --fix exits 2 with a named refusal"
  else
    common_test_fail "Fixture (g): --archive --fix expected exit 2 + named refusal, got rc=$rc"
    common_test_info "$out"
  fi
  out=$(bash "$ARCHIVE_VALIDATOR" --archive --deep "$WORKDIR/archive-a-positive.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && grep -qF "NOTE: --archive --deep: no --deep checks exist in archive mode" <<< "$out"; then
    common_test_pass "Fixture (g): --archive --deep exits 0 with the named 'no --deep checks exist in archive mode' notice"
  else
    common_test_fail "Fixture (g): --archive --deep expected exit 0 + named notice, got rc=$rc"
    common_test_info "$out"
  fi

  # --- Fixture (h): a FOURTH real entry shape, found during Phase 5's read-only re-derivation
  # (not one of the three the research report named) -- a sparse completed_projects entry using
  # "created_at" (not "created") and no task_type, present in historical archive data regardless
  # of which implementation once produced it. This exposed a genuine KNOWN_COMPLETED_ENTRY_FIELDS gap
  # (Check A5 WARNed "unknown entry field: created_at" before the fix); "created_at" was added to
  # the allowlist as a real, documented writer field rather than left as a permanent WARN. Pins
  # the correction: exits 0 with exactly one WARN (A3's expected missing-task_type WARN) and NO
  # A5 "created_at" WARN.
  cat > "$WORKDIR/archive-h-todo-md-orphan.json" <<'JSON'
{
  "completed_projects": [
    {"project_number": 804, "project_name": "shape4-todo-orphan", "status": "completed",
     "created_at": "TODO.md_orphan", "archived_at": "2026-01-05T00:00:00Z"}
  ]
}
JSON
  out=$(bash "$ARCHIVE_VALIDATOR" --archive "$WORKDIR/archive-h-todo-md-orphan.json" 2>&1)
  rc=$?
  if [[ "$rc" -eq 0 ]] && ! grep -qF "created_at" <<< "$(grep 'Check A5' <<< "$out")"; then
    common_test_pass "Fixture (h): the sparse archive-entry shape (created_at, no task_type) exits 0 under --archive with no Check A5 'created_at' WARN"
  else
    common_test_fail "Fixture (h): expected exit 0 with no Check A5 'created_at' WARN, got rc=$rc"
    common_test_info "$out"
  fi
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

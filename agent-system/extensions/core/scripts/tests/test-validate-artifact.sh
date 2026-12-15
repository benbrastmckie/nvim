#!/usr/bin/env bash
# test-validate-artifact.sh - Fixture-driven regression suite for scripts/validate-artifact.sh's
# newest checks: the plan-level Status-line grammar (M1/M2/M3, --fix non-participation), the
# report required-section heading conformance (the general-research-agent.md drift fix,
# including the depth-tolerant any-depth semantics), and the advisory cross-phase ceiling
# consistency check (per-phase Scope Hypothesis estimates summing past a plan-cited numeric
# ceiling while the plan asserts conformance -- cases (f)/(g)/(h) below, driven via
# $VALIDATE_SRC rather than $VALIDATE so they exercise the source-store copy directly ahead of
# that check's own redeploy phase; see $VALIDATE_SRC's own header comment above). Also covers the
# advisory "Files to modify" authoring-shape scan -- FTM-shape cases (g)/(h) below -- surfacing
# the wrapped-continuation, comma-join, and deployed-tree-path (`.claude/**`) shapes that each
# silently drop a path from plan-file-scope-harvest.sh's output; also driven via $VALIDATE_SRC
# for the same redeploy-timing reason. Also carries a
# cross-script conformance guard asserting scripts/lib/plan-status-line.sh's classification
# agrees with update-plan-status.sh's own live accept/reject behavior on the same fixtures -- the
# mechanism that lets this task NOT refactor update-plan-status.sh onto the shared library while
# still guarding against the two ever drifting apart (see plan-status-line.sh's own header
# comment).
#
# Structural model: test-update-plan-status.sh (pass()/fail()/info() helpers, PASSED/FAILED
# integer counters, git-root-first REPO_ROOT resolution, mktemp -d workdir with trap EXIT
# cleanup). validate-artifact.sh is driven as a SUBPROCESS (it is an executable script, not a
# sourced library); it resolves its own sibling libraries via ${BASH_SOURCE[0]}, so fixtures for
# it need no scratch REPO_ROOT staging -- only the cross-script conformance guard's
# update-plan-status.sh calls need the specs/{NNN}_{project}/plans/ relative-path fixture shape,
# mirrored from test-update-plan-status.sh's own make_fixture().
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (a
# script under test not found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

VALIDATE="$(common_test_resolve_subject "validate-artifact.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/validate-artifact.sh" \
  "$SCRIPT_DIR/../validate-artifact.sh")" || exit 2
common_test_declare_subject "$VALIDATE"

# VALIDATE_SRC: mode=source-store for the SAME file, deliberately distinct from $VALIDATE's
# mode=deploy-tree-first resolution above. The cross-phase ceiling consistency cases below
# exercise a check that lives only in the source store until the owning task's own redeploy
# phase lands it under .claude/ -- using $VALIDATE for them would silently test a stale deployed
# copy lacking the check entirely. Every other case in this suite correctly keeps using
# $VALIDATE.
VALIDATE_SRC="$(common_test_resolve_subject "validate-artifact.sh (source store)" "source-store" \
  "$REPO_ROOT/.claude/scripts/validate-artifact.sh" \
  "$SCRIPT_DIR/../validate-artifact.sh")" || exit 2
common_test_declare_subject "$VALIDATE_SRC"

UPDATE_PLAN_STATUS="$(common_test_resolve_subject "update-plan-status.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/update-plan-status.sh" \
  "$SCRIPT_DIR/../update-plan-status.sh")" || exit 2
common_test_declare_subject "$UPDATE_PLAN_STATUS"

PLAN_STATUS_LIB="$(common_test_resolve_subject "plan-status-line.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/plan-status-line.sh" \
  "$SCRIPT_DIR/../lib/plan-status-line.sh")" || exit 2
common_test_declare_subject "$PLAN_STATUS_LIB"
# shellcheck disable=SC1090
. "$PLAN_STATUS_LIB"

# SUITE_SELECTION_LIB: deliberately resolved as $VALIDATE_SRC's own sibling (never deploy-tree-
# first), because the Tier Justification fixtures below need to compute their EXPECTED answer
# from the exact same scripts-root `suite_selection_select` will resolve against inside
# $VALIDATE_SRC -- a tree mismatch here would make the fixtures assert against the wrong root's
# suite population (see this task's own summary for the live mismatch this resolution avoids).
SUITE_SELECTION_LIB="$SCRIPT_DIR/../lib/suite-selection-lib.sh"
if [[ ! -f "$SUITE_SELECTION_LIB" ]]; then
  echo "ERROR: suite-selection-lib.sh (source-store sibling) not found at: $SUITE_SELECTION_LIB" >&2
  exit 2
fi
# shellcheck disable=SC1090
. "$SUITE_SELECTION_LIB"

PASSED=0
FAILED=0


common_test_workdir_init

checksum() { md5sum "$1" | cut -d' ' -f1; }

# ── Minimal-plan builder: a full metadata block + all required sections, so only the
# Status-line grammar varies across cases and no unrelated missing-field/missing-section error
# pollutes the assertions below. ──────────────────────────────────────────────────────────────
make_plan_fixture() {
  local status_line="$1"
  # Optional second parameter (CFD = carried-figure-discipline shapes): appended verbatim after
  # the Rollback/Contingency section. Every existing single-argument call site is unaffected --
  # an unset/empty $2 appends nothing beyond the trailing blank line already there.
  local trailing_content="${2:-}"
  local f
  f="$(mktemp --tmpdir="$WORKDIR" plan-XXXXXX.md)"
  cat > "$f" <<EOF
# Plan

- **Task**: 1 - x
${status_line}
- **Effort**: 1h
- **Dependencies**: none
- **Research Inputs**: none
- **Artifacts**: none
- **Standards**: none
- **Type**: meta

## Overview
x

## Goals & Non-Goals
x

## Risks & Mitigations
x

## Implementation Phases

### Phase 1: X [NOT STARTED]

**Verification Tier**: prose

**Files to modify**:
- \`path/to/file.ext\`

## Testing & Validation
x

## Artifacts & Outputs
x

## Rollback/Contingency
x
${trailing_content}
EOF
  echo "$f"
}

# ── Plan-Tier fixture builder: a SIBLING of make_plan_fixture rather than a threaded parameter,
# because the Plan Tier cases need to OMIT the four light-optional sections (Goals & Non-Goals,
# Risks & Mitigations, Artifacts & Outputs, Rollback/Contingency), which make_plan_fixture bakes
# in unconditionally -- threading an omission flag through that builder would disturb every
# existing one/two-argument call site's assumption that all seven sections are always present.
#   tier_line:    the full `- **Plan Tier**: ...` metadata line, or "" to omit the field entirely
#                 (the absent-tier case).
#   include_opt:  "yes" includes the four light-optional sections (the phased/backward-compat
#                 shape); "no" omits them (the light-tier shape).
#   pad_bytes:    0 for no padding; otherwise this many bytes of filler content are appended
#                 after Testing & Validation, for the light-tier size-gate cases.
#   omit_ftm:     "yes" omits the phase's **Files to modify** block (D5 assertion: stays
#                 required under both tiers). Default "no".
#   omit_vt:      "yes" omits the phase's **Verification Tier** field (D5 assertion: stays
#                 required under both tiers). Default "no".
make_tiered_plan_fixture() {
  local tier_line="$1"
  local include_opt="$2"
  local pad_bytes="${3:-0}"
  local omit_ftm="${4:-no}"
  local omit_vt="${5:-no}"
  local f optional_sections pad_content phase_block
  f="$(mktemp --tmpdir="$WORKDIR" plan-tier-XXXXXX.md)"
  optional_sections=""
  if [[ "$include_opt" == "yes" ]]; then
    optional_sections="
## Goals & Non-Goals
x

## Risks & Mitigations
x
"
  fi
  pad_content=""
  if [[ "$pad_bytes" -gt 0 ]]; then
    pad_content=$(printf 'x%.0s' $(seq 1 "$pad_bytes"))
  fi
  phase_block="### Phase 1: X [NOT STARTED]
"
  if [[ "$omit_vt" != "yes" ]]; then
    phase_block="${phase_block}
**Verification Tier**: prose
"
  fi
  if [[ "$omit_ftm" != "yes" ]]; then
    phase_block="${phase_block}
**Files to modify**:
- \`path/to/file.ext\`
"
  fi
  {
    cat <<EOF
# Plan

- **Task**: 1 - x
- **Status**: [IMPLEMENTING]
- **Effort**: 1h
- **Dependencies**: none
- **Research Inputs**: none
- **Artifacts**: none
- **Standards**: none
- **Type**: meta
${tier_line}

## Overview
x
${optional_sections}
## Implementation Phases

${phase_block}

## Testing & Validation
x
EOF
    if [[ "$include_opt" == "yes" ]]; then
      cat <<EOF

## Artifacts & Outputs
x

## Rollback/Contingency
x
EOF
    fi
    if [[ -n "$pad_content" ]]; then
      printf '\n<!-- padding: %s -->\n' "$pad_content"
    fi
  } > "$f"
  echo "$f"
}

# ── Two-phase "Files to modify" fixture builder: Phase 2 always declares a valid Files-to-modify
# block (an anchor), so varying only Phase 1's rendering (via $1) isolates the header-detection
# grammar from the whole-plan/per-phase tier selection -- that selection is exercised separately
# by make_whole_plan_ftm_omit_fixture below. ─────────────────────────────────────────────────────
make_two_phase_ftm_fixture() {
  local phase1_ftm="$1"
  local f
  f="$(mktemp --tmpdir="$WORKDIR" plan-ftm-XXXXXX.md)"
  cat > "$f" <<EOF
# Plan

- **Task**: 1 - x
- **Status**: [IMPLEMENTING]
- **Effort**: 1h
- **Dependencies**: none
- **Research Inputs**: none
- **Artifacts**: none
- **Standards**: none
- **Type**: meta

## Overview
x

## Goals & Non-Goals
x

## Risks & Mitigations
x

## Implementation Phases

### Phase 1: X [NOT STARTED]

**Verification Tier**: prose
${phase1_ftm}

### Phase 2: Y [NOT STARTED]

**Verification Tier**: prose

**Files to modify**:
- \`path/to/anchor.ext\`

## Testing & Validation
x

## Artifacts & Outputs
x

## Rollback/Contingency
x
EOF
  echo "$f"
}

# ── Whole-plan omission fixture: every phase omits the "Files to modify" field. ────────────────
make_whole_plan_ftm_omit_fixture() {
  local f
  f="$(mktemp --tmpdir="$WORKDIR" plan-ftm-omit-XXXXXX.md)"
  cat > "$f" <<EOF
# Plan

- **Task**: 1 - x
- **Status**: [IMPLEMENTING]
- **Effort**: 1h
- **Dependencies**: none
- **Research Inputs**: none
- **Artifacts**: none
- **Standards**: none
- **Type**: meta

## Overview
x

## Goals & Non-Goals
x

## Risks & Mitigations
x

## Implementation Phases

### Phase 1: X [NOT STARTED]

**Verification Tier**: prose

### Phase 2: Y [NOT STARTED]

**Verification Tier**: prose

## Testing & Validation
x

## Artifacts & Outputs
x

## Rollback/Contingency
x
EOF
  echo "$f"
}

# ── Cross-phase ceiling consistency fixture builder: two phases each carrying a
# **Scope Hypothesis** line estimate in "lines", plus a caller-supplied Rollback/Contingency
# sentence that either cites a ceiling and asserts conformance, cites the same ceiling with a
# lower-summing estimate, or cites no ceiling at all -- the three shapes the three cases below
# each need. ────────────────────────────────────────────────────────────────────────────────
make_ceiling_fixture() {
  local phase1_estimate="$1" phase2_estimate="$2" rollback_sentence="$3"
  local f
  f="$(mktemp --tmpdir="$WORKDIR" plan-ceiling-XXXXXX.md)"
  cat > "$f" <<EOF
# Plan

- **Task**: 1 - x
- **Status**: [IMPLEMENTING]
- **Effort**: 1h
- **Dependencies**: none
- **Research Inputs**: none
- **Artifacts**: none
- **Standards**: none
- **Type**: meta

## Overview
x

## Goals & Non-Goals
x

## Risks & Mitigations
x

## Implementation Phases

### Phase 1: X [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: estimated at roughly ${phase1_estimate} added lines in file.go.

**Files to modify**:
- \`file.go\`

### Phase 2: Y [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: estimated at roughly ${phase2_estimate} added lines in file.go.

**Files to modify**:
- \`file.go\`

## Testing & Validation
x

## Artifacts & Outputs
x

## Rollback/Contingency
${rollback_sentence}
EOF
  echo "$f"
}

# ── Cross-phase ceiling consistency FREE-FORM fixture builder: sibling to make_ceiling_fixture
# above, which it deliberately does NOT alter (existing cases f/g/h/i/j must stay byte-identical
# regression evidence). Takes verbatim Scope Hypothesis prose for each of two phases -- not a
# single "N added <unit>" slot -- so a case can exercise ordinary N-of-M statistical prose, a
# stop-word token, or any other free-form sentence shape alongside a caller-supplied Rollback/
# Contingency sentence. ───────────────────────────────────────────────────────────────────────
make_ceiling_freeform_fixture() {
  local phase1_scope_hyp="$1" phase2_scope_hyp="$2" rollback_sentence="$3"
  local f
  f="$(mktemp --tmpdir="$WORKDIR" plan-ceiling-ff-XXXXXX.md)"
  cat > "$f" <<EOF
# Plan

- **Task**: 1 - x
- **Status**: [IMPLEMENTING]
- **Effort**: 1h
- **Dependencies**: none
- **Research Inputs**: none
- **Artifacts**: none
- **Standards**: none
- **Type**: meta

## Overview
x

## Goals & Non-Goals
x

## Risks & Mitigations
x

## Implementation Phases

### Phase 1: X [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: ${phase1_scope_hyp}

**Files to modify**:
- \`file.go\`

### Phase 2: Y [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: ${phase2_scope_hyp}

**Files to modify**:
- \`file.go\`

## Testing & Validation
x

## Artifacts & Outputs
x

## Rollback/Contingency
${rollback_sentence}
EOF
  echo "$f"
}

make_report_fixture() {
  local extra_headings="$1"
  local f
  f="$(mktemp --tmpdir="$WORKDIR" report-XXXXXX.md)"
  cat > "$f" <<EOF
# Report

- **Task**: 1 - x
- **Started**: 2026-01-01
- **Completed**: 2026-01-01
- **Effort**: 1h
- **Dependencies**: none
- **Sources/Inputs**: none
- **Artifacts**: none
- **Standards**: none

## Executive Summary
x

## Context & Scope
x

## Findings
x

## Decisions
x
${extra_headings}
EOF
  echo "$f"
}

# ─── Status-grammar: conforming ──────────────────────────────────────────────────────────────
f=$(make_plan_fixture '- **Status**: [IMPLEMENTING]')
out=$("$VALIDATE" "$f" plan 2>&1)
if echo "$out" | grep -qF "[PASS]"; then common_test_pass "conforming Status line: [PASS]"; else common_test_fail "conforming Status line did not PASS: $out"; fi
if echo "$out" | grep -q "plan-level Status line"; then common_test_fail "conforming Status line raised a grammar error: $out"; else common_test_pass "conforming Status line raises no grammar error"; fi

# ─── Status-grammar: conforming + trailing annotation ───────────────────────────────────────
f=$(make_plan_fixture '- **Status**: [IMPLEMENTING] (resumed; Phases 1R-10R closed)')
out=$("$VALIDATE" "$f" plan 2>&1)
if echo "$out" | grep -qF "[PASS]"; then common_test_pass "trailing-annotation Status line: [PASS]"; else common_test_fail "trailing-annotation Status line did not PASS: $out"; fi

# ─── Status-grammar: M1 (no Status line at all) ─────────────────────────────────────────────
f=$(mktemp --tmpdir="$WORKDIR" plan-m1-XXXXXX.md)
cat > "$f" <<'EOF'
# Plan
no status line here
EOF
out=$("$VALIDATE" "$f" plan 2>&1)
if echo "$out" | grep -qF "plan-level Status line not found"; then common_test_pass "M1: plan-level Status line not found error"; else common_test_fail "M1 missing expected error: $out"; fi

# ─── Status-grammar: M2 (no bracket pair) ───────────────────────────────────────────────────
f=$(make_plan_fixture '- **Status**: COMPLETED')
out=$("$VALIDATE" "$f" plan 2>&1)
if echo "$out" | grep -qF "plan-level Status line has no [STATUS] bracket pair"; then common_test_pass "M2: no bracket pair error"; else common_test_fail "M2 missing expected error: $out"; fi
if echo "$out" | grep -qF "[FAIL]"; then common_test_pass "M2: overall [FAIL]"; else common_test_fail "M2 did not FAIL overall: $out"; fi

# ─── Status-grammar: M3 (text between prefix and bracket) ──────────────────────────────────
f=$(make_plan_fixture '- **Status**: see [NOTE]')
out=$("$VALIDATE" "$f" plan 2>&1)
if echo "$out" | grep -qF "plan-level Status line has unexpected text between the prefix and the bracket"; then common_test_pass "M3: unexpected-text error"; else common_test_fail "M3 missing expected error: $out"; fi

# ─── --fix non-participation: M2 fixture untouched, error still reported ───────────────────
f=$(make_plan_fixture '- **Status**: COMPLETED')
before=$(checksum "$f")
out=$("$VALIDATE" "$f" plan --fix 2>&1)
after=$(checksum "$f")
if [[ "$before" == "$after" ]]; then common_test_pass "--fix leaves M2 Status line byte-identical"; else common_test_fail "--fix mutated the M2 fixture"; fi
if echo "$out" | grep -qF "plan-level Status line has no [STATUS] bracket pair"; then common_test_pass "--fix still reports the M2 grammar error"; else common_test_fail "--fix suppressed the M2 grammar error: $out"; fi

# ─── Files to modify (a): phase block with no header at all -- draws the per-phase warning ──
f=$(make_two_phase_ftm_fixture '')
out=$("$VALIDATE" "$f" plan 2>&1)
if echo "$out" | grep -qF "Phase 1 missing **Files to modify** field"; then common_test_pass "FTM(a): no-header phase draws the per-phase warning"; else common_test_fail "FTM(a) missing expected warning: $out"; fi
if echo "$out" | grep -qF "Every phase omits the **Files to modify** field"; then common_test_fail "FTM(a): no-header-on-one-phase incorrectly raised the whole-plan error: $out"; else common_test_pass "FTM(a): no whole-plan error raised"; fi
if echo "$out" | grep -qF "[PASS]"; then common_test_pass "FTM(a): overall [PASS] in default mode (warning alone)"; else common_test_fail "FTM(a) did not PASS overall in default mode: $out"; fi

# ─── Files to modify (b): header present with only a "- none planned" prose sentinel -- NO finding
f=$(make_two_phase_ftm_fixture $'\n\n**Files to modify**:\n- none planned - pure verification phase')
out=$("$VALIDATE" "$f" plan 2>&1)
if echo "$out" | grep -qF "missing **Files to modify** field"; then common_test_fail "FTM(b): sentinel-only header incorrectly drew a missing-field finding: $out"; else common_test_pass "FTM(b): sentinel-only header draws no finding"; fi
if echo "$out" | grep -qF "Every phase omits"; then common_test_fail "FTM(b) incorrectly raised the whole-plan error: $out"; else common_test_pass "FTM(b): no whole-plan error"; fi
# The fixture's Phase 2 anchor path is the only real entry; Phase 1's sentinel line must
# contribute zero paths of its own (the harvester's unchanged []-contributes-nothing contract for
# a sentinel-only block), so the harvest is exactly the one-element anchor array, never more.
harvest_before=$(bash "$SCRIPT_DIR/../plan-file-scope-harvest.sh" "$f" 2>&1 | tr -d '[:space:]')
if [[ "$harvest_before" == '["path/to/anchor.ext"]' ]]; then common_test_pass "FTM(b): sentinel-only Phase 1 contributes zero paths to the harvest (unchanged contract)"; else common_test_fail "FTM(b): harvester output unexpectedly diverged: $harvest_before"; fi

# ─── Files to modify (c): header present with at least one backtick-path entry -- NO finding ──
f=$(make_two_phase_ftm_fixture $'\n\n**Files to modify**:\n- `some/real/path.ext`')
out=$("$VALIDATE" "$f" plan 2>&1)
if echo "$out" | grep -qF "missing **Files to modify** field"; then common_test_fail "FTM(c): header-with-path incorrectly drew a missing-field finding: $out"; else common_test_pass "FTM(c): header-with-path draws no finding"; fi
if echo "$out" | grep -qF "Every phase omits"; then common_test_fail "FTM(c) incorrectly raised the whole-plan error: $out"; else common_test_pass "FTM(c): no whole-plan error"; fi

# ─── Files to modify (d): every phase omits the field -- whole-plan log_error ───────────────
f=$(make_whole_plan_ftm_omit_fixture)
out=$("$VALIDATE" "$f" plan 2>&1)
if echo "$out" | grep -qF "Every phase omits the **Files to modify** field"; then common_test_pass "FTM(d): whole-plan omission raises the whole-plan error"; else common_test_fail "FTM(d) missing expected whole-plan error: $out"; fi
if echo "$out" | grep -qF "[FAIL]"; then common_test_pass "FTM(d): overall [FAIL] (error, not just warning)"; else common_test_fail "FTM(d) did not FAIL overall: $out"; fi
rc=0; "$VALIDATE" "$f" plan >/dev/null 2>&1 || rc=$?
if [[ $rc -ne 0 ]]; then common_test_pass "FTM(d): non-zero exit in default mode"; else common_test_fail "FTM(d): exit 0 despite whole-plan error"; fi

# ─── Files to modify (e): mixed plan (one phase omits, another declares) -- warning, NOT error ──
f=$(make_two_phase_ftm_fixture '')
out=$("$VALIDATE" "$f" plan 2>&1)
if echo "$out" | grep -qF "Phase 1 missing **Files to modify** field"; then common_test_pass "FTM(e): mixed plan draws the per-phase warning"; else common_test_fail "FTM(e) missing expected warning: $out"; fi
if echo "$out" | grep -qF "Every phase omits"; then common_test_fail "FTM(e): mixed plan incorrectly raised the whole-plan error: $out"; else common_test_pass "FTM(e): mixed plan raises no whole-plan error"; fi
rc=0; "$VALIDATE" "$f" plan >/dev/null 2>&1 || rc=$?
if [[ $rc -eq 0 ]]; then common_test_pass "FTM(e): default-mode exit 0 (warning alone does not fail the gate)"; else common_test_fail "FTM(e): unexpected non-zero exit in default mode: rc=$rc"; fi
rc=0; "$VALIDATE" "$f" plan --strict >/dev/null 2>&1 || rc=$?
if [[ $rc -ne 0 ]]; then common_test_pass "FTM(e): --strict escalates the per-phase warning to a non-zero exit"; else common_test_fail "FTM(e): --strict did not escalate: rc=$rc"; fi

# ─── Files to modify authoring-shape (g): all three shapes in one phase block -- each warns,
# default-mode exit stays 0, and --strict escalates. Uses VALIDATE_SRC (not the deploy-tree-first
# VALIDATE) because the deployed core tree can be stale relative to a freshly landed source-store
# edit -- the same VALIDATE_SRC precedent the TJ(negative) and ceiling(f) cases above already
# establish for exactly this reason. ────────────────────────────────────────────────────────────
f=$(make_two_phase_ftm_fixture '
**Files to modify**:
- `scripts/real-source-file.sh` - a legitimate path
- `scripts/wrapped.sh` - relocate the
  `## Some Heading` reference subsections behind the existing
- `scripts/commajoin-a.sh`, `scripts/commajoin-b.sh` - as ranked
- `.claude/scripts/stray.sh` - should be the sentinel instead
- `$SD/manifest.json` - should be spelled on disk instead')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "wrapped-continuation line begins with a backtick"; then common_test_pass "FTM-shape(g): wrapped-continuation shape warns"; else common_test_fail "FTM-shape(g) missing wrapped-continuation warning: $out"; fi
if echo "$out" | grep -qF "joins a second backtick-delimited path with a comma"; then common_test_pass "FTM-shape(g): comma-join shape warns"; else common_test_fail "FTM-shape(g) missing comma-join warning: $out"; fi
if echo "$out" | grep -qF "a deployed-tree (.claude/**) path is named directly"; then common_test_pass "FTM-shape(g): deployed-tree-path shape warns"; else common_test_fail "FTM-shape(g) missing deployed-tree-path warning: $out"; fi
if echo "$out" | grep -qF "carries an unexpanded shell-variable shape"; then common_test_pass "FTM-shape(g): unexpanded-variable shape warns"; else common_test_fail "FTM-shape(g) missing unexpanded-variable warning: $out"; fi
if echo "$out" | grep -qF "[FAIL]"; then common_test_fail "FTM-shape(g): overall [FAIL] in default mode (should be warnings only): $out"; else common_test_pass "FTM-shape(g): overall default-mode outcome is not a hard [FAIL]"; fi
rc=0; "$VALIDATE_SRC" "$f" plan >/dev/null 2>&1 || rc=$?
if [[ $rc -eq 0 ]]; then common_test_pass "FTM-shape(g): default-mode exit 0 (warnings alone do not fail the gate)"; else common_test_fail "FTM-shape(g): unexpected non-zero exit in default mode: rc=$rc"; fi
rc=0; "$VALIDATE_SRC" "$f" plan --strict >/dev/null 2>&1 || rc=$?
if [[ $rc -ne 0 ]]; then common_test_pass "FTM-shape(g): --strict escalates to a non-zero exit"; else common_test_fail "FTM-shape(g): --strict did not escalate: rc=$rc"; fi

# ─── Files to modify authoring-shape (h): a correctly-authored block (one path per line, the
# sentinel used instead of a deployed-tree path) emits NONE of the three new warnings -- the
# no-noise negative case. ────────────────────────────────────────────────────────────────────
f=$(make_two_phase_ftm_fixture '
**Files to modify**:
- `scripts/real-source-file.sh` - a legitimate path
- `scripts/another-real-file.sh` - another legitimate path
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "wrapped-continuation line begins with a backtick"; then common_test_fail "FTM-shape(h): false-positive wrapped-continuation warning: $out"; else common_test_pass "FTM-shape(h): no wrapped-continuation warning"; fi
if echo "$out" | grep -qF "joins a second backtick-delimited path with a comma"; then common_test_fail "FTM-shape(h): false-positive comma-join warning: $out"; else common_test_pass "FTM-shape(h): no comma-join warning"; fi
if echo "$out" | grep -qF "a deployed-tree (.claude/**) path is named directly"; then common_test_fail "FTM-shape(h): false-positive deployed-tree-path warning: $out"; else common_test_pass "FTM-shape(h): no deployed-tree-path warning"; fi
if echo "$out" | grep -qF "carries an unexpanded shell-variable shape"; then common_test_fail "FTM-shape(h): false-positive unexpanded-variable warning: $out"; else common_test_pass "FTM-shape(h): no unexpanded-variable warning"; fi

# ─── Cross-phase ceiling consistency (f): contradiction -- estimates sum past the cited
# ceiling while the plan asserts conformance -- WARNS, default-mode exit stays 0 ─────────────
f=$(make_ceiling_fixture "60" "50" "This change stays well under the 100-line limit.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "sum to 110"; then common_test_pass "ceiling(f): contradiction fixture warns with the correct summed total"; else common_test_fail "ceiling(f) missing expected warning: $out"; fi
if echo "$out" | grep -qF "cited 100-line ceiling"; then common_test_pass "ceiling(f): warning names the cited ceiling"; else common_test_fail "ceiling(f) did not name the ceiling: $out"; fi
rc=0; "$VALIDATE_SRC" "$f" plan >/dev/null 2>&1 || rc=$?
if [[ $rc -eq 0 ]]; then common_test_pass "ceiling(f): default-mode exit stays 0 (advisory, not blocking)"; else common_test_fail "ceiling(f): unexpected non-zero exit in default mode: rc=$rc"; fi
rc=0; "$VALIDATE_SRC" "$f" plan --strict >/dev/null 2>&1 || rc=$?
if [[ $rc -ne 0 ]]; then common_test_pass "ceiling(f): --strict escalates the warning to a non-zero exit (via the pre-existing total_issues branch)"; else common_test_fail "ceiling(f): --strict did not escalate: rc=$rc"; fi

# ─── Cross-phase ceiling consistency (g): no-contradiction -- same cited ceiling, estimates
# sum BELOW it -- no warning from the new check ──────────────────────────────────────────────
f=$(make_ceiling_fixture "10" "10" "This change stays well under the 100-line limit.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "cited 100-line ceiling"; then common_test_fail "ceiling(g): no-contradiction fixture incorrectly warned: $out"; else common_test_pass "ceiling(g): no-contradiction fixture draws no ceiling warning"; fi

# ─── Cross-phase ceiling consistency (h): no-ceiling -- per-phase estimates present but no
# ceiling cited anywhere -- the check must not fire on estimates alone ──────────────────────
f=$(make_ceiling_fixture "60" "50" "This change has no stated ceiling.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "cited"; then common_test_fail "ceiling(h): no-ceiling fixture incorrectly warned: $out"; else common_test_pass "ceiling(h): no-ceiling fixture draws no ceiling warning"; fi

# ─── Cross-phase ceiling consistency (i): leading-zero LOUD case -- a "09" Scope Hypothesis
# token is a digit string bash arithmetic reads as octal (invalid: 9 is not an octal digit),
# erroring "value too great for base" pre-fix. Decimal-correct sum is 9 + 10 = 19, past the
# cited 15-line ceiling -- asserts both the absence of the octal error AND the correct warning.
f=$(make_ceiling_fixture "09" "10" "This change stays well under the 15-line limit.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "value too great for base"; then common_test_fail "ceiling(i): leading-zero '09' token still read as octal (stderr): $out"; else common_test_pass "ceiling(i): leading-zero '09' token raises no octal arithmetic error"; fi
if echo "$out" | grep -qF "sum to 19"; then common_test_pass "ceiling(i): '09' token contributes decimal 9 (sum 19, not an octal-error short-circuit)"; else common_test_fail "ceiling(i) missing expected decimal-correct warning: $out"; fi
if echo "$out" | grep -qF "cited 15-line ceiling"; then common_test_pass "ceiling(i): warning names the cited ceiling"; else common_test_fail "ceiling(i) did not name the ceiling: $out"; fi
rc=0; "$VALIDATE_SRC" "$f" plan >/dev/null 2>&1 || rc=$?
if [[ $rc -eq 0 ]]; then common_test_pass "ceiling(i): default-mode exit stays 0 (advisory, not blocking)"; else common_test_fail "ceiling(i): unexpected non-zero exit in default mode: rc=$rc"; fi

# ─── Cross-phase ceiling consistency (j): leading-zero SILENT case -- a "017" token is a
# digit string that is ALSO a valid octal literal (017 octal == 15 decimal), so pre-fix it
# mis-evaluates quietly to 15 instead of erroring. Cited ceiling 16 is chosen so the correct
# decimal sum (17) exceeds it while the buggy octal misread (15) would not -- the two readings
# are discriminated by whether the warning fires at all, not just by its wording.
f=$(make_ceiling_fixture "017" "0" "This change stays well under the 16-line limit.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "sum to 17"; then common_test_pass "ceiling(j): '017' token contributes decimal 17, not octal-misread 15"; else common_test_fail "ceiling(j) missing expected decimal-correct warning (octal misread would silently suppress it): $out"; fi
if echo "$out" | grep -qF "cited 16-line ceiling"; then common_test_pass "ceiling(j): warning names the cited ceiling"; else common_test_fail "ceiling(j) did not name the ceiling: $out"; fi

# ─── Cross-phase ceiling consistency (a): the exact reproduction -- an ordinary "N of M <noun>"
# ratio-shaped statistic in Scope Hypothesis prose, plus a Rollback/Contingency sentence that
# (pre-fix) supplies both a ceiling citation and a conformance assertion for the stop-word unit
# "of" in one line ("...cap of 0.") -- WARNS zero times once "of" can never reach the unit slot.
# Confirmed failing-first against the unmodified source-store script before this fix landed:
# `[WARN]  Per-phase of estimates (phases:1) sum to 92 (incl. baseline 0), past the cited 0-of
# ceiling this plan also asserts it stays within`. ──────────────────────────────────────────────
f=$(make_ceiling_freeform_fixture \
  'Measured: 92 of 155 run_sut call sites already pass the fixture root explicitly.' \
  'No additional changes anticipated for this phase.' \
  'This change stays well under a cap of 0.')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "sum to"; then common_test_fail "ceiling(a): N-of-M reproduction incorrectly warned: $out"; else common_test_pass "ceiling(a): N-of-M reproduction (stop-word 'of') draws no ceiling warning"; fi
if echo "$out" | grep -qF "estimates (phases"; then common_test_fail "ceiling(a): stop-word token reached accumulation: $out"; else common_test_pass "ceiling(a): stop-word token never reached accumulation"; fi
rc=0; "$VALIDATE_SRC" "$f" plan --strict >/dev/null 2>&1 || rc=$?
out_strict=$("$VALIDATE_SRC" "$f" plan --strict 2>&1)
if echo "$out_strict" | grep -qF "estimates (phases"; then common_test_fail "ceiling(a): --strict run still shows the ceiling-check finding: $out_strict"; else common_test_pass "ceiling(a): --strict run carries no ceiling-check finding (any remaining --strict escalation, if present, is this minimal fixture's unrelated pre-existing Dependency Analysis warning, not this check)"; fi

# ─── Cross-phase ceiling consistency (c): every member of the closed 22-word function-word set,
# each exercised as a "<digit> <stopword>" token, together with a ceiling citation AND a
# conformance assertion for one member ("was", chosen because the pre-existing "%s" stem turns it
# into "wa" -- the literal pre-stem-ordering hazard the guard must out-run) -- WARNS zero times
# for every member. ──────────────────────────────────────────────────────────────────────────
f=$(make_ceiling_freeform_fixture \
  'Estimates include 1 of these items, 2 in progress, 3 to review, 4 out items, 5 and more, 6 or fewer, 7 than planned, 8 per cycle, 9 through phases, 10 across teams, 11 from upstream, 12 by hand, 13 with care, 14 as noted, 15 at once, 16 is fine, 17 are fine, 18 was done, 19 were seen, 20 the total, 21 a sample, 22 an example.' \
  'No additional estimate for this phase.' \
  'This change stays well under a cap of 5 was-equivalents.')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "sum to"; then common_test_fail "ceiling(c): a closed-set stop-word token incorrectly warned: $out"; else common_test_pass "ceiling(c): all 22 closed-set stop-word tokens draw no ceiling warning"; fi
if echo "$out" | grep -qF "estimates (phases"; then common_test_fail "ceiling(c): a stop-word token reached accumulation despite the guard: $out"; else common_test_pass "ceiling(c): no stop-word token reached accumulation"; fi

# ─── Cross-phase ceiling consistency (d): an N-of-M clause whose M-side noun ("call sites")
# coincides with a REAL unit the same plan also cites a ceiling for, alongside a genuine
# non-ratio estimate for that same unit in the same Scope Hypothesis block. Pre-fix, the
# wrongly-included M-side figure (155) sums with the genuine estimate (20) to 175, past a cited
# 100-call ceiling; post-fix, only the genuine 20 counts and the sum stays under the ceiling --
# the ratio is excluded on both sides while the real, later estimate in the same sentence still
# counts. ────────────────────────────────────────────────────────────────────────────────────
f=$(make_ceiling_freeform_fixture \
  'estimated per: 92 of 155 call sites already compliant, plus 20 added call sites planned here.' \
  'No additional changes anticipated for this phase.' \
  'This change stays well under a 100-call-site ceiling.')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "sum to 175"; then common_test_fail "ceiling(d): M-side ratio figure incorrectly entered the accumulation (sum 175): $out"; else common_test_pass "ceiling(d): M-side ratio figure excluded from the accumulation"; fi
if echo "$out" | grep -qF "cited 100-call ceiling"; then common_test_fail "ceiling(d): ratio-inflated sum still crossed the cited ceiling: $out"; else common_test_pass "ceiling(d): genuine 20-call estimate alone stays under the cited ceiling (no warning)"; fi

# ─── Cross-phase ceiling consistency (b): a non-ratio same-unit contradiction in
# plan-format.md's own worked-example shape -- seven phases' per-phase line estimates (110, 120,
# 95, 10, 90, 80, 130) against a 959-line stated starting baseline, past a cited 1500-line
# ceiling, with a conformance assertion -- still WARNS. This is the narrowing-not-disabling
# evidence: the ratio strip and the stop-word guard both leave an ordinary, non-ratio
# contradiction fully intact. ───────────────────────────────────────────────────────────────
f="$(mktemp --tmpdir="$WORKDIR" plan-ceiling-worked-example-XXXXXX.md)"
cat > "$f" <<'EOF'
# Plan

- **Task**: 1 - x
- **Status**: [IMPLEMENTING]
- **Effort**: 1h
- **Dependencies**: none
- **Research Inputs**: none
- **Artifacts**: none
- **Standards**: none
- **Type**: meta

## Overview
x

## Goals & Non-Goals
x

## Risks & Mitigations
x

## Implementation Phases

### Phase 1: A [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: estimated at roughly 110 added lines in file.go.

**Files to modify**:
- `file.go`

### Phase 2: B [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: estimated at roughly 120 added lines in file.go.

**Files to modify**:
- `file.go`

### Phase 3: C [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: estimated at roughly 95 added lines in file.go.

**Files to modify**:
- `file.go`

### Phase 4: D [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: estimated at roughly 10 added lines in file.go.

**Files to modify**:
- `file.go`

### Phase 5: E [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: estimated at roughly 90 added lines in file.go.

**Files to modify**:
- `file.go`

### Phase 6: F [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: estimated at roughly 80 added lines in file.go.

**Files to modify**:
- `file.go`

### Phase 7: G [NOT STARTED]

**Verification Tier**: prose

**Scope Hypothesis**: estimated at roughly 130 added lines in file.go.

**Files to modify**:
- `file.go`

## Testing & Validation
x

## Artifacts & Outputs
x

## Rollback/Contingency
This plan starts from a 959-line starting file.

This change stays well under the 1500-line ceiling.
EOF
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "sum to 1594"; then common_test_pass "ceiling(b): worked-example contradiction warns with the correct summed total (incl. 959-line baseline)"; else common_test_fail "ceiling(b) missing expected warning: $out"; fi
if echo "$out" | grep -qF "cited 1500-line ceiling"; then common_test_pass "ceiling(b): warning names the cited ceiling"; else common_test_fail "ceiling(b) did not name the ceiling: $out"; fi
rc=0; "$VALIDATE_SRC" "$f" plan --strict >/dev/null 2>&1 || rc=$?
if [[ $rc -ne 0 ]]; then common_test_pass "ceiling(b): --strict escalates the warning to a non-zero exit"; else common_test_fail "ceiling(b): --strict did not escalate: rc=$rc"; fi

# ─── Report-heading: near-miss-only FAILs ───────────────────────────────────────────────────
f=$(make_report_fixture '
## Recommended Next Steps (for the plan phase)
x

## Context Extension Recommendations
x')
out=$("$VALIDATE" "$f" report 2>&1)
if echo "$out" | grep -qF "Missing required section: ## Recommendations"; then common_test_pass "near-miss headings alone: Missing required section error"; else common_test_fail "near-miss case did not report missing Recommendations: $out"; fi

# ─── Report-heading: conforming (## Recommendations added) PASSes ──────────────────────────
f=$(make_report_fixture '
## Recommended Next Steps (for the plan phase)
x

## Context Extension Recommendations
x

## Recommendations
x')
out=$("$VALIDATE" "$f" report 2>&1)
if echo "$out" | grep -qF "[PASS]"; then common_test_pass "conforming report (## Recommendations added): [PASS]"; else common_test_fail "conforming report did not PASS: $out"; fi

# ─── Report-heading: ## Context Extension Recommendations ALONE still FAILs ─────────────────
f=$(make_report_fixture '
## Context Extension Recommendations
x')
out=$("$VALIDATE" "$f" report 2>&1)
if echo "$out" | grep -qF "Missing required section: ## Recommendations"; then common_test_pass "Context Extension Recommendations alone still FAILs (no false pass)"; else common_test_fail "Context Extension Recommendations alone incorrectly satisfied Recommendations: $out"; fi

# ─── Depth tolerance: only conforming heading is ### Recommendations (nested) -- PASSes ────
f=$(make_report_fixture '
### Recommendations
x')
out=$("$VALIDATE" "$f" report 2>&1)
if echo "$out" | grep -qF "[PASS]"; then common_test_pass "depth-tolerant ### Recommendations satisfies the any-depth check"; else common_test_fail "depth-tolerant nested heading did not PASS: $out"; fi

# ─── Cross-script conformance guard: plan-status-line.sh vs update-plan-status.sh ──────────
# For each of the five Status-grammar shapes, build a throwaway specs/{NNN}_{slug}/plans/
# layout, invoke the real update-plan-status.sh against it, and assert its accept/reject
# outcome agrees with plan_status_classify's verdict for the same content. Read-only with
# respect to update-plan-status.sh -- it is never edited by this suite or this task.
make_conformance_fixture() {
  local content="$1"
  local dir
  dir="$(mktemp -d --tmpdir="$WORKDIR")"
  mkdir -p "$dir/specs/001_demo/plans"
  printf '%s\n' "$content" > "$dir/specs/001_demo/plans/01_x.md"
  echo "$dir"
}

check_conformance() {
  local label="$1" content="$2"
  local dir pf classification shape
  dir=$(make_conformance_fixture "$content")
  pf="$dir/specs/001_demo/plans/01_x.md"
  classification="$(plan_status_classify "$pf")"
  shape="${classification%% *}"
  (cd "$dir" && "$UPDATE_PLAN_STATUS" 1 demo COMPLETED >/dev/null 2>"$WORKDIR/conf-err.log")
  local rc=$?
  if [[ "$shape" == "OK" ]]; then
    if [[ $rc -eq 0 ]]; then
      common_test_pass "conformance guard ($label): both accept (library=OK, update-plan-status.sh rc=0)"
    else
      common_test_fail "conformance guard ($label): library says OK but update-plan-status.sh rejected (rc=$rc): $(cat "$WORKDIR/conf-err.log")"
    fi
  else
    if [[ $rc -ne 0 ]]; then
      common_test_pass "conformance guard ($label): both reject (library=$shape, update-plan-status.sh rc=$rc)"
    else
      common_test_fail "conformance guard ($label): library says $shape but update-plan-status.sh accepted (rc=0)"
    fi
  fi
  rm -f "$WORKDIR/conf-err.log"
}

check_conformance "OK"      $'# Plan\n- **Status**: [IMPLEMENTING]'
check_conformance "trailing" $'# Plan\n- **Status**: [IMPLEMENTING] (resumed; Phases 1R-10R closed)'
check_conformance "M1"      $'# Plan\nno status line here'
check_conformance "M2"      $'# Plan\n- **Status**: COMPLETED'
check_conformance "M3"      $'# Plan\n- **Status**: see [NOTE]'

# ── Tier Justification measurement fixture builder: a two-phase plan whose Phase 1 (non-final)
# carries a caller-supplied **Files to modify** block and a caller-supplied
# **Tier Justification** line; Phase 2 (final) always carries a valid, unrelated anchor so the
# Files-to-modify presence check stays quiet and only the Tier Justification measurement check's
# own findings vary across cases.
#
# TJ_REAL_SUITE_PATH is deliberately NOT itself a `test-*.sh` file: `plan-file-scope-harvest.sh`
# is referenced by several real suites (measured, not assumed), and using a *non-test-shaped*
# basename avoids a genuine ambiguity discovered live while authoring this fixture -- the claim
# extraction below scans for `test-*.sh` TOKENS anywhere in the justification text, so a real
# suite PATH that itself looks like `test-*.sh` would be misread as part of the claim rather
# than as the measured subject, silently flipping a sentinel claim into a (coincidentally
# matching) suite-list claim. TJ_UNMAPPED_PATH is PID-suffixed so its exact runtime string never
# appears as a literal substring in this test file's OWN source -- a fixed literal placeholder
# would make `suite_selection_select`'s grep-based reference stratum discover THIS test file as
# a spurious "reference" to its own fixture string once this edit lands in the source store
# (confirmed live: a static placeholder resolved to `test-validate-artifact.sh` via that exact
# self-match, not to the sentinel). ─────────────────────────────────────────────────────────────
TJ_REAL_SUITE_PATH="agent-system/extensions/core/scripts/plan-file-scope-harvest.sh"
TJ_UNMAPPED_PATH="docs/nonexistent-fixture-subject-$$.md"
# Computed, never hardcoded, so this fixture tracks the corpus's actual current mapping rather
# than a snapshot that can silently drift stale as suites are added/removed/renamed.
mapfile -t TJ_REAL_SUITE_NAMES < <(suite_selection_select "$TJ_REAL_SUITE_PATH")
TJ_REAL_SUITE_NAMES_CSV="$(IFS=,; echo "${TJ_REAL_SUITE_NAMES[*]}")"

make_tj_fixture() {
  local files_block="$1" tier_justification="$2"
  local f
  f="$(mktemp --tmpdir="$WORKDIR" plan-tj-XXXXXX.md)"
  cat > "$f" <<EOF
# Plan

- **Task**: 1 - x
- **Status**: [IMPLEMENTING]
- **Effort**: 1h
- **Dependencies**: none
- **Research Inputs**: none
- **Artifacts**: none
- **Standards**: none
- **Type**: meta

## Overview
x

## Goals & Non-Goals
x

## Risks & Mitigations
x

## Implementation Phases

### Phase 1: X [NOT STARTED]

**Verification Tier**: local

**Tier Justification**: ${tier_justification}

${files_block}

### Phase 2: Y [NOT STARTED]

**Verification Tier**: prose

**Files to modify**:
- \`path/to/anchor.ext\`

## Testing & Validation
x

## Artifacts & Outputs
x

## Rollback/Contingency
x
EOF
  echo "$f"
}

# ─── Tier Justification (positive): claim names exactly the measured suite(s) -- no mismatch ──
f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_REAL_SUITE_PATH}\`" "\`suite_selection_select ${TJ_REAL_SUITE_PATH}\` returns \`${TJ_REAL_SUITE_NAMES[*]}\`, so the covering check is \`bash .claude/scripts/tests/run-all.sh --only ${TJ_REAL_SUITE_NAMES_CSV}\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Tier Justification"; then common_test_fail "TJ(positive): measured claim incorrectly drew a Tier Justification finding: $out"; else common_test_pass "TJ(positive): measured claim draws no Tier Justification finding"; fi
if echo "$out" | grep -qF "[PASS]"; then common_test_pass "TJ(positive): overall [PASS]"; else common_test_fail "TJ(positive) did not PASS overall: $out"; fi

# ─── Tier Justification (verify-touched.sh path-argument, not a claim): the sanctioned
# `bash .../verify-touched.sh PATH[...]` justification shape, where PATH is itself a real
# `test-*.sh` file unrelated to the phase's declared touched paths' own suite coverage. Before
# this task's fix, the claim extractor misread that PATH ARGUMENT as a claimed suite name,
# producing a false "fabricates coverage" warning (the path argument "claimed" but never
# actually returned) AND a false "under-verifies" warning (the real suites returned but never
# named, because the justification never names them -- it only names the verify-touched.sh
# invocation). A `verify-touched.sh` PATH argument is a touched-file path, not a suite-name
# claim; this phase's Files to modify declares an unrelated real-suite-covered path, so the
# measurement is bounded to suite_selection_select-grounded claims only -- and since the
# justification never actually claims a suite or the sentinel, the check must skip silently ──
TJ_UNRELATED_TEST_FILE="test-guard-git-push.sh"
f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_REAL_SUITE_PATH}\`" "\`bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/${TJ_UNRELATED_TEST_FILE}\` is the narrowing command.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Tier Justification"; then common_test_fail "TJ(verify-touched path-arg): verify-touched.sh PATH argument incorrectly misread as a suite claim: $out"; else common_test_pass "TJ(verify-touched path-arg): verify-touched.sh PATH argument draws no Tier Justification finding"; fi
if echo "$out" | grep -qF "[PASS]"; then common_test_pass "TJ(verify-touched path-arg): overall [PASS]"; else common_test_fail "TJ(verify-touched path-arg) did not PASS overall: $out"; fi

# ─── Tier Justification (verify-touched.sh substring collision, defect regression): the claim
# extraction's old anchoring stripped everything after the literal substring "verify-touched.sh"
# up to the next backtick, which also fires on the TAIL of the real suite name
# `test-verify-touched.sh` itself when that suite appears inside a `--only` CSV -- silently
# dropping every suite named after it in the list. Reproduced with the corpus's own actual
# mapping (never hardcoded): touching verify-touched.sh itself maps to a real suite set that
# includes test-verify-touched.sh plus at least one more suite; the claim below places
# test-verify-touched.sh FIRST in the CSV, deliberately followed by the remaining real suites,
# so a regression of the substring-collision defect would drop them and misreport
# "under-verifies" ──────────────────────────────────────────────────────────────────────────
TJ_VT_SELF_PATH="agent-system/extensions/core/scripts/verify-touched.sh"
mapfile -t TJ_VT_REAL_NAMES < <(suite_selection_select "$TJ_VT_SELF_PATH")
TJ_VT_HAS_TARGET=false
for _tj_vt_n in "${TJ_VT_REAL_NAMES[@]}"; do
  [[ "$_tj_vt_n" == "test-verify-touched.sh" ]] && TJ_VT_HAS_TARGET=true
done
if [[ "$TJ_VT_HAS_TARGET" == true && "${#TJ_VT_REAL_NAMES[@]}" -ge 2 ]]; then
  TJ_VT_REORDERED=("test-verify-touched.sh")
  for _tj_vt_n in "${TJ_VT_REAL_NAMES[@]}"; do
    [[ "$_tj_vt_n" == "test-verify-touched.sh" ]] && continue
    TJ_VT_REORDERED+=("$_tj_vt_n")
  done
  TJ_VT_CSV="$(IFS=,; echo "${TJ_VT_REORDERED[*]}")"
  f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_VT_SELF_PATH}\`" "\`suite_selection_select ${TJ_VT_SELF_PATH}\` returns \`${TJ_VT_REAL_NAMES[*]}\`, so the covering check is \`bash .claude/scripts/tests/run-all.sh --only ${TJ_VT_CSV}\`.")
  out=$("$VALIDATE_SRC" "$f" plan 2>&1)
  if echo "$out" | grep -qF "Tier Justification"; then common_test_fail "TJ(verify-touched substring collision): test-verify-touched.sh placed non-last in the CSV incorrectly drew a Tier Justification finding (suites after it were dropped): $out"; else common_test_pass "TJ(verify-touched substring collision): test-verify-touched.sh placed non-last in the CSV, with suites following it, draws no Tier Justification finding"; fi
  if echo "$out" | grep -qF "under-verifies"; then common_test_fail "TJ(verify-touched substring collision): suites following test-verify-touched.sh in the CSV were dropped from the claim (under-verifies fired): $out"; else common_test_pass "TJ(verify-touched substring collision): no suite following test-verify-touched.sh in the CSV was dropped from the claim"; fi
else
  common_test_fail "TJ(verify-touched substring collision): corpus assumption broke -- verify-touched.sh no longer maps to test-verify-touched.sh plus at least one other real suite (got: ${TJ_VT_REAL_NAMES[*]:-<none>}); fixture needs updating"
fi

# ─── Tier Justification (negative/fabrication): claim includes the real suite(s) PLUS a
# fabricated one that suite_selection_select never returns -- exactly one mismatch warning
# (fabrication only; the real suites' presence in the claim means no under-verification
# direction fires) ───────────────────────────────────────────────────────────────────────────
f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_REAL_SUITE_PATH}\`" "\`suite_selection_select ${TJ_REAL_SUITE_PATH}\` returns \`${TJ_REAL_SUITE_NAMES[*]}\`, so the covering check is \`bash .claude/scripts/tests/run-all.sh --only ${TJ_REAL_SUITE_NAMES_CSV},test-totally-fabricated-suite.sh\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
tj_warn_count=$(echo "$out" | grep -cF "Tier Justification")
if [[ "$tj_warn_count" -eq 1 ]]; then common_test_pass "TJ(negative): exactly one Tier Justification warning"; else common_test_fail "TJ(negative): expected exactly one Tier Justification warning, got $tj_warn_count: $out"; fi
if echo "$out" | grep -qF "fabricates coverage"; then common_test_pass "TJ(negative): warning identifies fabricated coverage"; else common_test_fail "TJ(negative) did not identify fabrication: $out"; fi
if echo "$out" | grep -qF "test-totally-fabricated-suite.sh"; then common_test_pass "TJ(negative): warning names the fabricated suite"; else common_test_fail "TJ(negative) did not name the fabricated suite: $out"; fi
rc=0; "$VALIDATE_SRC" "$f" plan --strict >/dev/null 2>&1 || rc=$?
if [[ $rc -ne 0 ]]; then common_test_pass "TJ(negative): --strict escalates to a non-zero exit"; else common_test_fail "TJ(negative): --strict did not escalate: rc=$rc"; fi
rc=0; "$VALIDATE_SRC" "$f" plan >/dev/null 2>&1 || rc=$?
if [[ $rc -eq 0 ]]; then common_test_pass "TJ(negative): default-mode exit stays 0 (advisory)"; else common_test_fail "TJ(negative): unexpected non-zero exit in default mode: rc=$rc"; fi

# ─── Tier Justification sentinel (i): claims __FULL_SWEEP__ for a path that actually maps to a
# real suite -- defect 2's own shape -- must WARN ───────────────────────────────────────────
f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_REAL_SUITE_PATH}\`" "\`suite_selection_select ${TJ_REAL_SUITE_PATH}\` returns the \`__FULL_SWEEP__\` sentinel, so the covering check is \`bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "unmeasured/false sentinel claim"; then common_test_pass "TJ-sentinel(i): fabricated sentinel claim WARNS"; else common_test_fail "TJ-sentinel(i) missing expected warning: $out"; fi

# ─── Tier Justification sentinel (ii): claims __FULL_SWEEP__ for a path genuinely unmapped to
# any suite -- the honest case -- must draw no finding ─────────────────────────────────────
f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_UNMAPPED_PATH}\`" "\`suite_selection_select ${TJ_UNMAPPED_PATH}\` returns the \`__FULL_SWEEP__\` sentinel, so the covering check is \`bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Tier Justification"; then common_test_fail "TJ-sentinel(ii): measured sentinel claim incorrectly drew a finding: $out"; else common_test_pass "TJ-sentinel(ii): measured sentinel claim draws no finding"; fi

# ─── Tier Justification sentinel (iii), defect regression -- NEGATED mention: the old check
# read ANY literal occurrence of __FULL_SWEEP__ as an affirmative sentinel claim, including a
# negated phrase explicitly stating the sentinel does NOT apply (observed real-world phrasing:
# "resolves 13 real suites with no __FULL_SWEEP__"). TJ_REAL_SUITE_PATH maps to real suite(s),
# so the old unconditional read would have misfired "unmeasured/false sentinel claim" against
# an honest justification. No `test-*.sh` token is named (mirroring the original phrasing, which
# names suites only by count), so this exercises the sentinel branch, not the suitelist branch ─
f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_REAL_SUITE_PATH}\`" "\`suite_selection_select ${TJ_REAL_SUITE_PATH}\` resolves ${#TJ_REAL_SUITE_NAMES[@]} real suite(s) and does not return the \`__FULL_SWEEP__\` sentinel, so the covering check runs the locally-selected suite set.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Tier Justification"; then common_test_fail "TJ-sentinel(iii) negated mention: a negated __FULL_SWEEP__ mention incorrectly drew a Tier Justification finding: $out"; else common_test_pass "TJ-sentinel(iii) negated mention: a negated __FULL_SWEEP__ mention draws no Tier Justification finding"; fi

# ─── Tier Justification sentinel (iv), defect-fix non-regression -- genuine AFFIRMATIVE
# sentinel claim must still be caught: narrowing the check for the negated case above must not
# disable the shape it exists to catch. Reuses TJ-sentinel(i)'s exact fixture shape (claims the
# sentinel with no negation word nearby, for a path that actually maps to a real suite) as an
# explicit, independently-labeled regression guard for this fix specifically ─────────────────
f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_REAL_SUITE_PATH}\`" "\`suite_selection_select ${TJ_REAL_SUITE_PATH}\` returns the \`__FULL_SWEEP__\` sentinel, so the covering check is \`bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "unmeasured/false sentinel claim"; then common_test_pass "TJ-sentinel(iv) affirmative claim: a genuine (non-negated) sentinel claim still WARNS after the negation-narrowing fix"; else common_test_fail "TJ-sentinel(iv) affirmative claim: the negation-narrowing fix over-suppressed a genuine affirmative sentinel claim: $out"; fi

# ─── Tier Justification mixed-set (honest suitelist): Files to modify mixes a genuinely
# unmapped path with a real suite-covered path -- suite_selection_select's output for the
# combined set now contains the sentinel ALONGSIDE the real suite(s) (compositional union, not
# the pre-fix short-circuit that collapsed the whole call to the sentinel alone). An honest
# suite-list claim naming only the real suite(s) -- never the sentinel token, which is not a
# claimable suite name -- must draw NO Tier Justification finding, even though the unmapped
# bookkeeping path stays declared in Files to modify. This is the exact false "fabricated claim"
# this task's fix removes ───────────────────────────────────────────────────────────────────
f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_UNMAPPED_PATH}\`
- \`${TJ_REAL_SUITE_PATH}\`" "\`suite_selection_select ${TJ_UNMAPPED_PATH} ${TJ_REAL_SUITE_PATH}\` returns \`${TJ_REAL_SUITE_NAMES[*]}\` (plus the full-sweep sentinel for the unmapped path, not itself a claimable suite name), so the covering check is \`bash .claude/scripts/tests/run-all.sh --only ${TJ_REAL_SUITE_NAMES_CSV}\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Tier Justification"; then common_test_fail "TJ-mixed(honest suitelist): honest mixed-set claim incorrectly drew a Tier Justification finding: $out"; else common_test_pass "TJ-mixed(honest suitelist): honest mixed-set claim (bookkeeping path retained, real suites named) draws no Tier Justification finding"; fi

# ─── Tier Justification mixed-set (false sentinel-only claim): the SAME mixed touched set as
# above, but the claim names ONLY the sentinel -- suite_selection_select's output is NOT
# sentinel-ONLY for this set (the real suite(s) are also present), so this must WARN exactly as
# a sentinel claim over any other suite-covered path would ────────────────────────────────────
f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_UNMAPPED_PATH}\`
- \`${TJ_REAL_SUITE_PATH}\`" "\`suite_selection_select ${TJ_UNMAPPED_PATH} ${TJ_REAL_SUITE_PATH}\` returns the \`__FULL_SWEEP__\` sentinel, so the covering check is \`bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "unmeasured/false sentinel claim"; then common_test_pass "TJ-mixed(false sentinel): a sentinel-only claim over a mixed touched set WARNS"; else common_test_fail "TJ-mixed(false sentinel) missing expected warning: $out"; fi

# ─── Tier Justification skip-case: Files to modify holds only the reserved __WHOLE_TREE__
# sentinel -- the remaining touched-path set is empty after filtering, so the check must skip
# silently even though the Tier Justification claim itself would otherwise mismatch ─────────
f=$(make_tj_fixture "**Files to modify**:
- \`__WHOLE_TREE__\` - deploy-headless.sh regenerates the entire deployed tree." "\`suite_selection_select\` is not applicable; this justification intentionally names a suite that does not exist, to prove the skip-case fires before any comparison is attempted: \`test-should-never-be-compared.sh\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Tier Justification"; then common_test_fail "TJ(skip-case): __WHOLE_TREE__-only phase incorrectly drew a Tier Justification finding: $out"; else common_test_pass "TJ(skip-case): __WHOLE_TREE__-only phase draws no Tier Justification finding"; fi

# ─── Tier Justification skip-case (prose sentinel): Files to modify holds only a
# "- none planned ..." prose sentinel (no backtick-path entry at all) -- the harvester already
# contributes zero paths for this shape (see FTM(b) above), so the remaining touched-path set is
# empty and the check must skip silently here too ──────────────────────────────────────────
f=$(make_tj_fixture "**Files to modify**:
- none planned - pure verification phase" "\`suite_selection_select\` is not applicable; this justification intentionally names a suite that does not exist, to prove the skip-case fires before any comparison is attempted: \`test-should-never-be-compared.sh\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Tier Justification"; then common_test_fail "TJ(skip-case, prose sentinel): incorrectly drew a Tier Justification finding: $out"; else common_test_pass "TJ(skip-case, prose sentinel): draws no Tier Justification finding"; fi

# ─── Tier Justification corpus resolution (verification_scope.project_suite_roots): covers the
# declared-resolvable, undeclared, and declared-but-absent outcomes of the ordered candidate
# list validate-artifact.sh now resolves its suite-selection backend through. Each declared case
# gets its OWN isolated scratch repo root under $WORKDIR carrying its own .claude-extensions.json
# AND its own plan fixture written *inside* that root (same isolation precedent as make_cgs_fixture
# above), so _cgs_resolve_repo_root's upward walk from the plan file's own directory finds the
# scratch root's declaration and never falls through to this real repository's own (which
# declares no verification_scope key, confirmed live at plan authoring). ───────────────────────

# make_tj_scope_fixture <declared_root_rel> <plant_lib:true|false> <touched_rel> <tier_justification>
# -- <declared_root_rel> is the repo-root-relative project-suite TESTS root to declare (e.g.
# "proj/scripts/tests"); when plant_lib=true, plants a mirror-shaped corpus: a COPY of the real
# suite-selection-lib.sh at the sibling "<dirname of declared_root_rel>/lib/suite-selection-lib.sh",
# plus a "test-<basename of touched_rel>" suite file inside the declared tests root, so
# suite_selection_select's own Stratum (a) strict basename pairing resolves <touched_rel> from
# INSIDE the planted corpus alone. Prints the plan fixture's path.
make_tj_scope_fixture() {
  local declared_root="$1" plant_lib="$2" touched_rel="$3" tier_justification="$4"
  local dir f lib_dir tests_dir base
  dir="$(mktemp -d --tmpdir="$WORKDIR" tjscope-XXXXXX)"
  printf '%s' "{\"verification_scope\": {\"project_suite_roots\": [\"${declared_root}\"]}}" > "$dir/.claude-extensions.json"
  tests_dir="${dir}/${declared_root}"
  lib_dir="$(dirname "${tests_dir}")/lib"
  mkdir -p "${tests_dir}"
  if [ "${plant_lib}" = "true" ]; then
    mkdir -p "${lib_dir}"
    cp "${SUITE_SELECTION_LIB}" "${lib_dir}/suite-selection-lib.sh"
    base="$(basename "${touched_rel}")"
    : > "${tests_dir}/test-${base}"
  fi
  f="${dir}/plan.md"
  cat > "$f" <<EOF
# Plan

- **Task**: 1 - x
- **Status**: [IMPLEMENTING]
- **Effort**: 1h
- **Dependencies**: none
- **Research Inputs**: none
- **Artifacts**: none
- **Standards**: none
- **Type**: meta

## Overview
x

## Goals & Non-Goals
x

## Risks & Mitigations
x

## Implementation Phases

### Phase 1: X [NOT STARTED]

**Verification Tier**: local

**Tier Justification**: ${tier_justification}

**Files to modify**:
- \`${touched_rel}\`

### Phase 2: Y [NOT STARTED]

**Verification Tier**: prose

**Files to modify**:
- \`path/to/anchor.ext\`

## Testing & Validation
x

## Artifacts & Outputs
x

## Rollback/Contingency
x
EOF
  echo "$f"
}

# tj_scope_expected <lib_path> <touched_rel> -- sources <lib_path> in an isolated command
# substitution subshell (never the suite-level $SUITE_SELECTION_LIB, which is already sourced
# into THIS process against the real repository's own corpus -- reusing it here would recreate
# inside the test the exact corpus mismatch this task fixes) and prints suite_selection_select's
# output for <touched_rel> against THAT corpus alone.
tj_scope_expected() {
  local lib_path="$1" touched_rel="$2"
  # shellcheck disable=SC1090
  ( . "${lib_path}" >/dev/null 2>&1; suite_selection_select "${touched_rel}" )
}

# ─── (A) Declared, resolvable: a declared project_suite_roots entry whose mirror-shaped corpus
# actually exists on disk. The touched path's basename has no suite in THIS repository's own
# corpus (confirmed via tj_scope_expected against the real $SUITE_SELECTION_LIB below), so a
# verdict that matches the planted corpus rather than the real one proves genuine measurement
# against the declared root, not a coincidental agreement. ─────────────────────────────────────
tjscope_declared_root="corpus652proj/scripts/tests"
tjscope_touched="corpus652proj/scripts/widget-$$.sh"
tjscope_expected_real="$(tj_scope_expected "${SUITE_SELECTION_LIB}" "${tjscope_touched}")"
if [ -n "${tjscope_expected_real}" ] && [ "${tjscope_expected_real}" != "${SUITE_SELECTION_FULL_SWEEP_SENTINEL}" ]; then
  common_test_fail "TJ-scope(A) precondition: touched path unexpectedly maps to a real suite in this repository's own corpus (${tjscope_expected_real}) -- fixture basename collides with a real suite; choose a different basename"
fi
tjscope_widget_suite="test-$(basename "${tjscope_touched}")"
f=$(make_tj_scope_fixture "${tjscope_declared_root}" "true" "${tjscope_touched}" \
  "\`suite_selection_select ${tjscope_touched}\` returns \`${tjscope_widget_suite}\`, so the covering check is \`bash .claude/scripts/tests/run-all.sh --only ${tjscope_widget_suite},test-totally-fabricated-suite.sh\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "fabricates coverage"; then common_test_pass "TJ-scope(A): declared-resolvable corpus measures the fabricated-extra mismatch"; else common_test_fail "TJ-scope(A): expected a fabricates-coverage finding against the planted corpus: $out"; fi
if echo "$out" | grep -qF "declared project suite root '${tjscope_declared_root}'"; then common_test_pass "TJ-scope(A): warning names the declared root, not the fallback"; else common_test_fail "TJ-scope(A): warning did not name the declared root: $out"; fi
rc=0; "$VALIDATE_SRC" "$f" plan >/dev/null 2>&1 || rc=$?
if [[ $rc -eq 0 ]]; then common_test_pass "TJ-scope(A): default-mode exit stays 0 (advisory)"; else common_test_fail "TJ-scope(A): unexpected non-zero exit in default mode: rc=$rc"; fi
# Remove the planted library copy only (leave the test-widget.sh suite file and the declaration
# in place) and re-run the SAME fixture: the verdict must now measure against the deployed/
# sibling fallback instead, proving the first run's verdict was not a coincidence. $dir/
# $tests_dir are make_tj_scope_fixture's own locals and are not visible here, so the planted
# library's path is recomputed independently from the fixture's own declared-root convention
# (<scratch root>/<dirname of declared_root>/lib/suite-selection-lib.sh).
f_dir="$(dirname "$f")"
rm -f "${f_dir}/$(dirname "${tjscope_declared_root}")/lib/suite-selection-lib.sh"
out2=$("$VALIDATE_SRC" "$f" plan 2>&1)
# Distinguish the per-phase corpus-attribution descriptor ("[corpus: ...]") from the separate
# one-time run-level warning, whose own prose also contains the bare phrase "declared project
# suite root(s)" -- the bracketed descriptor shape is the thing under test here.
if echo "$out2" | grep -qF "[corpus: deployed/sibling fallback" && ! echo "$out2" | grep -qF "[corpus: declared project suite root"; then
  common_test_pass "TJ-scope(A): removing the planted library copy falls back and no longer names the declared root"
else
  common_test_fail "TJ-scope(A): removing the planted library copy did not change the measured corpus as expected: $out2"
fi

# ─── (B) Undeclared: the pre-existing TJ fixtures above already run with no scratch
# .claude-extensions.json (their plan files live directly under $WORKDIR, and the real
# repository declares no verification_scope key), so their unchanged pass/fail outcomes already
# serve as this case's regression guard. Re-assert the positive case here explicitly, as this
# phase's own named undeclared-case coverage rather than relying implicitly on an earlier
# phase's assertions. ───────────────────────────────────────────────────────────────────────────
f=$(make_tj_fixture "**Files to modify**:
- \`${TJ_REAL_SUITE_PATH}\`" "\`suite_selection_select ${TJ_REAL_SUITE_PATH}\` returns \`${TJ_REAL_SUITE_NAMES[*]}\`, so the covering check is \`bash .claude/scripts/tests/run-all.sh --only ${TJ_REAL_SUITE_NAMES_CSV}\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Tier Justification"; then common_test_fail "TJ-scope(B) undeclared: measured claim incorrectly drew a Tier Justification finding: $out"; else common_test_pass "TJ-scope(B) undeclared: resolution is unaffected by the new candidate-list derivation"; fi

# ─── (C) Declared, but absent: a declared project_suite_roots entry whose mirror-shaped corpus
# does NOT exist on disk (plant_lib=false). The per-phase Tier-Justification outcome must match
# what the SAME honest claim would draw with nothing declared at all (no finding, since the
# fallback corpus and the undeclared corpus are the same corpus) -- asserted by the absence of
# any "Phase N Tier Justification" line -- while exactly one additional, run-level warning names
# the unresolvable declared root and the fallback corpus now in use, and the exit code stays 0. ──
tjscope_absent_root="corpus652other/scripts/tests"
tjscope_absent_touched="corpus652other/scripts/widget2-$$.sh"
f=$(make_tj_scope_fixture "${tjscope_absent_root}" "false" "${tjscope_absent_touched}" \
  "\`suite_selection_select ${tjscope_absent_touched}\` returns the \`__FULL_SWEEP__\` sentinel, so the covering check is \`bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>\`.")
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qE "Phase [0-9]+ Tier Justification"; then common_test_fail "TJ-scope(C): declared-but-absent root incorrectly drew a per-phase Tier Justification finding: $out"; else common_test_pass "TJ-scope(C): declared-but-absent root's per-phase outcome matches the undeclared case (no finding)"; fi
tjscope_c_runlevel_count=$(echo "$out" | grep -cF "did not resolve to an on-disk suite-selection-lib.sh")
if [[ "$tjscope_c_runlevel_count" -eq 1 ]]; then common_test_pass "TJ-scope(C): exactly one run-level warning for the unresolvable declared root"; else common_test_fail "TJ-scope(C): expected exactly one run-level warning, got $tjscope_c_runlevel_count: $out"; fi
if echo "$out" | grep -qF "${tjscope_absent_root}" && echo "$out" | grep -qF "deployed/sibling fallback"; then common_test_pass "TJ-scope(C): run-level warning names the unresolvable root and the fallback corpus"; else common_test_fail "TJ-scope(C): run-level warning did not name the root/fallback as expected: $out"; fi
rc=0; "$VALIDATE_SRC" "$f" plan >/dev/null 2>&1 || rc=$?
if [[ $rc -eq 0 ]]; then common_test_pass "TJ-scope(C): default-mode exit stays 0 (advisory, never a hard failure)"; else common_test_fail "TJ-scope(C): unexpected non-zero exit in default mode: rc=$rc"; fi

# ─── Carried-figure source-naming well-formedness (CFD): fixtures covering the recall-failure
# shapes that sank the rejected general detector -- plain inline, markdown emphasis, a table
# cell, a line-wrapped designator, and a closing bracket alone on its own line -- each in both a
# well-formed and a malformed variant, driven through BOTH report and plan fixtures via
# $VALIDATE_SRC (the check does not exist in the deployed tree until the redeploy phase). Plus a
# mention-suppression case and the hide-a-following-mark case the Risk table names explicitly. ──

run_cfd_case() {
  # Builds a fixture of the given type ("report" or "plan") carrying $2 as its body, drives it
  # through $VALIDATE_SRC in default and --strict modes, and leaves LAST_OUT/LAST_RC/LAST_STRICT_RC
  # set for the caller's assertions.
  local type="$1" body="$2" f
  if [[ "$type" == "report" ]]; then
    f=$(make_report_fixture "
${body}

## Recommendations
x")
  else
    f=$(make_plan_fixture '- **Status**: [IMPLEMENTING]' "

${body}")
  fi
  LAST_OUT=$("$VALIDATE_SRC" "$f" "$type" 2>&1)
  LAST_RC=0; "$VALIDATE_SRC" "$f" "$type" >/dev/null 2>&1 || LAST_RC=$?
  LAST_STRICT_RC=0; "$VALIDATE_SRC" "$f" "$type" --strict >/dev/null 2>&1 || LAST_STRICT_RC=$?
}

assert_cfd_silent() {
  # Matches any token this check covers (CARRIED-UNVERIFIED, CORPUS-UNVERIFIED, or
  # COVERAGE-UNVERIFIED) -- see CFD_TOKENS in validate-artifact.sh.
  local label="$1"
  if echo "$LAST_OUT" | grep -qE "(CARRIED-UNVERIFIED|CORPUS-UNVERIFIED|COVERAGE-UNVERIFIED) mark\(s\)"; then
    common_test_fail "$label: unexpected CFD advisory: $LAST_OUT"
  else
    common_test_pass "$label: no CFD advisory"
  fi
}

assert_cfd_empty() {
  local label="$1"
  if echo "$LAST_OUT" | grep -qF "empty or whitespace-only source designator"; then
    common_test_pass "$label: empty-designator advisory fires"
  else
    common_test_fail "$label: expected empty-designator advisory missing: $LAST_OUT"
  fi
  if [[ $LAST_RC -eq 0 ]]; then common_test_pass "$label: default-mode exit stays 0 (advisory only)"; else common_test_fail "$label: unexpected non-zero default-mode exit: rc=$LAST_RC"; fi
  if [[ $LAST_STRICT_RC -ne 0 ]]; then common_test_pass "$label: --strict escalates to non-zero exit"; else common_test_fail "$label: --strict did not escalate"; fi
}

assert_cfd_unclosed() {
  local label="$1"
  if echo "$LAST_OUT" | grep -qF "no closing bracket within the designator window"; then
    common_test_pass "$label: unclosed-bracket advisory fires"
  else
    common_test_fail "$label: expected unclosed-bracket advisory missing: $LAST_OUT"
  fi
  if [[ $LAST_RC -eq 0 ]]; then common_test_pass "$label: default-mode exit stays 0 (advisory only)"; else common_test_fail "$label: unexpected non-zero default-mode exit: rc=$LAST_RC"; fi
  if [[ $LAST_STRICT_RC -ne 0 ]]; then common_test_pass "$label: --strict escalates to non-zero exit"; else common_test_fail "$label: --strict did not escalate"; fi
}

# Shape A: plain inline
cfd_a_wf='A measured count was carried here [CARRIED-UNVERIFIED: reports/01_source.md].'
cfd_a_mf='A measured count was carried here [CARRIED-UNVERIFIED: ].'

# Shape B: inside markdown emphasis
cfd_b_wf='**A measured count was carried here [CARRIED-UNVERIFIED: reports/01_source.md].**'
cfd_b_mf='**A measured count was carried here [CARRIED-UNVERIFIED: ].**'

# Shape C: inside a markdown table cell
cfd_c_wf='| Claim | Note |
|-------|------|
| A measured count [CARRIED-UNVERIFIED: reports/01_source.md] | n/a |'
cfd_c_mf='| Claim | Note |
|-------|------|
| A measured count [CARRIED-UNVERIFIED: ] | n/a |'

# Shape D: wrapped across two or more source lines, designator continuing on a later line
cfd_d_wf='A measured count was carried here [CARRIED-UNVERIFIED: reports/01_source.md,
via a re-read of the prior session artifact performed at authoring time].'
cfd_d_mf='A measured count was carried here [CARRIED-UNVERIFIED:
   ].'

# Shape E: the closing bracket alone on its own line, only whitespace before it
cfd_e_wf='A measured count was carried here [CARRIED-UNVERIFIED: reports/01_source.md
].'
cfd_e_mf='A measured count was carried here [CARRIED-UNVERIFIED:
].'

for _cfd_type in report plan; do
  run_cfd_case "$_cfd_type" "$cfd_a_wf"; assert_cfd_silent "CFD-A($_cfd_type) plain-inline WF"
  run_cfd_case "$_cfd_type" "$cfd_a_mf"; assert_cfd_empty  "CFD-A($_cfd_type) plain-inline MF"

  run_cfd_case "$_cfd_type" "$cfd_b_wf"; assert_cfd_silent "CFD-B($_cfd_type) emphasis WF"
  run_cfd_case "$_cfd_type" "$cfd_b_mf"; assert_cfd_empty  "CFD-B($_cfd_type) emphasis MF"

  run_cfd_case "$_cfd_type" "$cfd_c_wf"; assert_cfd_silent "CFD-C($_cfd_type) table-cell WF"
  run_cfd_case "$_cfd_type" "$cfd_c_mf"; assert_cfd_empty  "CFD-C($_cfd_type) table-cell MF"

  run_cfd_case "$_cfd_type" "$cfd_d_wf"; assert_cfd_silent "CFD-D($_cfd_type) line-wrapped WF"
  run_cfd_case "$_cfd_type" "$cfd_d_mf"; assert_cfd_empty  "CFD-D($_cfd_type) line-wrapped MF"

  run_cfd_case "$_cfd_type" "$cfd_e_wf"; assert_cfd_silent "CFD-E($_cfd_type) bracket-alone-on-own-line WF"
  run_cfd_case "$_cfd_type" "$cfd_e_mf"; assert_cfd_empty  "CFD-E($_cfd_type) bracket-alone-on-own-line MF"
done

# ─── CFD mention-suppression: a backticked bare token and a grep command literal in ordinary
# prose draw NO advisory at all ──────────────────────────────────────────────────────────────
cfd_mention_body='This section discusses the `[CARRIED-UNVERIFIED:` token and the search command `grep -rl "\[CARRIED-UNVERIFIED:" specs/` used to find it.'
run_cfd_case "report" "$cfd_mention_body"; assert_cfd_silent "CFD-mention(report) backtick and grep-literal mentions"
run_cfd_case "plan" "$cfd_mention_body"; assert_cfd_silent "CFD-mention(plan) backtick and grep-literal mentions"

# ─── CFD hide-a-following-mark: an unclosed MENTION earlier in the document, followed later by
# a genuinely malformed (empty-designator) real mark -- the later mark must still be flagged,
# and the suppressed mention must draw nothing of its own (it is never searched for a closing
# bracket at all, so it cannot absorb the later mark's bracket into itself). ────────────────
cfd_hide_body='This section mentions `[CARRIED-UNVERIFIED:` informally without ever closing the reference, in a sentence that continues on at some length before the next paragraph begins. Later in the same document a real claim was carried [CARRIED-UNVERIFIED: ] with no source named at all.'
run_cfd_case "report" "$cfd_hide_body"
if echo "$LAST_OUT" | grep -qF "no closing bracket"; then common_test_fail "CFD-hide(report): the suppressed mention incorrectly drew its own unclosed-bracket advisory: $LAST_OUT"; else common_test_pass "CFD-hide(report): the suppressed mention draws no unclosed-bracket advisory of its own"; fi
assert_cfd_empty "CFD-hide(report) later malformed mark"

# ─── CFD bounded window: a genuinely unclosed (non-mention) occurrence followed, beyond the
# bounded designator window, by an unrelated closing bracket -- must still report UNCLOSED
# rather than silently treating the distant bracket as this occurrence's own close. ─────────
cfd_filler=""
for _cfd_i in $(seq 1 600); do cfd_filler="${cfd_filler}x"; done
cfd_bounded_body="A measured count was carried here [CARRIED-UNVERIFIED: ${cfd_filler} and only much later does an unrelated bracket appear]."
run_cfd_case "report" "$cfd_bounded_body"; assert_cfd_unclosed "CFD-bounded-window(report) bracket beyond the 500-char window"

# ─── CFD second token (CORPUS-UNVERIFIED): the Phase 1 mechanism parameterized over a token
# list, per CFD_TOKENS in validate-artifact.sh -- well-formed draws no advisory, an empty
# argument draws a named one, and a backticked mention of the token draws nothing, through the
# SAME mechanism already pinned above for CARRIED-UNVERIFIED. ─────────────────────────────────
cfd_corpus_wf='A recommendation to tighten the parser was checked against the corpus [CORPUS-UNVERIFIED: specs/ test suites / depth-counter marker rule].'
cfd_corpus_mf='A recommendation to tighten the parser was checked against the corpus [CORPUS-UNVERIFIED: ].'
cfd_corpus_mention='This section discusses the `[CORPUS-UNVERIFIED:` token and its required argument.'

run_cfd_case "report" "$cfd_corpus_wf"; assert_cfd_silent "CFD-CORPUS(report) well-formed"
run_cfd_case "report" "$cfd_corpus_mf"; assert_cfd_empty  "CFD-CORPUS(report) empty designator"
run_cfd_case "plan" "$cfd_corpus_wf"; assert_cfd_silent "CFD-CORPUS(plan) well-formed"
run_cfd_case "plan" "$cfd_corpus_mf"; assert_cfd_empty  "CFD-CORPUS(plan) empty designator"
run_cfd_case "report" "$cfd_corpus_mention"; assert_cfd_silent "CFD-CORPUS(report) mention-suppression"

# ─── CFD second token: confirm the existing CARRIED-UNVERIFIED fixtures still pass unchanged
# after parameterization -- re-run two of the earlier representative cases (one WF, one MF). ──
run_cfd_case "report" "$cfd_a_wf"; assert_cfd_silent "CFD-A(report) plain-inline WF (post-parameterization re-check)"
run_cfd_case "report" "$cfd_a_mf"; assert_cfd_empty  "CFD-A(report) plain-inline MF (post-parameterization re-check)"

# ─── CFD third token (COVERAGE-UNVERIFIED): Phase 8's enumeration-completeness disclosure mark,
# brought under CFD_TOKENS by Phase 9 -- same WF/MF/mention-suppression coverage as the second
# token above, through the SAME parameterized mechanism. ──────────────────────────────────────
cfd_coverage_wf='Every call site was found by this enumeration [COVERAGE-UNVERIFIED: grep -rn FOO; not cross-checked with a second pattern].'
cfd_coverage_mf='Every call site was found by this enumeration [COVERAGE-UNVERIFIED: ].'
cfd_coverage_mention='This section discusses the `[COVERAGE-UNVERIFIED:` token and its required argument.'

run_cfd_case "report" "$cfd_coverage_wf"; assert_cfd_silent "CFD-COVERAGE(report) well-formed"
run_cfd_case "report" "$cfd_coverage_mf"; assert_cfd_empty  "CFD-COVERAGE(report) empty designator"
run_cfd_case "plan" "$cfd_coverage_wf"; assert_cfd_silent "CFD-COVERAGE(plan) well-formed"
run_cfd_case "plan" "$cfd_coverage_mf"; assert_cfd_empty  "CFD-COVERAGE(plan) empty designator"
run_cfd_case "report" "$cfd_coverage_mention"; assert_cfd_silent "CFD-COVERAGE(report) mention-suppression"

# Confirm the first two tokens' fixtures still pass unchanged after this second parameterization
# extension.
run_cfd_case "report" "$cfd_corpus_wf"; assert_cfd_silent "CFD-CORPUS(report) well-formed (post-third-token re-check)"
run_cfd_case "report" "$cfd_corpus_mf"; assert_cfd_empty  "CFD-CORPUS(report) empty designator (post-third-token re-check)"

# ─── Coupled generated-surfaces (CGS) fixture builder: each case gets its OWN isolated
# subdirectory under $WORKDIR carrying its own .claude-extensions.json, so the check's upward
# walk from the plan file's own directory finds THAT declaration and never the real
# repository's (which declares nothing, per the Scope Hypothesis this check's own phase
# recorded). Phase 1 varies via $2; Phase 2 is a fixed anchor, same shape as
# make_two_phase_ftm_fixture above. Uses $VALIDATE_SRC (not the deploy-tree-first $VALIDATE),
# the same precedent the FTM-shape cases (g)/(h) above already establish, since this check
# lands in the source store ahead of its own redeploy phase. ───────────────────────────────────
make_cgs_fixture() {
  local ext_json="$1" phase1_ftm="$2"
  local dir f
  dir="$(mktemp -d --tmpdir="$WORKDIR" cgs-XXXXXX)"
  printf '%s' "$ext_json" > "$dir/.claude-extensions.json"
  f="$dir/plan.md"
  cat > "$f" <<EOF
# Plan

- **Task**: 1 - x
- **Status**: [IMPLEMENTING]
- **Effort**: 1h
- **Dependencies**: none
- **Research Inputs**: none
- **Artifacts**: none
- **Standards**: none
- **Type**: meta

## Overview
x

## Goals & Non-Goals
x

## Risks & Mitigations
x

## Implementation Phases

### Phase 1: X [NOT STARTED]

**Verification Tier**: prose
${phase1_ftm}

### Phase 2: Y [NOT STARTED]

**Verification Tier**: prose

**Files to modify**:
- \`path/to/anchor.ext\`

## Testing & Validation
x

## Artifacts & Outputs
x

## Rollback/Contingency
x
EOF
  echo "$f"
}

# ─── CGS(a): a declared trigger matches this phase's own path, and the entry's generated path
# is MISSING from the phase's Files-to-modify set -- warns, naming the trigger, the missing
# path, and (because commit_blocking defaults/declares true) the same-phase-regeneration note. ─
f=$(make_cgs_fixture \
  '{"coupled_generated_surfaces": [{"trigger_glob": "src/*.lean", "generated_paths": ["generated/status.typ"], "commit_blocking": true}]}' \
  '
**Files to modify**:
- `src/foo.lean` - edit a docstring')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "matches declared coupled-surface trigger 'src/*.lean' but omits generated path(s) (generated/status.typ)"; then common_test_pass "CGS(a): matched trigger with missing generated path warns"; else common_test_fail "CGS(a) missing expected warning: $out"; fi
if echo "$out" | grep -qF "commit-blocking, so same-phase regeneration is owed"; then common_test_pass "CGS(a): commit_blocking=true note included"; else common_test_fail "CGS(a) missing commit-blocking note: $out"; fi

# ─── CGS(b): same declaration, but the generated path IS present in this phase's own
# Files-to-modify set -- silent (no false positive). ────────────────────────────────────────────
f=$(make_cgs_fixture \
  '{"coupled_generated_surfaces": [{"trigger_glob": "src/*.lean", "generated_paths": ["generated/status.typ"], "commit_blocking": true}]}' \
  '
**Files to modify**:
- `src/foo.lean` - edit a docstring
- `generated/status.typ` - regenerated in this same phase')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "omits generated path"; then common_test_fail "CGS(b): false-positive warning when generated path is present: $out"; else common_test_pass "CGS(b): no false-positive when generated path is present"; fi

# ─── CGS(c): no coupled_generated_surfaces key at all (fail-open-on-absence) -- silent. ────────
f=$(make_cgs_fixture '{}' '
**Files to modify**:
- `src/foo.lean` - edit a docstring')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "omits generated path"; then common_test_fail "CGS(c): false-positive warning with no declaration key: $out"; else common_test_pass "CGS(c): no declaration key is silent"; fi

# ─── CGS(d): a malformed entry (empty trigger_glob) is DROPPED with its own named warning,
# while a sibling VALID entry still applies to this same phase. ─────────────────────────────────
f=$(make_cgs_fixture \
  '{"coupled_generated_surfaces": [{"trigger_glob": "", "generated_paths": ["x.gen"]}, {"trigger_glob": "src/*.lean", "generated_paths": ["generated/status.typ"], "commit_blocking": true}]}' \
  '
**Files to modify**:
- `src/foo.lean` - edit a docstring')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "dropping malformed coupled_generated_surfaces entry at index 0"; then common_test_pass "CGS(d): malformed entry dropped with its own named warning"; else common_test_fail "CGS(d) missing malformed-entry warning: $out"; fi
if echo "$out" | grep -qF "matches declared coupled-surface trigger 'src/*.lean' but omits generated path(s) (generated/status.typ)"; then common_test_pass "CGS(d): sibling valid entry still applies"; else common_test_fail "CGS(d) sibling valid entry did not apply: $out"; fi

# ─── CGS(e): --strict promotes the warning through the existing total_issues = errors + warnings
# branch -- no new strictness logic added. ───────────────────────────────────────────────────────
f=$(make_cgs_fixture \
  '{"coupled_generated_surfaces": [{"trigger_glob": "src/*.lean", "generated_paths": ["generated/status.typ"], "commit_blocking": true}]}' \
  '
**Files to modify**:
- `src/foo.lean` - edit a docstring')
rc=0; "$VALIDATE_SRC" "$f" plan >/dev/null 2>&1 || rc=$?
if [[ $rc -eq 0 ]]; then common_test_pass "CGS(e): default-mode exit 0 (warning alone does not fail the gate)"; else common_test_fail "CGS(e): unexpected non-zero exit in default mode: rc=$rc"; fi
rc=0; "$VALIDATE_SRC" "$f" plan --strict >/dev/null 2>&1 || rc=$?
if [[ $rc -ne 0 ]]; then common_test_pass "CGS(e): --strict escalates to a non-zero exit"; else common_test_fail "CGS(e): --strict did not escalate: rc=$rc"; fi

# ─── CGS(f): a phase whose own Files-to-modify paths match NO declared trigger_glob -- silent. ─
f=$(make_cgs_fixture \
  '{"coupled_generated_surfaces": [{"trigger_glob": "other/*.foo", "generated_paths": ["generated/status.typ"], "commit_blocking": true}]}' \
  '
**Files to modify**:
- `src/foo.lean` - edit a docstring')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "omits generated path"; then common_test_fail "CGS(f): false-positive warning when no trigger matches: $out"; else common_test_pass "CGS(f): no trigger match is silent"; fi

# ─── CGS(g): a declared entry's optional `note` field is diagnostic output only (never
# interpreted/matched against anything) but IS surfaced verbatim in the warning, mirroring
# derived_artifact_probes' own `component` field. ───────────────────────────────────────────────
f=$(make_cgs_fixture \
  '{"coupled_generated_surfaces": [{"trigger_glob": "src/*.lean", "generated_paths": ["generated/status.typ"], "commit_blocking": true, "note": "see docs/development/LEAN_STYLE_GUIDE.md"}]}' \
  '
**Files to modify**:
- `src/foo.lean` - edit a docstring')
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "note: see docs/development/LEAN_STYLE_GUIDE.md"; then common_test_pass "CGS(g): declared note is surfaced verbatim in the warning"; else common_test_fail "CGS(g) missing note in warning: $out"; fi

# ─── Argument-order-reversed guard: a `<type> <artifact_path>` invocation must be diagnosed as a
# swap, not reported as a missing file named after the type keyword. Driven via $VALIDATE_SRC
# (not $VALIDATE) because the guard lives only in the source store until this task's own deploy
# phase lands it under .claude/ -- see $VALIDATE_SRC's own header comment above for why. ────────
f=$(make_plan_fixture "- **Status**: [IMPLEMENTING]")
out=$("$VALIDATE_SRC" report "$f" 2>&1)
rc=0; "$VALIDATE_SRC" report "$f" >/dev/null 2>&1 || rc=$?
if echo "$out" | grep -qF "Argument order reversed"; then common_test_pass "arg-order: reversed invocation names argument order as the fault"; else common_test_fail "arg-order: reversed invocation did not name argument order: $out"; fi
if echo "$out" | grep -qF "File not found"; then common_test_fail "arg-order: reversed invocation still reports a phantom missing file: $out"; else common_test_pass "arg-order: reversed invocation does not report a missing file"; fi
if [[ $rc -eq 4 ]]; then common_test_pass "arg-order: reversed invocation exits 4"; else common_test_fail "arg-order: reversed invocation exited $rc, expected 4"; fi

# ─── Argument-order ambiguous-case matrix (acceptance criterion 3): each case the task
# enumerates has a decided, tested behaviour. All driven via $VALIDATE_SRC, per the same
# redeploy-timing reasoning as the case immediately above. ──────────────────────────────────────

# ambiguous(a): both arguments are type keywords -- today's behaviour is unchanged: arg2 being a
# keyword means the swap predicate's second conjunct is false, so arg1 ("report") is treated as
# the path and reported missing.
out=$("$VALIDATE_SRC" report plan 2>&1)
rc=0; "$VALIDATE_SRC" report plan >/dev/null 2>&1 || rc=$?
if echo "$out" | grep -qF "File not found: report"; then common_test_pass "ambiguous(a): both-keywords invocation still reports File not found: report"; else common_test_fail "ambiguous(a): unexpected output: $out"; fi
if [[ $rc -eq 3 ]]; then common_test_pass "ambiguous(a): both-keywords invocation exits 3"; else common_test_fail "ambiguous(a): exited $rc, expected 3"; fi

# ambiguous(b): neither argument is a type keyword -- a genuine, correctly-reported missing file.
out=$("$VALIDATE_SRC" foo bar 2>&1)
rc=0; "$VALIDATE_SRC" foo bar >/dev/null 2>&1 || rc=$?
if echo "$out" | grep -qF "File not found: foo"; then common_test_pass "ambiguous(b): neither-keyword invocation reports File not found: foo"; else common_test_fail "ambiguous(b): unexpected output: $out"; fi
if [[ $rc -eq 3 ]]; then common_test_pass "ambiguous(b): neither-keyword invocation exits 3"; else common_test_fail "ambiguous(b): exited $rc, expected 3"; fi

# ambiguous(c): a real file literally named `report`, paired with an invalid type. This is the
# case that fails if the predicate's file-existence conjunct is dropped -- it pins the guard
# against the near-miss remedy (moving the case dispatch ahead of the file test without adding
# the conjunct would make THIS case misfire as a reversed-order diagnosis instead of the correct
# "Unknown artifact type").
real_report_dir="$(mktemp -d --tmpdir="$WORKDIR" realreport-XXXXXX)"
echo "x" > "$real_report_dir/report"
out=$(cd "$real_report_dir" && "$VALIDATE_SRC" report bogus 2>&1)
rc=0; (cd "$real_report_dir" && "$VALIDATE_SRC" report bogus >/dev/null 2>&1) || rc=$?
if echo "$out" | grep -qF "Unknown artifact type: bogus"; then common_test_pass "ambiguous(c): real file named report with invalid type reports Unknown artifact type"; else common_test_fail "ambiguous(c): unexpected output: $out"; fi
if echo "$out" | grep -qF "Argument order reversed"; then common_test_fail "ambiguous(c): false positive -- misdiagnosed as a reversed invocation: $out"; else common_test_pass "ambiguous(c): not misdiagnosed as a reversed invocation"; fi
if [[ $rc -eq 4 ]]; then common_test_pass "ambiguous(c): real file named report with invalid type exits 4"; else common_test_fail "ambiguous(c): exited $rc, expected 4"; fi

# ambiguous(d): a real file literally named `report`, paired with a VALID type -- treated as
# path-plus-type and validated as a plan, not diverted by the swap guard.
real_report_dir2="$(mktemp -d --tmpdir="$WORKDIR" realreport2-XXXXXX)"
cp "$f" "$real_report_dir2/report"
out=$(cd "$real_report_dir2" && "$VALIDATE_SRC" report plan 2>&1)
if echo "$out" | grep -qF "Argument order reversed"; then common_test_fail "ambiguous(d): false positive -- real file named report with valid type misdiagnosed as reversed: $out"; else common_test_pass "ambiguous(d): real file named report with valid type is validated normally, not diverted"; fi

# ambiguous(e): a genuinely missing path with a valid type still reports File not found at exit
# 3, byte-unchanged (acceptance criterion 3's explicit carve-out).
out=$("$VALIDATE_SRC" /nonexistent.md report 2>&1)
rc=0; "$VALIDATE_SRC" /nonexistent.md report >/dev/null 2>&1 || rc=$?
if echo "$out" | grep -qF "File not found: /nonexistent.md"; then common_test_pass "ambiguous(e): genuinely missing path with valid type still reports File not found"; else common_test_fail "ambiguous(e): unexpected output: $out"; fi
if [[ $rc -eq 3 ]]; then common_test_pass "ambiguous(e): genuinely missing path with valid type still exits 3"; else common_test_fail "ambiguous(e): exited $rc, expected 3"; fi

# ═══════════════════════════════════════════════════════════════════════════════════════════
# Plan Tier: tier-keyed required sections and the light-tier size gate
# (context/formats/plan-format.md's `## Plan Tiers` section). Driven via $VALIDATE_SRC
# throughout -- this check lives only in the source store until this task's own redeploy phase
# lands it under .claude/, same reasoning as the Tier Justification ceiling cases above.
# ═══════════════════════════════════════════════════════════════════════════════════════════

# (1) light fixture omitting all four light-optional sections exits 0 with no error.
f=$(make_tiered_plan_fixture '- **Plan Tier**: light' no 0)
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "[PASS]"; then common_test_pass "tier(1): light plan omitting the four optional sections PASSES"; else common_test_fail "tier(1): unexpected output: $out"; fi
if echo "$out" | grep -qE "\[ERROR\]"; then common_test_fail "tier(1): unexpected error: $out"; fi

# (2) the same fixture with the **Plan Tier:** punctuation form behaves identically.
f=$(make_tiered_plan_fixture '- **Plan Tier:** light' no 0)
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "[PASS]"; then common_test_pass "tier(2): **Plan Tier:** punctuation form PASSES identically"; else common_test_fail "tier(2): unexpected output: $out"; fi

# (3) a tier-absent fixture omitting those same sections still errors on each missing section
# (the backward-compatibility assertion -- absent tier defaults to the stricter phased set).
f=$(make_tiered_plan_fixture '' no 0)
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Missing required section: ## Goals & Non-Goals"; then common_test_pass "tier(3): tier-absent, optional sections omitted -- errors on Goals & Non-Goals"; else common_test_fail "tier(3): unexpected output: $out"; fi
if echo "$out" | grep -qF "Missing required section: ## Risks & Mitigations"; then common_test_pass "tier(3): tier-absent, optional sections omitted -- errors on Risks & Mitigations"; else common_test_fail "tier(3): unexpected output: $out"; fi
if echo "$out" | grep -qF "Missing required section: ## Artifacts & Outputs"; then common_test_pass "tier(3): tier-absent, optional sections omitted -- errors on Artifacts & Outputs"; else common_test_fail "tier(3): unexpected output: $out"; fi
if echo "$out" | grep -qF "Missing required section: ## Rollback/Contingency"; then common_test_pass "tier(3): tier-absent, optional sections omitted -- errors on Rollback/Contingency"; else common_test_fail "tier(3): unexpected output: $out"; fi

# (4) an explicit phased fixture behaves identically to the tier-absent one.
f=$(make_tiered_plan_fixture '- **Plan Tier**: phased' no 0)
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Missing required section: ## Goals & Non-Goals"; then common_test_pass "tier(4): explicit phased, optional sections omitted -- errors identically to tier-absent"; else common_test_fail "tier(4): unexpected output: $out"; fi

# (5) an unrecognized tier value warns and is validated against the phased (stricter) set --
# i.e. still errors on the omitted sections, never silently selects the relaxed light set.
f=$(make_tiered_plan_fixture '- **Plan Tier**: lite' no 0)
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "Unrecognized **Plan Tier** value: lite"; then common_test_pass "tier(5): unrecognized tier value warns by name"; else common_test_fail "tier(5): unexpected output: $out"; fi
if echo "$out" | grep -qF "Missing required section: ## Goals & Non-Goals"; then common_test_pass "tier(5): unrecognized tier value still validated against the phased set"; else common_test_fail "tier(5): unexpected output: $out"; fi

# (6) a light fixture padded past 10240 bytes warns, exits 0 in default mode, and exits
# non-zero under --strict.
f=$(make_tiered_plan_fixture '- **Plan Tier**: light' no 10300)
_tier6_size=$(wc -c < "$f" | tr -d ' ')
if [[ "$_tier6_size" -gt 10240 ]]; then common_test_pass "tier(6): padded light fixture measures over 10240 bytes ($_tier6_size)"; else common_test_fail "tier(6): padded fixture only $_tier6_size bytes, expected > 10240"; fi
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
rc=0; "$VALIDATE_SRC" "$f" plan >/dev/null 2>&1 || rc=$?
if echo "$out" | grep -qF "over the <= ~10240 byte"; then common_test_pass "tier(6): over-size light plan warns by name"; else common_test_fail "tier(6): unexpected output: $out"; fi
if [[ $rc -eq 0 ]]; then common_test_pass "tier(6): over-size light plan still exits 0 in default mode"; else common_test_fail "tier(6): exited $rc, expected 0 in default mode"; fi
rc=0; "$VALIDATE_SRC" "$f" plan --strict >/dev/null 2>&1 || rc=$?
if [[ $rc -ne 0 ]]; then common_test_pass "tier(6): over-size light plan exits non-zero under --strict"; else common_test_fail "tier(6): --strict unexpectedly exited 0"; fi

# (7) a light fixture under 10240 bytes emits no size warning.
f=$(make_tiered_plan_fixture '- **Plan Tier**: light' no 0)
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qF "over the <= ~10240 byte"; then common_test_fail "tier(7): unexpected size warning on an under-target light fixture: $out"; else common_test_pass "tier(7): under-target light fixture emits no size warning"; fi

# (8) D5: per-phase **Files to modify** and **Verification Tier** stay required under the
# light tier too -- a light fixture still errors when a phase omits **Files to modify**, and
# still warns when a phase omits **Verification Tier**.
f=$(make_tiered_plan_fixture '- **Plan Tier**: light' no 0 yes no)
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qE "\[ERROR\].*Files to modify"; then common_test_pass "tier(8): light plan still errors on an omitted Files to modify block"; else common_test_fail "tier(8): unexpected output: $out"; fi

f=$(make_tiered_plan_fixture '- **Plan Tier**: light' no 0 no yes)
out=$("$VALIDATE_SRC" "$f" plan 2>&1)
if echo "$out" | grep -qE "\[WARN\].*Verification Tier"; then common_test_pass "tier(8): light plan still warns on an omitted Verification Tier field"; else common_test_fail "tier(8): unexpected output: $out"; fi

echo ""
common_test_info "Target scripts: $VALIDATE ; $VALIDATE_SRC ; $UPDATE_PLAN_STATUS ; $PLAN_STATUS_LIB"
echo "PASSED: $PASSED"
echo "FAILED: $FAILED"

if [[ $FAILED -gt 0 ]]; then
  exit 1
fi
exit 0

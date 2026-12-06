#!/usr/bin/env bash
# test-suite-selection-dual-copy.sh - Dual-copy identity suite for suite-selection-lib.sh:
# sources the DEPLOYED copy (.claude/scripts/lib/suite-selection-lib.sh) and the SOURCE-STORE
# copy (agent-system/extensions/core/scripts/lib/suite-selection-lib.sh) in separate subshells
# and asserts suite_selection_select returns an IDENTICAL result for the same input path through
# either copy. Before the anchoring ruling this library's own header now records, the two copies
# disagreed for the exact same byte-identical file because suite discovery anchored on
# `_SSL_SELF_DIR` -- the directory the SOURCED copy physically lives in -- rather than on
# repository structure. This suite is the task's own VERIFY requirement: red before that fix,
# green after.
#
# Root resolution via common_test_repo_root/common_test_ext_root (never a fixed-depth walk).
#
# Five cases, each comparing both copies' output for one fixed input path (CASE_*_PATH below):
#   A (reproducer)        the git-extension command doc this task's symptom was reported
#                          against; diverges today. The agreed-after-fix answer must be the real
#                          suite, never both copies agreeing on the sentinel.
#   B (core doc path)     a doc path under core's own tree; diverges today by exactly one suite.
#   C (core lib path)     a widely-referenced core library path; diverges today by a double-digit
#                          suite count. Asserted as SET identity only, never a hardcoded count,
#                          since the corpus-wide total drifts as suites are added.
#   D (control, agrees)   a core script that already agrees in both copies today; guards against
#                          a fix that perturbs an already-correct case.
#   E (control, sentinel) a path that is unmappable in BOTH copies today; guards against
#                          over-widening turning a correct full-sweep sentinel into a false
#                          mapping.
#
# Each copy is sourced in its OWN subshell per call -- sourcing both into one shell would collide
# on every `_ssl_`-prefixed function name and on the three `_SSL_*` variables, making the
# comparison meaningless rather than merely awkward.
#
# SELF-MATCH PRECAUTION: every CASE_*_PATH's basename is written SPLIT across a string-literal
# boundary (`"...x""y"`), never as one contiguous literal, anywhere in this file (including this
# header). Stratum (b)'s corpus-wide `grep -l -F` scan treats this suite's OWN text as part of
# the corpus it searches once this file is itself deployed; an unsplit basename here would make
# this suite self-select for its own case path, corrupting the exact-match assertions below
# (cases D and E in particular -- a case asserting "the agreed output is exactly X" breaks the
# moment this file's own text becomes one more hit for X's basename). Same hazard, same remedy
# family as test-validate-artifact.sh's TJ_UNMAPPED_PATH PID-suffix precaution -- a different
# mechanism (PID suffix there vs. a split literal here) because that path is synthetic and need
# not exist on disk, while these must be real, existing files to reproduce the actual symptom.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || EXT_ROOT="$REPO_ROOT/agent-system/extensions"

DEPLOYED_LIB="$REPO_ROOT/.claude/scripts/lib/suite-selection-lib.sh"
SOURCE_LIB="$EXT_ROOT/core/scripts/lib/suite-selection-lib.sh"
SENTINEL="__FULL_SWEEP__"

if [ ! -f "$DEPLOYED_LIB" ]; then
  echo "ERROR: expected $DEPLOYED_LIB" >&2
  exit 2
fi
if [ ! -f "$SOURCE_LIB" ]; then
  echo "ERROR: expected $SOURCE_LIB" >&2
  exit 2
fi

# See "SELF-MATCH PRECAUTION" above -- each basename below is split across a string-literal
# boundary so it never appears as one contiguous substring anywhere in this file's own text.
CASE_A_PATH="agent-system/extensions/git/commands/slic""e.md"
CASE_B_PATH="agent-system/extensions/core/context/formats/plan-format.m""d"
CASE_C_PATH="agent-system/extensions/core/scripts/lib/common.s""h"
CASE_D_PATH="agent-system/extensions/core/scripts/orchestrate-recap.s""h"
CASE_E_PATH="agent-system/extensions/nix/context/project/nix/domain/flakes.m""d"
CASE_A_EXPECT_SUITE="test-slice-series.sh"
CASE_D_EXPECT_SUITE="test-orchestrate-recap.s""h"

PASSED=0
FAILED=0

# select_via <lib_path> <path...> -- sources <lib_path> in a fresh subshell (cwd pinned to
# $REPO_ROOT, matching every real caller's own invocation context) and echoes
# suite_selection_select's sorted, de-duplicated output for the given path(s).
select_via() {
  local lib="$1"
  shift
  (
    cd "$REPO_ROOT" || exit 1
    # shellcheck source=/dev/null
    source "$lib"
    suite_selection_select "$@"
  )
}

# dual_copy_case <label> <path> -- runs <path> through both copies, records a PASS/FAIL on
# whether they agree, and sets DUAL_COPY_LAST_OUT to the deployed copy's output (one basename per
# line) so the caller can layer additional per-case assertions on top of the identity check
# itself. MUST NOT be called inside a `$(...)` capture -- its own common_test_pass/_fail calls
# write directly to this suite's real stdout and must not be swallowed by the caller.
dual_copy_case() {
  local label="$1" path="$2"
  local deployed_out source_out
  deployed_out="$(select_via "$DEPLOYED_LIB" "$path")"
  source_out="$(select_via "$SOURCE_LIB" "$path")"
  if [ "$deployed_out" = "$source_out" ]; then
    common_test_pass "$label: deployed and source-store copies agree"
  else
    common_test_fail "$label: deployed and source-store copies disagree" \
      "deployed:
$deployed_out

source-store:
$source_out"
  fi
  DUAL_COPY_LAST_OUT="$deployed_out"
}

# =====================================================================
# Case A (reproducer)
# =====================================================================
dual_copy_case "case A (reproducer)" "$CASE_A_PATH"
case_a_out="$DUAL_COPY_LAST_OUT"
if printf '%s\n' "$case_a_out" | grep -qxF "$CASE_A_EXPECT_SUITE" \
  && ! printf '%s\n' "$case_a_out" | grep -qxF "$SENTINEL"; then
  common_test_pass "case A (reproducer): agreed output is non-sentinel and contains the real suite"
else
  common_test_fail "case A (reproducer): expected non-sentinel output containing the real suite" "$case_a_out"
fi

# =====================================================================
# Case B (core doc path)
# =====================================================================
dual_copy_case "case B (core doc path)" "$CASE_B_PATH"

# =====================================================================
# Case C (core lib path) -- identity only; never a hardcoded count (see header).
# =====================================================================
dual_copy_case "case C (core lib path)" "$CASE_C_PATH"

# =====================================================================
# Case D (control, already agrees)
# =====================================================================
dual_copy_case "case D (control, already agrees)" "$CASE_D_PATH"
case_d_out="$DUAL_COPY_LAST_OUT"
if printf '%s\n' "$case_d_out" | grep -qxF "$CASE_D_EXPECT_SUITE"; then
  common_test_pass "case D (control, already agrees): agreed output still names the control's expected suite"
else
  common_test_fail "case D (control, already agrees): expected the control's suite in the agreed output" "$case_d_out"
fi

# =====================================================================
# Case E (control, unmappable in both)
# =====================================================================
dual_copy_case "case E (control, unmappable in both)" "$CASE_E_PATH"
case_e_out="$DUAL_COPY_LAST_OUT"
if [ "$case_e_out" = "$SENTINEL" ]; then
  common_test_pass "case E (control, unmappable in both): agreed output stays the bare sentinel"
else
  common_test_fail "case E (control, unmappable in both): expected the bare sentinel, got a mapping" "$case_e_out"
fi

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="

[ "$FAILED" -eq 0 ] && exit 0 || exit 1

#!/usr/bin/env bash
# test-task-lookup-lib.sh - Fixture-driven regression suite for scripts/lib/task-lookup-lib.sh's
# two literal/free-text resolver functions: task_lookup_resolve_path and
# task_lookup_resolve_text. task_lookup_dir and the other pre-existing functions in this library
# are not re-tested here; this suite is scoped to the two new functions.
#
# Structural model: scripts/tests/test-common-lib.sh's direct-source-and-call model
# (common_test_pass/common_test_fail/common_test_info, a mktemp -d workdir with a trap EXIT
# cleanup). The subject is resolved SOURCE-STORE ONLY (never deploy-tree-first): a freshly-added
# function may not yet exist in a stale deployed tree, the same overlay rationale
# test-gate-out-repair-reporting.sh's own PROBE_LIB_SRC comment documents.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (library not found, or REPO_ROOT unresolvable).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LIB="$(common_test_resolve_subject "task-lookup-lib.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/lib/task-lookup-lib.sh" \
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/task-lookup-lib.sh")" || exit 2
common_test_declare_subject "$LIB"
# shellcheck disable=SC1090
source "$LIB"

PASSED=0
FAILED=0

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

FIXTURE_ROOT="$WORKDIR/repo"

# ── Fixture repo root: one active task directory, one archived task directory ────────────────
ACTIVE_NUM=560
ACTIVE_SLUG="active_fixture_task"
ARCHIVED_NUM=561
ARCHIVED_SLUG="archived_fixture_task"
NONEXISTENT_NUM=999
NONEXISTENT_SLUG="nonexistent_fixture_task"

mkdir -p "$FIXTURE_ROOT/specs/${ACTIVE_NUM}_${ACTIVE_SLUG}/reports"
echo "active content" > "$FIXTURE_ROOT/specs/${ACTIVE_NUM}_${ACTIVE_SLUG}/reports/01_x.md"

mkdir -p "$FIXTURE_ROOT/specs/archive/${ARCHIVED_NUM}_${ARCHIVED_SLUG}/reports"
echo "archived content" > "$FIXTURE_ROOT/specs/archive/${ARCHIVED_NUM}_${ARCHIVED_SLUG}/reports/01_y.md"

ACTIVE_PATH="specs/${ACTIVE_NUM}_${ACTIVE_SLUG}/reports/01_x.md"
ARCHIVED_LIVE_CITATION="specs/${ARCHIVED_NUM}_${ARCHIVED_SLUG}/reports/01_y.md"
ARCHIVED_RESOLVED="specs/archive/${ARCHIVED_NUM}_${ARCHIVED_SLUG}/reports/01_y.md"
NONEXISTENT_PATH="specs/${NONEXISTENT_NUM}_${NONEXISTENT_SLUG}/reports/01_z.md"
MARKER='[UNRESOLVED PRIOR-ART PATH: not found under specs/ or specs/archive/]'

# =====================================================================
# Fixture (a): a literal archived task's path resolves to its specs/archive/... location.
# =====================================================================
out="$(task_lookup_resolve_path "$ARCHIVED_LIVE_CITATION" "$FIXTURE_ROOT")"; rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$ARCHIVED_RESOLVED" ]; then
  common_test_pass "fixture (a): archived task's live-path citation resolves to its specs/archive/... location"
else
  common_test_fail "fixture (a): expected rc=0 out='$ARCHIVED_RESOLVED', got rc=$rc out='$out'"
fi

# =====================================================================
# Fixture (b): an active task's path resolves unchanged, byte-identical.
# =====================================================================
out="$(task_lookup_resolve_path "$ACTIVE_PATH" "$FIXTURE_ROOT")"; rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$ACTIVE_PATH" ]; then
  common_test_pass "fixture (b): active task's path resolves unchanged, byte-identical"
else
  common_test_fail "fixture (b): expected rc=0 out='$ACTIVE_PATH', got rc=$rc out='$out'"
fi

# =====================================================================
# Fixture (c): an unresolvable path -- a number matching no task on either side, and separately
# a string that is not a specs/ path at all -- returns nonzero with empty stdout.
# =====================================================================
out="$(task_lookup_resolve_path "$NONEXISTENT_PATH" "$FIXTURE_ROOT")"; rc=$?
if [ "$rc" -ne 0 ] && [ -z "$out" ]; then
  common_test_pass "fixture (c): a number matching no task on either side returns nonzero with empty stdout"
else
  common_test_fail "fixture (c, number-miss): expected nonzero rc, empty stdout; got rc=$rc out='$out'"
fi

out="$(task_lookup_resolve_path "not/a/specs/path/at/all.md" "$FIXTURE_ROOT")"; rc=$?
if [ "$rc" -ne 0 ] && [ -z "$out" ]; then
  common_test_pass "fixture (c): a string that is not a specs/ path at all returns nonzero with empty stdout"
else
  common_test_fail "fixture (c, non-specs-path): expected nonzero rc, empty stdout; got rc=$rc out='$out'"
fi

# Through task_lookup_resolve_text, the same unresolvable citation carries the marker.
out="$(task_lookup_resolve_text "See $NONEXISTENT_PATH for context." "$FIXTURE_ROOT")"
expected="See ${NONEXISTENT_PATH} ${MARKER} for context."
if [ "$out" = "$expected" ]; then
  common_test_pass "fixture (c): task_lookup_resolve_text annotates an unresolvable citation with the marker"
else
  common_test_fail "fixture (c, text): expected '$expected', got '$out'"
fi

# =====================================================================
# Fixture (d): the DIRECTORY half resolves (the archived task exists) but the trailing segments
# do not exist under either location -- still reported unresolved, never silently half-resolved.
# =====================================================================
missing_tail="specs/${ARCHIVED_NUM}_${ARCHIVED_SLUG}/reports/99_does_not_exist.md"
out="$(task_lookup_resolve_path "$missing_tail" "$FIXTURE_ROOT")"; rc=$?
if [ "$rc" -eq 1 ] && [ -z "$out" ]; then
  common_test_pass "fixture (d): directory resolves (redirected to archive) but trailing segments missing -- reported unresolved (rc=1), not half-resolved"
else
  common_test_fail "fixture (d): expected rc=1, empty stdout; got rc=$rc out='$out'"
fi

# =====================================================================
# Fixture (h): the DIRECTORY half needs NO redirection (it is already correct and active -- the
# real shape at the plan-revision aux composer's ${TASK_DIR_ABS}-embedded output-file
# instruction, naming a file about to be WRITTEN, not a prior-art citation) but the trailing
# segment does not exist yet. This is NOT an archive-staleness defect: task_lookup_resolve_path
# returns 2 (distinct from fixture (d)'s rc=1), and task_lookup_resolve_text leaves the citation
# untouched rather than marking it.
# =====================================================================
not_yet_written="specs/${ACTIVE_NUM}_${ACTIVE_SLUG}/.not-yet-written.json"
out="$(task_lookup_resolve_path "$not_yet_written" "$FIXTURE_ROOT")"; rc=$?
if [ "$rc" -eq 2 ] && [ -z "$out" ]; then
  common_test_pass "fixture (h): directory already active (no redirect needed) with a not-yet-written trailing segment returns rc=2, empty stdout"
else
  common_test_fail "fixture (h): expected rc=2, empty stdout; got rc=$rc out='$out'"
fi

forward_ref_text="Write JSON to '${FIXTURE_ROOT}/${not_yet_written}' when done."
out="$(task_lookup_resolve_text "$forward_ref_text" "$FIXTURE_ROOT")"
if [ "$out" = "$forward_ref_text" ]; then
  common_test_pass "fixture (h): task_lookup_resolve_text leaves a not-yet-written output-file instruction byte-identical, unmarked"
else
  common_test_fail "fixture (h, text): expected unchanged '$forward_ref_text', got '$out'"
fi

# =====================================================================
# Fixture (e): a cross-repo absolute citation (prefix is NOT this fixture's repo_root) is left
# verbatim and unmarked.
# =====================================================================
foreign_text="See /home/someone/Projects/Other/${ARCHIVED_LIVE_CITATION} for context."
out="$(task_lookup_resolve_text "$foreign_text" "$FIXTURE_ROOT")"
if [ "$out" = "$foreign_text" ]; then
  common_test_pass "fixture (e): a cross-repo absolute citation is left verbatim and unmarked"
else
  common_test_fail "fixture (e): expected unchanged '$foreign_text', got '$out'"
fi

# =====================================================================
# Fixture (f): a match embedded in an absolute path UNDER repo_root keeps its absolute prefix
# and gets the archive-resolved tail.
# =====================================================================
own_abs_text="See ${FIXTURE_ROOT}/${ARCHIVED_LIVE_CITATION} for context."
expected_own_abs="See ${FIXTURE_ROOT}/${ARCHIVED_RESOLVED} for context."
out="$(task_lookup_resolve_text "$own_abs_text" "$FIXTURE_ROOT")"
if [ "$out" = "$expected_own_abs" ]; then
  common_test_pass "fixture (f): a match under this repo's own absolute prefix keeps that prefix and resolves its tail"
else
  common_test_fail "fixture (f): expected '$expected_own_abs', got '$out'"
fi

# =====================================================================
# Fixture (g): multi-match text with one resolvable and one unresolvable citation resolves the
# first and marks only the second; re-running the pass over already-marked text adds no second
# marker.
# =====================================================================
multi_text="See $ARCHIVED_LIVE_CITATION and $NONEXISTENT_PATH and $ACTIVE_PATH done."
expected_multi="See $ARCHIVED_RESOLVED and ${NONEXISTENT_PATH} ${MARKER} and $ACTIVE_PATH done."
out="$(task_lookup_resolve_text "$multi_text" "$FIXTURE_ROOT")"
if [ "$out" = "$expected_multi" ]; then
  common_test_pass "fixture (g): multi-match text resolves the first citation and marks only the second"
else
  common_test_fail "fixture (g, first-pass): expected '$expected_multi', got '$out'"
fi

out2="$(task_lookup_resolve_text "$out" "$FIXTURE_ROOT")"
if [ "$out2" = "$out" ]; then
  common_test_pass "fixture (g): re-running the pass over already-marked/already-resolved text adds no second marker and is a no-op"
else
  common_test_fail "fixture (g, idempotency): re-run changed the text; got '$out2', want unchanged '$out'"
fi

# =====================================================================
# Negative control: a description with no specs/ citation at all passes through unchanged.
# =====================================================================
plain_text="This description mentions nothing path-shaped at all."
out="$(task_lookup_resolve_text "$plain_text" "$FIXTURE_ROOT")"
if [ "$out" = "$plain_text" ]; then
  common_test_pass "negative control: text with no specs/ citation passes through unchanged"
else
  common_test_fail "negative control: expected unchanged '$plain_text', got '$out'"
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

#!/usr/bin/env bash
# test-reap-tmp-sweep.sh - Fixture-driven suite for reap-tmp-sweep.sh's two subcommands
# (scratchpad-reap, litter-reap). Never touches the real /tmp -- every case points
# TMP_SWEEP_CLAUDE_ROOT / TMP_SWEEP_LITTER_ROOT at a synthetic `mktemp -d` fixture root built by
# this suite.
#
# Structural model: test-deploy-root-guard.sh (the resolve-then-declare subject-resolution pair
# from lib/common.sh, plus common_test_pass/fail, common_test_workdir_init). Resolved
# SOURCE-STORE-first (same rationale: this suite validates the script as it is developed in the
# source store).
#
# Coverage:
#   scratchpad-reap:
#     (a) a `^-`-named depth-1 dir with a `scratchpad`-bearing, past-threshold depth-2 dir ->
#         candidate, reaped
#     (b) a non-`^-` depth-1 dir (the `bash-edit-diff` shape) -> never a candidate
#     (c) a depth-2 dir lacking a `scratchpad` subdirectory -> never a candidate
#     (d) a dir whose OWN mtime is stale but whose descendant content is fresh -> spared (the
#         dangerous-direction divergence case)
#     (e) a dir past threshold -> reaped
#     (f) the dir named by $CLAUDE_CODE_SESSION_ID -> spared even though past threshold
#     (g) non-vacuousness: each gate's opposite direction trips (fresh content -> spared;
#         unset session id -> excludes nothing, no error)
#     (h) --dry-run deletes nothing: before/after `find` manifest is byte-identical
#   litter-reap:
#     (i) each of the four allow-listed patterns matches its own fixture entry past threshold
#     (j) a fresh entry of each shape is spared
#     (k) non-vacuousness negatives: a planted `tmp.NNNN` and a planted `sf1-plugin-xyz` (no
#         `-test-` substring) are BOTH left untouched past threshold
#     (l) --dry-run deletes nothing: before/after manifest is byte-identical
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (the
# subject script was not found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SUBJECT="$(common_test_resolve_subject "reap-tmp-sweep.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/reap-tmp-sweep.sh" \
  "$SCRIPT_DIR/../reap-tmp-sweep.sh")" || exit 2
common_test_declare_subject "$SUBJECT"

PASSED=0
FAILED=0

common_test_workdir_init

# ─────────────────────────────────────────────────────────────────────────────────────────────
# Helpers
# ─────────────────────────────────────────────────────────────────────────────────────────────

# manifest <root> -- a sorted, byte-stable listing of every path + mtime under <root>, for a
# before/after --dry-run no-op comparison.
manifest() {
  find "$1" -printf '%p %T@\n' 2>/dev/null | sort
}

# ─────────────────────────────────────────────────────────────────────────────────────────────
# scratchpad-reap fixture construction
# ─────────────────────────────────────────────────────────────────────────────────────────────
SCRATCH_ROOT="$WORKDIR/claude-fake"
mkdir -p "$SCRATCH_ROOT"

# (a)/(e) a `^-`-named depth-1 dir, past-threshold session dir with a scratchpad/ subdir
mkdir -p "$SCRATCH_ROOT/-slug-a/sess-stale/scratchpad"
touch "$SCRATCH_ROOT/-slug-a/sess-stale/scratchpad/file.txt"
touch -d "50 hours ago" "$SCRATCH_ROOT/-slug-a/sess-stale/scratchpad/file.txt"
touch -d "50 hours ago" "$SCRATCH_ROOT/-slug-a/sess-stale/scratchpad"
touch -d "50 hours ago" "$SCRATCH_ROOT/-slug-a/sess-stale"

# (g) fresh session dir -> must be spared
mkdir -p "$SCRATCH_ROOT/-slug-a/sess-fresh/scratchpad"
touch "$SCRATCH_ROOT/-slug-a/sess-fresh/scratchpad/file.txt"

# (b) non-`^-` depth-1 dir (bash-edit-diff shape) with an otherwise-qualifying, past-threshold
# session dir inside -> must never be a candidate
mkdir -p "$SCRATCH_ROOT/bash-edit-diff/sess-x/scratchpad"
touch "$SCRATCH_ROOT/bash-edit-diff/sess-x/scratchpad/file.txt"
touch -d "50 hours ago" "$SCRATCH_ROOT/bash-edit-diff/sess-x/scratchpad/file.txt"
touch -d "50 hours ago" "$SCRATCH_ROOT/bash-edit-diff/sess-x/scratchpad"
touch -d "50 hours ago" "$SCRATCH_ROOT/bash-edit-diff/sess-x"

# (c) a `^-`-named depth-1 dir whose depth-2 child has NO scratchpad/ subdir, past threshold
mkdir -p "$SCRATCH_ROOT/-slug-a/sess-noscratchpad"
touch -d "50 hours ago" "$SCRATCH_ROOT/-slug-a/sess-noscratchpad"

# (d) dangerous-direction divergence: the session dir's OWN mtime is stale, but its descendant
# content is fresh -> must be spared (recursive-max key, never the dir's own mtime)
mkdir -p "$SCRATCH_ROOT/-slug-a/sess-dirstale/scratchpad"
touch "$SCRATCH_ROOT/-slug-a/sess-dirstale/scratchpad/freshfile.txt"
touch -d "50 hours ago" "$SCRATCH_ROOT/-slug-a/sess-dirstale"

# (f) the invoking session, past threshold content, but must be excluded by id
mkdir -p "$SCRATCH_ROOT/-slug-a/sess-invoker/scratchpad"
touch "$SCRATCH_ROOT/-slug-a/sess-invoker/scratchpad/file.txt"
touch -d "50 hours ago" "$SCRATCH_ROOT/-slug-a/sess-invoker/scratchpad/file.txt"
touch -d "50 hours ago" "$SCRATCH_ROOT/-slug-a/sess-invoker/scratchpad"
touch -d "50 hours ago" "$SCRATCH_ROOT/-slug-a/sess-invoker"

run_scratchpad() {
  TMP_SWEEP_CLAUDE_ROOT="$SCRATCH_ROOT" CLAUDE_CODE_SESSION_ID="sess-invoker" \
    bash "$SUBJECT" scratchpad-reap "$@" 2>&1
}

# --- (h) --dry-run deletes nothing: before/after manifest byte-identical ---
BEFORE="$(manifest "$SCRATCH_ROOT")"
DRYOUT="$(run_scratchpad --dry-run)"
AFTER="$(manifest "$SCRATCH_ROOT")"

if [ "$BEFORE" = "$AFTER" ]; then
  common_test_pass "scratchpad-reap --dry-run: fixture manifest unchanged"
else
  common_test_fail "scratchpad-reap --dry-run: fixture manifest changed" "$(diff <(echo "$BEFORE") <(echo "$AFTER"))"
fi

# --- (a)/(e) stale candidate reported ---
if grep -q "sess-stale" <<< "$DRYOUT"; then
  common_test_pass "scratchpad-reap --dry-run: past-threshold session dir reported as candidate"
else
  common_test_fail "scratchpad-reap --dry-run: expected sess-stale in output" "$DRYOUT"
fi

# --- (g) fresh session dir spared ---
if ! grep -q "sess-fresh" <<< "$DRYOUT"; then
  common_test_pass "scratchpad-reap --dry-run: fresh session dir not reported (non-vacuous)"
else
  common_test_fail "scratchpad-reap --dry-run: fresh session dir should not appear" "$DRYOUT"
fi

# --- (b) non-^- depth-1 dir never a candidate ---
if ! grep -q "bash-edit-diff" <<< "$DRYOUT"; then
  common_test_pass "scratchpad-reap --dry-run: non-'^-' depth-1 dir (bash-edit-diff) never a candidate"
else
  common_test_fail "scratchpad-reap --dry-run: bash-edit-diff should never appear" "$DRYOUT"
fi

# --- (c) depth-2 dir lacking scratchpad/ never a candidate ---
if ! grep -q "sess-noscratchpad" <<< "$DRYOUT"; then
  common_test_pass "scratchpad-reap --dry-run: depth-2 dir lacking scratchpad/ never a candidate"
else
  common_test_fail "scratchpad-reap --dry-run: sess-noscratchpad should never appear" "$DRYOUT"
fi

# --- (d) dangerous-direction divergence: dir-mtime-stale/content-fresh is spared ---
if ! grep -q "sess-dirstale" <<< "$DRYOUT"; then
  common_test_pass "scratchpad-reap --dry-run: stale-dir-mtime/fresh-content dir spared (recursive-max key)"
else
  common_test_fail "scratchpad-reap --dry-run: sess-dirstale should be spared (dangerous-direction case)" "$DRYOUT"
fi

# --- (f) invoking session excluded by id even though past threshold ---
if ! grep -q "would reap:.*sess-invoker" <<< "$DRYOUT"; then
  common_test_pass "scratchpad-reap --dry-run: invoking session excluded by id, never reaped"
else
  common_test_fail "scratchpad-reap --dry-run: sess-invoker should be excluded, not reaped" "$DRYOUT"
fi

# --- unset session id excludes nothing, no error ---
UNSET_OUT="$(TMP_SWEEP_CLAUDE_ROOT="$SCRATCH_ROOT" bash "$SUBJECT" scratchpad-reap --dry-run 2>&1)"
UNSET_RC=$?
if [ "$UNSET_RC" -eq 0 ] && grep -q "would reap:.*sess-invoker" <<< "$UNSET_OUT"; then
  common_test_pass "scratchpad-reap --dry-run: unset \$CLAUDE_CODE_SESSION_ID excludes nothing, no error"
else
  common_test_fail "scratchpad-reap --dry-run: unset session id should exclude nothing (rc=$UNSET_RC)" "$UNSET_OUT"
fi

# --- live reap: sess-stale actually removed, sess-fresh/sess-invoker survive ---
LIVEOUT="$(run_scratchpad)"
if [ ! -d "$SCRATCH_ROOT/-slug-a/sess-stale" ] \
    && [ -d "$SCRATCH_ROOT/-slug-a/sess-fresh" ] \
    && [ -d "$SCRATCH_ROOT/-slug-a/sess-invoker" ] \
    && [ -d "$SCRATCH_ROOT/-slug-a/sess-dirstale" ]; then
  common_test_pass "scratchpad-reap (live): stale candidate removed, spared candidates survive"
else
  common_test_fail "scratchpad-reap (live): unexpected post-reap filesystem state" "$LIVEOUT"
fi

# ─────────────────────────────────────────────────────────────────────────────────────────────
# litter-reap fixture construction
# ─────────────────────────────────────────────────────────────────────────────────────────────
LITTER_ROOT="$WORKDIR/tmp-fake"
mkdir -p "$LITTER_ROOT"

plant_stale() {
  touch "$LITTER_ROOT/$1"
  touch -d "7 hours ago" "$LITTER_ROOT/$1"
}
plant_fresh() {
  touch "$LITTER_ROOT/$1"
}

# (i) one past-threshold entry per allow-listed pattern
plant_stale "skill-task-data.123.json"
plant_stale "sf1-plugin-test-abc"
plant_stale "verify-touched-timings.foo"
plant_stale "lb-abc"

# (j) one fresh entry per allow-listed pattern -> must be spared
plant_fresh "skill-task-data.456.json"
plant_fresh "sf1-other-test-xyz"
plant_fresh "verify-touched-timings.bar"
plant_fresh "lb-fresh"

# (k) non-vacuousness negatives: these must NEVER be touched regardless of age
plant_stale "tmp.NNNN"
plant_stale "sf1-plugin-xyz"   # no "-test-" substring -> outside the narrow allow-listed shape

run_litter() {
  TMP_SWEEP_LITTER_ROOT="$LITTER_ROOT" bash "$SUBJECT" litter-reap "$@" 2>&1
}

# --- (l) --dry-run deletes nothing ---
LBEFORE="$(manifest "$LITTER_ROOT")"
LDRYOUT="$(run_litter --dry-run)"
LAFTER="$(manifest "$LITTER_ROOT")"

if [ "$LBEFORE" = "$LAFTER" ]; then
  common_test_pass "litter-reap --dry-run: fixture manifest unchanged"
else
  common_test_fail "litter-reap --dry-run: fixture manifest changed" "$(diff <(echo "$LBEFORE") <(echo "$LAFTER"))"
fi

for stale_name in "skill-task-data.123.json" "sf1-plugin-test-abc" "verify-touched-timings.foo" "lb-abc"; do
  if grep -qF "$stale_name" <<< "$LDRYOUT"; then
    common_test_pass "litter-reap --dry-run: stale '$stale_name' reported as candidate"
  else
    common_test_fail "litter-reap --dry-run: expected '$stale_name' in output" "$LDRYOUT"
  fi
done

for fresh_name in "skill-task-data.456.json" "sf1-other-test-xyz" "verify-touched-timings.bar" "lb-fresh"; do
  if ! grep -qF "$fresh_name" <<< "$LDRYOUT"; then
    common_test_pass "litter-reap --dry-run: fresh '$fresh_name' not reported (non-vacuous)"
  else
    common_test_fail "litter-reap --dry-run: fresh '$fresh_name' should not appear" "$LDRYOUT"
  fi
done

# --- (k) negatives: tmp.NNNN and bare sf1-plugin-xyz are left untouched past threshold ---
if ! grep -qF "tmp.NNNN" <<< "$LDRYOUT"; then
  common_test_pass "litter-reap --dry-run: 'tmp.NNNN' never matched (owned by run_tmp_fixture_pass instead)"
else
  common_test_fail "litter-reap --dry-run: 'tmp.NNNN' must never be matched by this sweep" "$LDRYOUT"
fi
if ! grep -qF "sf1-plugin-xyz" <<< "$LDRYOUT"; then
  common_test_pass "litter-reap --dry-run: bare 'sf1-plugin-xyz' (no -test- substring) never matched"
else
  common_test_fail "litter-reap --dry-run: 'sf1-plugin-xyz' must never be matched by the narrow sf1-*-test-* shape" "$LDRYOUT"
fi

# --- live reap: stale allow-listed entries removed; fresh + negative-case entries survive ---
LLIVEOUT="$(run_litter)"
if [ ! -e "$LITTER_ROOT/skill-task-data.123.json" ] \
    && [ ! -e "$LITTER_ROOT/sf1-plugin-test-abc" ] \
    && [ ! -e "$LITTER_ROOT/verify-touched-timings.foo" ] \
    && [ ! -e "$LITTER_ROOT/lb-abc" ] \
    && [ -e "$LITTER_ROOT/skill-task-data.456.json" ] \
    && [ -e "$LITTER_ROOT/tmp.NNNN" ] \
    && [ -e "$LITTER_ROOT/sf1-plugin-xyz" ]; then
  common_test_pass "litter-reap (live): stale allow-listed entries removed, fresh/negative-case entries survive"
else
  common_test_fail "litter-reap (live): unexpected post-reap filesystem state" "$LLIVEOUT"
fi

echo ""
echo "====================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "====================================="

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0

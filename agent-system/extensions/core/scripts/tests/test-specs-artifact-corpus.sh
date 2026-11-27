#!/usr/bin/env bash
# test-specs-artifact-corpus.sh - A live-corpus suite reading the real specs/ task-artifact
# tree directly (not a fixture), asserting only invariants measured green against the live
# corpus at authoring time. This is the suite scripts/tests/suite-selection-noclass.data's new
# `specs/*/reports/*`, `specs/*/plans/*`, `specs/*/summaries/*` and `specs/*/handoffs/*` rows
# name in `lints`: no existing suite in this corpus reads the live specs/ artifact tree (every
# artifact-adjacent suite -- test-validate-artifact.sh, test-validate-state.sh,
# test-check-record-versioning.sh -- is fixture-driven against a scratch repo), and an empty
# `lints` field in that data file is mechanically inert (scripts/lib/unmapped-fallback-lib.sh's
# `_umf_noclass_lookup` returns the empty string and `unmapped_fallback_classify`'s `[ -n ... ]`
# test then falls the path through to OWED exactly as if no row existed), so a legitimate
# "this path class affects no suite individually" declaration needs a real suite that genuinely
# reads the class. This suite is that suite.
#
# FOUR ASSERTIONS, each re-measured green against the live tree before being kept (see the
# implementation plan's Phase 2 Risk row and Scope Hypothesis for the authoring-time numbers):
#   (i)   every `artifacts[].path` declared for an `active_projects` entry in specs/state.json
#         exists on disk.
#   (ii)  no file directly under a `reports/`, `plans/`, `summaries/` or `handoffs/` directory
#         anywhere under specs/ is zero-length.
#   (iii) every `*.json` under an active (non-`archive`, non-`vault`) task directory
#         (`specs/<digits>_*`) parses.
#   (iv)  every `*.jsonl` under one of those same task directories parses line-wise (each
#         non-blank line is independently valid JSON).
#
# DELIBERATELY NOT ASSERTED: any `MM_{slug}.md` filename-convention check. Measured red at
# authoring time (hundreds of pre-existing violations across specs/vault/** and active tasks
# alike), so asserting it here would land this suite red on arrival -- see the plan's Phase 2
# task list. Locks and orchestration runtime files (`.issues.lock`, `.metrics.lock`,
# `.return-meta.lock`, `.decisions.lock`, anything under `specs/.orchestration/`) are legitimately
# zero-length and are excluded from assertion (ii) -- though in practice none of those basenames
# ever sit directly under one of the four artifact-bearing subdirectories this assertion scopes
# to, the exclusion is kept explicit rather than relying on that coincidence.
#
# DEGRADATION: a loud, named SKIP (exit 2, the shared environment-error convention -- never a
# silent pass) when `jq` is absent from PATH, or when the resolved repo has no `specs/` tree at
# all. Both are environment conditions this suite cannot assert anything meaningful without.
#
# Root resolution via common_test_repo_root (never a fixed-depth `cd ../../..` walk, which gate
# 29's root-resolution lint rejects). Uses common_test_pass/common_test_fail/common_test_info
# directly (shape (b) of lint-test-harness-adoption.sh) rather than local pass()/fail()/info()
# definitions -- this file MUST NOT also define its own pass()/fail()/info(), per lib/common.sh's
# own documented rule.
#
# Kept deliberately `unit`-safe: this file names none of the three heavyweight corpus-runner
# tool basenames anywhere, including in comments like this one (the textual match
# lint-unit-integration-boundary.sh runs is literal, not semantic), since it is declared `unit`
# in suite-classification.data -- it only reads specs/ directly with jq/find/grep.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (jq
# absent, or no specs/ tree).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

if [ -z "$REPO_ROOT" ]; then
  echo "ERROR: test-specs-artifact-corpus.sh: could not resolve repo root from $SCRIPT_DIR" >&2
  exit 2
fi

if ! command -v jq >/dev/null 2>&1; then
  common_test_info "SKIPPED (environment error): jq is not on PATH -- this suite reads specs/state.json and *.json/*.jsonl artifacts via jq and cannot assert anything meaningful without it."
  exit 2
fi

SPECS_DIR="$REPO_ROOT/specs"
STATE_JSON="$SPECS_DIR/state.json"

if [ ! -d "$SPECS_DIR" ]; then
  common_test_info "SKIPPED (environment error): $SPECS_DIR does not exist -- this is a live-corpus suite with nothing to read in a repository with no specs/ tree."
  exit 2
fi

PASSED=0
FAILED=0

# ─── Case (i): every active_projects[].artifacts[].path in specs/state.json exists on disk ────
if [ -f "$STATE_JSON" ]; then
  i_total=0
  i_missing=0
  i_missing_list=""
  while IFS= read -r rel_path; do
    [ -n "$rel_path" ] || continue
    i_total=$((i_total + 1))
    if [ ! -f "$REPO_ROOT/$rel_path" ]; then
      i_missing=$((i_missing + 1))
      i_missing_list="${i_missing_list}  $rel_path"$'\n'
    fi
  done < <(jq -r '.active_projects[]?.artifacts[]?.path // empty' "$STATE_JSON" 2>/dev/null)

  if [ "$i_missing" -eq 0 ]; then
    common_test_pass "artifacts[].path existence: all $i_total declared artifact path(s) in specs/state.json exist on disk"
  else
    common_test_fail "artifacts[].path existence: $i_missing of $i_total declared artifact path(s) do not exist on disk" "$i_missing_list"
  fi
else
  common_test_fail "artifacts[].path existence: specs/state.json not found at $STATE_JSON"
fi

# ─── Case (ii): no file directly under reports/, plans/, summaries/ or handoffs/ anywhere under
# specs/ is zero-length (locks and specs/.orchestration/** runtime files excluded) ─────────────
ii_total=0
ii_empty=0
ii_empty_list=""
while IFS= read -r -d '' f; do
  case "$f" in
    */.orchestration/*) continue ;;
    */.issues.lock|*/.metrics.lock|*/.return-meta.lock|*/.decisions.lock) continue ;;
  esac
  ii_total=$((ii_total + 1))
  if [ ! -s "$f" ]; then
    ii_empty=$((ii_empty + 1))
    ii_empty_list="${ii_empty_list}  $f"$'\n'
  fi
done < <(find "$SPECS_DIR" -type f \
  \( -path '*/reports/*' -o -path '*/plans/*' -o -path '*/summaries/*' -o -path '*/handoffs/*' \) \
  -print0 2>/dev/null)

if [ "$ii_empty" -eq 0 ]; then
  common_test_pass "no zero-length artifact files: $ii_total file(s) checked under reports/, plans/, summaries/, handoffs/ -- none empty"
else
  common_test_fail "no zero-length artifact files: $ii_empty of $ii_total file(s) under reports/, plans/, summaries/, handoffs/ are zero-length" "$ii_empty_list"
fi

# ─── Shared: enumerate active (non-archive, non-vault) task directories, specs/<digits>_* ──────
active_task_dirs() {
  find "$SPECS_DIR" -maxdepth 1 -mindepth 1 -type d -name '[0-9]*_*' 2>/dev/null
}

# ─── Case (iii): every *.json under an active task directory parses ───────────────────────────
iii_total=0
iii_bad=0
iii_bad_list=""
while IFS= read -r d; do
  [ -n "$d" ] || continue
  while IFS= read -r -d '' f; do
    iii_total=$((iii_total + 1))
    if ! jq -e . "$f" >/dev/null 2>&1; then
      iii_bad=$((iii_bad + 1))
      iii_bad_list="${iii_bad_list}  $f"$'\n'
    fi
  done < <(find "$d" -type f -name '*.json' -print0 2>/dev/null)
done < <(active_task_dirs)

if [ "$iii_bad" -eq 0 ]; then
  common_test_pass "*.json parses: all $iii_total file(s) under active task directories parse as valid JSON"
else
  common_test_fail "*.json parses: $iii_bad of $iii_total file(s) under active task directories do not parse" "$iii_bad_list"
fi

# ─── Case (iv): every *.jsonl under an active task directory parses line-wise ─────────────────
iv_total=0
iv_bad=0
iv_bad_list=""
while IFS= read -r d; do
  [ -n "$d" ] || continue
  while IFS= read -r -d '' f; do
    iv_total=$((iv_total + 1))
    # jq, given no top-level array/comma wrapper, natively parses a stream of
    # back-to-back JSON values (one per non-blank line here) in a single invocation --
    # one subprocess per file instead of one per line, confirmed to still reject a
    # malformed middle line (exit 5) and to ignore blank lines (exit 0).
    if ! jq -e . "$f" >/dev/null 2>&1; then
      iv_bad=$((iv_bad + 1))
      iv_bad_list="${iv_bad_list}  $f"$'\n'
    fi
  done < <(find "$d" -type f -name '*.jsonl' -print0 2>/dev/null)
done < <(active_task_dirs)

if [ "$iv_bad" -eq 0 ]; then
  common_test_pass "*.jsonl parses line-wise: all $iv_total file(s) under active task directories parse line-wise"
else
  common_test_fail "*.jsonl parses line-wise: $iv_bad of $iv_total file(s) under active task directories have at least one non-parsing line" "$iv_bad_list"
fi

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

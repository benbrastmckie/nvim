#!/usr/bin/env bash
# test-slice-series.sh - Fixture-driven regression suite covering slice-series.sh,
# commands/slice.md, and (as of the fourth declared subject below) slice-gate-forecast.sh.
# Phase 1 covers the static no-push/no-forge assertion (written and passing before any other
# case, per this task's own Decision record) and every `check` refusal class plus its passing
# path. Phase 2 adds `build` cases and the untouched-HEAD/index/worktree assertion. Phase 3 adds
# `status` cases, the union check, and two further static assertions (repo-agnosticism; no
# dependency on review-stack-prepare.sh). A later addition covers the proposal-time
# greenness-verifiability statement and the per-slice predicted-gate-status forecast (static
# assertions over commands/slice.md). A later addition covers the per-repo
# `landing-mode` subcommand (get/set), the OPTIONAL `landing_mode` document-schema validation in
# `check`, its inertness to `reconcile`, the squash-mode no-stack gate in `build`, and static
# assertions over the mutual-exclusion refusal, STEP 5's open-class refspec, and STEP 6's
# squash-mode landing-push bullet. A later re-authoring (this task) re-synchronizes every static
# assertion over commands/slice.md with the two-workflow rewrite: `--plan`/STEP 4a-4d/the
# prep-task arm/the goal-grain branch/`over_bar_reason`'s UX/`--skip-review` are gone from the
# command text (never from the script's own schema or exit codes, which this suite's unrelated
# behavioral cases still exercise unchanged); the per-landing-line wiring (series-find, the keyed
# landing-mode forms) now lives in STEP 2, not STEP 1; and STEP 4's default drafting grain is
# commit-range (Decision D4), with path-grain `narrow` available only on request.
#
# Follows the deployed-shape sandbox convention established by test-milestone-review-handoff.sh
# / test-review-stack-prepare.sh (deploy-root-guard.sh's default structural check requires the
# script's own directory to end in /.claude or /.opencode). Roots are resolved via
# common_test_repo_root / common_test_ext_root rather than a fixed-depth parent walk, so this
# suite runs correctly from both the source store and the deployed tree.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Bootstrap note: this suite lives under a DIFFERENT extension (git) than the shared
# lib/common.sh it needs (core). Post-deploy, every extension's scripts/tests/ and scripts/lib/
# are flattened into one shared .claude/scripts/ tree; pre-deploy, in a source-store-only
# checkout, it falls back to core's own copy directly.
if [ -f "$SCRIPT_DIR/../lib/common.sh" ]; then
  COMMON_SH="$SCRIPT_DIR/../lib/common.sh"
elif [ -f "$SCRIPT_DIR/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="$SCRIPT_DIR/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-slice-series.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || EXT_ROOT="$REPO_ROOT/agent-system/extensions"
SS="$(common_test_resolve_subject "slice-series.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/slice-series.sh" \
  "$EXT_ROOT/git/scripts/slice-series.sh")" || exit 2
GUARD="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" \
  "$EXT_ROOT/core/scripts/deploy-root-guard.sh")" || exit 2
LIBDIR="$(dirname "$GUARD")/lib"
# CMD -- commands/slice.md, resolved the same deploy-tree-first way as SS/GUARD above, for the
# static assertion over its forge lines and allowed-tools (added alongside the defer
# subcommand's own static re-assertion).
CMD="$(common_test_resolve_subject "commands/slice.md" "deploy-tree-first" \
  "$REPO_ROOT/.claude/commands/slice.md" \
  "$EXT_ROOT/git/commands/slice.md")" || exit 2
# SGF -- scripts/slice-gate-forecast.sh, the fourth declared subject: resolved the same
# deploy-tree-first way as SS/GUARD/CMD above, used only by the STEP 4a plan-commit fixture
# below (which installs it into its own sandbox the same way install_scripts installs SS).
SGF="$(common_test_resolve_subject "slice-gate-forecast.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/slice-gate-forecast.sh" \
  "$EXT_ROOT/git/scripts/slice-gate-forecast.sh")" || exit 2
# SCT -- scripts/slice-ci-tracker.sh, resolved the same deploy-tree-first way, used only by the
# 866 re-cut-in-place fixture's CI-tracker-reports-stale assertion below (installed into its own
# sandbox the same way install_scripts installs SS).
SCT="$(common_test_resolve_subject "slice-ci-tracker.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/slice-ci-tracker.sh" \
  "$EXT_ROOT/git/scripts/slice-ci-tracker.sh")" || exit 2
# RECONCILE_STATE_WRITE/RECONCILE_ROADMAP_INTEGRATION/RECONCILE_GENERATE_TODO/RECONCILE_TASK_LOCK
# -- the four core-extension scripts (never git-extension siblings, unlike SGF/SCT above) the
# `reconcile` subcommand's milestone-closing path calls into: resolved the same deploy-tree-first
# way as GUARD (also a core script) above, used only by install_reconcile_scripts below for the
# reconcile fixtures' own sandbox.
RECONCILE_STATE_WRITE="$(common_test_resolve_subject "state-write.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/state-write.sh" \
  "$EXT_ROOT/core/scripts/state-write.sh")" || exit 2
RECONCILE_ROADMAP_INTEGRATION="$(common_test_resolve_subject "roadmap-integration.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/roadmap-integration.sh" \
  "$EXT_ROOT/core/scripts/roadmap-integration.sh")" || exit 2
RECONCILE_GENERATE_TODO="$(common_test_resolve_subject "generate-todo.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/generate-todo.sh" \
  "$EXT_ROOT/core/scripts/generate-todo.sh")" || exit 2
RECONCILE_TASK_LOCK="$(common_test_resolve_subject "task-lock.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/task-lock.sh" \
  "$EXT_ROOT/core/scripts/task-lock.sh")" || exit 2
common_test_declare_subject "$SS"
common_test_declare_subject "$GUARD"
common_test_declare_subject "$CMD"
common_test_declare_subject "$SGF"
common_test_declare_subject "$SCT"
common_test_declare_subject "$RECONCILE_STATE_WRITE"
common_test_declare_subject "$RECONCILE_ROADMAP_INTEGRATION"
common_test_declare_subject "$RECONCILE_GENERATE_TODO"
common_test_declare_subject "$RECONCILE_TASK_LOCK"

PASSED=0
FAILED=0

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 1
fi

common_test_workdir_init

BRANCH_TARGET="basework"
BRANCH_WORK="featwork"

# install_scripts <repo> -- the deployed-shape copies the script under test needs.
install_scripts() {
  local d="$1"
  mkdir -p "$d/.claude/scripts/lib"
  cp -r "$LIBDIR/." "$d/.claude/scripts/lib/"
  cp "$GUARD" "$d/.claude/scripts/deploy-root-guard.sh"
  cp "$SS" "$d/.claude/scripts/slice-series.sh"
  chmod +x "$d"/.claude/scripts/*.sh
}

# install_sct_script <repo> -- installs slice-ci-tracker.sh alongside an already-install_scripts'd
# sandbox, for the 866 re-cut-in-place fixture's CI-tracker-reports-stale assertion only (every
# other fixture in this file has no need of it).
install_sct_script() {
  local d="$1"
  cp "$SCT" "$d/.claude/scripts/slice-ci-tracker.sh"
  chmod +x "$d/.claude/scripts/slice-ci-tracker.sh"
}

# install_reconcile_scripts <repo> -- installs the four core-extension scripts the `reconcile`
# subcommand's milestone-closing path calls into (state-write.sh, roadmap-integration.sh,
# generate-todo.sh, task-lock.sh), alongside an already-install_scripts'd sandbox, for the
# reconcile fixtures below only (every other fixture in this file has no need of them). Every
# lib/ file these four source (milestone-maturity-lib.sh, status-vocabulary.sh, etc.) is already
# present: install_scripts's own `cp -r "$LIBDIR/."` already copies the whole core lib/
# directory, not a hand-picked subset. generate-todo.sh's own `generate-task-order.sh` call is
# deliberately NOT installed here: it is a non-fatal warning path (`state-write.sh` only warns
# and proceeds when generate-todo.sh itself fails -- see that script's "Warning:
# generate-todo.sh failed" line), confirmed empirically against this exact four-script set
# before this function was written, so adding a fifth script the plan never named would be scope
# creep this fixture does not need: the reconcile fixtures assert against specs/state.json and
# specs/ROADMAP.md, never specs/TODO.md.
install_reconcile_scripts() {
  local d="$1"
  cp "$RECONCILE_STATE_WRITE" "$d/.claude/scripts/state-write.sh"
  cp "$RECONCILE_ROADMAP_INTEGRATION" "$d/.claude/scripts/roadmap-integration.sh"
  cp "$RECONCILE_GENERATE_TODO" "$d/.claude/scripts/generate-todo.sh"
  cp "$RECONCILE_TASK_LOCK" "$d/.claude/scripts/task-lock.sh"
  chmod +x "$d/.claude/scripts/state-write.sh" "$d/.claude/scripts/roadmap-integration.sh" \
    "$d/.claude/scripts/generate-todo.sh" "$d/.claude/scripts/task-lock.sh"
}

# make_repo -- a sandbox on $BRANCH_TARGET with a sibling $BRANCH_WORK carrying one commit that
# adds sliceA/*, sliceB/*, and notland/* paths. Branch names are neither "main" nor "master", so
# a hardcoded assumption of either would fail this fixture rather than pass by accident.
make_repo() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA" "$d/sliceB" "$d/notland"
  echo one >"$d/sliceA/f1.txt"
  echo one >"$d/sliceA/f2.txt"
  echo one >"$d/sliceB/f1.txt"
  echo one >"$d/notland/ignored.txt"
  git -C "$d" add sliceA sliceB notland >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

# base_doc -- the happy-path series document: sliceA and sliceB each under the default bar,
# sliceB depends_on sliceA (a valid, acyclic edge), notland/* excluded via not_landing.
base_doc() {
  cat <<EOF
{
  "series_id": "s1",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": ["notland/*"],
  "slices": [
    {"id": "sliceA", "title": "A", "paths": ["sliceA/*"], "depends_on": [], "over_bar_reason": "", "state": "proposed"},
    {"id": "sliceB", "title": "B", "paths": ["sliceB/*"], "depends_on": ["sliceA"], "over_bar_reason": "", "state": "proposed"}
  ]
}
EOF
}

# make_bind_repo -- the three-way-bind fixture: a sandbox whose TARGET branch ALREADY carries
# sliceA's content (the merged slice -- its content has landed, so the target->work_ref
# difference legitimately excludes every path sliceA declares) and whose work branch adds only
# sliceB's content on top. make_repo above cannot produce this shape: it puts every slice's
# content in the work commit, which is precisely why the bind this fixture reproduces was
# invisible to this suite before. Same branch names and same sliceA/sliceB path layout as
# make_repo, so the two fixtures read alike; the only difference is which commit sliceA's
# content sits in.
make_bind_repo() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  mkdir -p "$d/sliceA"
  echo one >"$d/sliceA/f1.txt"
  git -C "$d" add README.md sliceA >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceB"
  echo one >"$d/sliceB/f1.txt"
  git -C "$d" add sliceB >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

# bind_doc <repo> -- make_bind_repo's series document, in the state the live series was observed
# in: sliceA merged (carrying the ref/commit/request_url a really-merged slice has) and sliceB
# open, depending on it. The caller writes this to the DURABLE path too, because the merged-slice
# glob exemption keys on the durable document rather than on the candidate.
bind_doc() {
  local d="$1"
  cat <<EOF
{
  "series_id": "s1",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "sliceA", "title": "A", "paths": ["sliceA/*"], "depends_on": [], "over_bar_reason": "", "state": "merged", "ref": "refs/heads/slice/s1/sliceA", "commit": "$(git -C "$d" rev-parse "$BRANCH_TARGET")", "request_url": "https://example.invalid/pull/1"},
    {"id": "sliceB", "title": "B", "paths": ["sliceB/*"], "depends_on": ["sliceA"], "over_bar_reason": "", "state": "open", "ref": "refs/heads/slice/s1/sliceB", "request_url": "https://example.invalid/pull/2"}
  ]
}
EOF
}

# install_milestone_fixture <repo> -- seeds <repo>/specs/state.json with one roadmap_milestones
# entry (id "bodytest") carrying a distinctive title, aim, and gate, plus two declared members
# in batches[].task_ids order (501, 502); seeds active_projects with member 501's title only, and
# <repo>/specs/archive/state.json with member 502's title under archived_projects -- so a build
# against this fixture exercises both the active and the archived member-title lookup source in
# one pass. No file here mentions "bodytest", "s1", or any task-number-shaped substring, so a
# content assertion against these strings cannot be satisfied by the stub or by the ids alone.
install_milestone_fixture() {
  local d="$1"
  mkdir -p "$d/specs" "$d/specs/archive"
  cat >"$d/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 501, "title": "Active fixture member handles the active half", "status": "completed"}
  ],
  "roadmap_milestones": [
    {
      "id": "bodytest",
      "title": "Fixture Milestone Title For Body Generation",
      "aim": "Prove the generated request body carries this milestone's own declared aim text.",
      "gate": "The fixture gate text must appear verbatim in the rendered request body.",
      "batches": [
        {"task_ids": [501, 502]}
      ]
    }
  ]
}
EOF
  cat >"$d/specs/archive/state.json" <<'EOF'
{
  "archived_projects": [
    {"project_number": 502, "title": "Archived fixture member handles the archived half"}
  ]
}
EOF
}

# milestone_doc -- base_doc's one-slice shape (the same shape the existing "one-slice build"
# case above uses), with the slice id set to install_milestone_fixture's milestone id so
# ss_write_pr_body_if_absent's milestone lookup resolves it.
milestone_doc() {
  base_doc | jq '
    .slices[0].id = "bodytest"
    | del(.slices[1])
    | .not_landing += ["sliceB/*"]
  '
}

run_ss() {
  local repo="$1"
  shift
  LAST_OUT="$(cd "$repo" && bash .claude/scripts/slice-series.sh "$@" 2>&1)"
  LAST_CODE=$?
}

run_ss_stdin() {
  local repo="$1" doc="$2"
  shift 2
  LAST_OUT="$(cd "$repo" && printf '%s' "$doc" | bash .claude/scripts/slice-series.sh "$@" - 2>&1)"
  LAST_CODE=$?
}

assert_refusal() {
  local label="$1" expected_code="$2" expected_reason="$3"
  if [ "$LAST_CODE" -eq "$expected_code" ] && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-series.sh: ${expected_reason}:"; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "expected exit ${expected_code} with reason ${expected_reason}, got exit ${LAST_CODE}: ${LAST_OUT}"
  fi
}

# =====================================================================
# Static assertion FIRST: no push/checkout/switch/merge/rebase/replay/forge-write (gh pr write-verb/glab mr write-verb) invocation.
# This case must be written and passing before any later case is added (Decision record).
# =====================================================================
forbidden_hits="$(grep -nE '\bgit[[:space:]]+(push|checkout|switch|rebase)\b|\bgit[[:space:]]+merge([[:space:]]|$)|git-replay|\bgh[[:space:]]+(pr[[:space:]]+(create|close|edit|merge|review|comment)|api)\b|\bglab[[:space:]]+mr[[:space:]]+(create|close|edit|update|merge|approve)\b' "$SS" | grep -v '^[0-9]*:#' | grep -v "NEVER CALLS" || true)"
if [ -z "$forbidden_hits" ]; then
  common_test_pass "static check: slice-series.sh contains no push/checkout/switch/merge/rebase/replay/forge-write (gh pr write-verb/glab mr write-verb) invocation"
else
  common_test_fail "static check: found forbidden invocation(s)" "$forbidden_hits"
fi

# =====================================================================
# Usage errors (exit 2)
# =====================================================================
repo="$(make_repo)"
run_ss "$repo"
assert_refusal "no subcommand refuses with usage_error, exit 2" 2 usage_error
rm -rf "$repo"

repo="$(make_repo)"
run_ss "$repo" bogus
assert_refusal "an unknown subcommand refuses with usage_error, exit 2" 2 usage_error
rm -rf "$repo"

repo="$(make_repo)"
run_ss "$repo" check
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "check with no document argument exits 2 (usage) rather than defaulting"
else
  common_test_fail "check with no document argument" "expected exit 2, got ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# =====================================================================
# document_unreadable / document_invalid
# =====================================================================
repo="$(make_repo)"
run_ss "$repo" check /no/such/document.json
assert_refusal "check on a missing document path refuses with document_unreadable, exit 11" 11 document_unreadable
rm -rf "$repo"

repo="$(make_repo)"
run_ss_stdin "$repo" 'not json at all' check
assert_refusal "check on malformed JSON refuses with document_invalid, exit 10" 10 document_invalid
rm -rf "$repo"

repo="$(make_repo)"
run_ss_stdin "$repo" '{"series_id":"s1"}' check
assert_refusal "check on a document missing required keys refuses with document_invalid, exit 10" 10 document_invalid
rm -rf "$repo"

# =====================================================================
# target_unresolvable / work_ref_unresolvable
# =====================================================================
repo="$(make_repo)"
doc="$(base_doc | jq '.target.branch = "no-such-branch-anywhere"')"
run_ss_stdin "$repo" "$doc" check
assert_refusal "an unresolvable target refuses with target_unresolvable, exit 20" 20 target_unresolvable
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc | jq '.work_ref.name = "no-such-ref-anywhere"')"
run_ss_stdin "$repo" "$doc" check
assert_refusal "an unresolvable work_ref refuses with work_ref_unresolvable, exit 21" 21 work_ref_unresolvable
rm -rf "$repo"

# =====================================================================
# target_not_ancestor
# =====================================================================
repo="$(make_repo)"
git -C "$repo" checkout -q -b "diverged" "$BRANCH_TARGET"
echo diverged >"$repo/diverge.txt"
git -C "$repo" add diverge.txt >/dev/null 2>&1
git -C "$repo" commit -q -m diverge >/dev/null 2>&1
git -C "$repo" checkout -q "$BRANCH_TARGET"
doc="$(base_doc | jq '.target.branch = "diverged"')"
run_ss_stdin "$repo" "$doc" check
assert_refusal "a target that is not an ancestor of work_ref refuses with target_not_ancestor, exit 22" 22 target_not_ancestor
rm -rf "$repo"

# =====================================================================
# path_unassigned
# =====================================================================
repo="$(make_repo)"
doc="$(base_doc | jq 'del(.slices[1])')" # drop sliceB; its paths become unassigned
run_ss_stdin "$repo" "$doc" check
assert_refusal "a difference path assigned to no slice and not matched by not_landing refuses with path_unassigned, exit 23" 23 path_unassigned
rm -rf "$repo"

# =====================================================================
# path_in_two_slices
# =====================================================================
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].paths = ["sliceA/*"]')" # sliceB now also claims sliceA's paths
run_ss_stdin "$repo" "$doc" check
assert_refusal "a difference path matching two slices' paths refuses with path_in_two_slices, exit 24" 24 path_in_two_slices
rm -rf "$repo"

# =====================================================================
# glob_empty
# =====================================================================
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[0].paths = ["sliceA/*", "nowhere/*"]')"
run_ss_stdin "$repo" "$doc" check
assert_refusal "a declared glob matching zero difference paths refuses with glob_empty, exit 25" 25 glob_empty
rm -rf "$repo"

# =====================================================================
# Merged-slice exemption from glob_empty (25) -- the narrow contrast with the case directly
# above. Identical fixture, identical candidate (sliceA declaring a "nowhere/*" glob matching
# zero difference paths), differing in one thing only: a DURABLE series document records sliceA
# as merged. A merged slice's content has already landed on the target, so the target->work_ref
# difference excludes the paths it declares and zero matches is the accurate reading of an
# accurate declaration, not a misdeclaration to repair.
#
# The CANDIDATE here still declares sliceA "proposed" (base_doc's default), so a pass is
# attributable to the durable document alone. That asymmetry is the point, not an oversight:
# ss_check_locked_slice_paths compares a candidate's locked slices against the durable document
# on paths and old_path_claims only -- never state -- so a candidate-keyed exemption would be
# silently erasable by a re-draft that agrees on every path while resetting state to proposed.
# =====================================================================
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[0].paths = ["sliceA/*", "nowhere/*"]')"
mkdir -p "$repo/specs/.orchestration/slices"
printf '%s' "$doc" | jq '.slices[0].state = "merged"' >"$repo/specs/.orchestration/slices/s1.json"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q 'merged_slice_glob_exempt=nowhere/\*'; then
  common_test_pass "a zero-hit glob of a slice the durable document records as merged is exempt from glob_empty and disclosed, exit 0"
else
  common_test_fail "merged-slice glob_empty exemption" "expected exit 0 with a merged_slice_glob_exempt= line for nowhere/*, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# The exemption fails CLOSED: a candidate that merely CLAIMS merged, with no durable document to
# corroborate it, is exempt from nothing. An untracked series has no legitimately merged slice.
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[0].paths = ["sliceA/*", "nowhere/*"] | .slices[0].state = "merged"')"
run_ss_stdin "$repo" "$doc" check
assert_refusal "a candidate declaring state merged with no durable document to corroborate it still refuses with glob_empty, exit 25" 25 glob_empty
rm -rf "$repo"

# =====================================================================
# Directory-shaped declared entry (a trailing "/"). Before the normalization in
# _ss_path_matches_glob, "sliceA/" was a literal pattern no git-diff path could satisfy -- none
# ends in a slash -- so a slice declaring one refused with glob_empty (25) while every path it
# plainly meant to claim fell through to path_unassigned (23), and a not_landing entry declaring
# one silently held nothing back. All three cases below fail without that normalization.
# =====================================================================
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[0].paths = ["sliceA/"]')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q 'assigned=3 unassigned=0'; then
  common_test_pass "a slice's directory-shaped path entry claims every path beneath it, exit 0"
else
  common_test_fail "a slice's directory-shaped path entry claims every path beneath it, exit 0" "expected exit 0 with assigned=3 unassigned=0, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc | jq '.not_landing = ["notland/"]')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q 'not_landing=1'; then
  common_test_pass "a directory-shaped not_landing entry holds back the paths beneath it, exit 0"
else
  common_test_fail "a directory-shaped not_landing entry holds back the paths beneath it, exit 0" "expected exit 0 with not_landing=1, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# One slice declaring BOTH a directory entry and an explicit member path beneath it is a
# redundant declaration within ONE slice, never a two-slice collision. Check 24's slice_hits
# counted matching PATTERNS rather than distinct slice ids, so this shape refused with
# path_in_two_slices (24) naming a single slice -- a false refusal the directory normalization
# above would otherwise have made routine.
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[0].paths = ["sliceA/", "sliceA/f1.txt"]')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q 'in_two_slices=0'; then
  common_test_pass "one slice declaring a directory entry beside an explicit member path beneath it does not refuse path_in_two_slices, exit 0"
else
  common_test_fail "one slice declaring a directory entry beside an explicit member path beneath it does not refuse path_in_two_slices, exit 0" "expected exit 0 with in_two_slices=0, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# =====================================================================
# unclaimed_deletion_or_rename (exit 36) -- the K4 sighting's own fix. make_repo's own fixture
# only ever ADDS files between target and work branches, so these three new helpers each put a
# target-branch-only path in the BASE commit, then delete, rename, or (for the standing case)
# archive it on the work branch -- the shape the existing fixtures never exercise.
# =====================================================================

# make_repo_with_deletion -- same shape as make_repo, plus a target-branch-only file
# ("orphan/old.txt") that the work branch DELETES and that no slice's paths and no
# not_landing glob claims -- the K4 regression shape itself: an unclaimed deletion that
# ss_check_assignment_and_globs's own --name-only enumeration is status-blind to.
make_repo_with_deletion() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  mkdir -p "$d/orphan"
  echo gone >"$d/orphan/old.txt"
  git -C "$d" add README.md orphan >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA" "$d/sliceB" "$d/notland"
  echo one >"$d/sliceA/f1.txt"
  echo one >"$d/sliceA/f2.txt"
  echo one >"$d/sliceB/f1.txt"
  echo one >"$d/notland/ignored.txt"
  git -C "$d" rm -q orphan/old.txt >/dev/null 2>&1
  git -C "$d" add sliceA sliceB notland >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

# make_repo_with_specs_deletion -- same shape, but the target-branch-only file lives under
# specs/ (a task directory being archived) instead of orphan/ -- the standing-exemption case.
make_repo_with_specs_deletion() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  mkdir -p "$d/specs/716_x"
  echo plan >"$d/specs/716_x/plan.md"
  git -C "$d" add README.md specs >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA" "$d/sliceB" "$d/notland"
  echo one >"$d/sliceA/f1.txt"
  echo one >"$d/sliceA/f2.txt"
  echo one >"$d/sliceB/f1.txt"
  echo one >"$d/notland/ignored.txt"
  git -C "$d" rm -q specs/716_x/plan.md >/dev/null 2>&1
  git -C "$d" add sliceA sliceB notland >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

# make_repo_with_rename -- same shape, but the target-branch-only file is RENAMED (git mv, no
# content change, so similarity detection is unambiguous) into sliceA/ on the work branch --
# sliceA's own glob claims the NEW location, but nothing claims the OLD one.
make_repo_with_rename() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  mkdir -p "$d/orphan"
  echo content >"$d/orphan/old.txt"
  git -C "$d" add README.md orphan >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA" "$d/sliceB" "$d/notland"
  echo one >"$d/sliceA/f1.txt"
  echo one >"$d/sliceA/f2.txt"
  echo one >"$d/sliceB/f1.txt"
  echo one >"$d/notland/ignored.txt"
  git -C "$d" mv orphan/old.txt sliceA/renamed.txt
  git -C "$d" add sliceA sliceB notland >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

# K4 regression case itself: an unclaimed deletion, covered by no slice's paths and no
# not_landing glob at all, must not pass silently -- it refuses 36 naming the path and its
# status letter. (Measured directly against the pre-fix script during implementation: this
# exact fixture refused 23 path_unassigned there, not a silent pass -- see the
# not_landing-independence case immediately below for the fixture that DOES reproduce K4's own
# silent-OK symptom, which required the deletion to be pre-absorbed into not_landing exactly as
# commands/slice.md's STEP 4 defect-detector fold does today.)
repo="$(make_repo_with_deletion)"
doc="$(base_doc)"
run_ss_stdin "$repo" "$doc" check
assert_refusal "an unclaimed deletion no slice or not_landing glob covers refuses with unclaimed_deletion_or_rename, exit 36" 36 unclaimed_deletion_or_rename
rm -rf "$repo"

# not_landing-independence case -- this is K4's own silent-pass reproduction: the SAME deletion,
# now explicitly covered by a document not_landing glob (standing in for commands/slice.md's
# STEP 4 fold that pre-absorbs every uncovered diff path into not_landing before check ever
# runs). Measured directly: against the pre-fix script, this fixture exits 0 with OK -- the
# silent pass this task exists to close. Against the fixed script it must still refuse 36: a
# not_landing glob is not exempt from this check (Decision D3), unlike the standing specs/** set.
repo="$(make_repo_with_deletion)"
doc="$(base_doc | jq '.not_landing += ["orphan/*"]')"
run_ss_stdin "$repo" "$doc" check
assert_refusal "the same deletion, covered by a document not_landing glob, still refuses with unclaimed_deletion_or_rename, exit 36 (K4's own silent-pass reproduction)" 36 unclaimed_deletion_or_rename
rm -rf "$repo"

# Standing-exemption case: a deleted specs/** path is exempt from this check (Decision D3) --
# task-directory archival is routine and intended, with no correct remedy available (declaring
# it in a slice's own paths would force task artifacts into a reviewable slice).
repo="$(make_repo_with_specs_deletion)"
doc="$(base_doc)"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^OK$'; then
  common_test_pass "a deleted specs/** path is exempt from the unclaimed-deletion check (standing holdback, Decision D3), exit 0"
else
  common_test_fail "specs/** deletion standing-exemption case" "expected exit 0 with OK, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# Rename case: the OLD half of a rename, claimed by no slice, refuses 36 naming the OLD path --
# even though the NEW half (sliceA/renamed.txt) is claimed by sliceA's own glob.
repo="$(make_repo_with_rename)"
doc="$(base_doc)"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 36 ] \
  && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-series.sh: unclaimed_deletion_or_rename:" \
  && printf '%s' "$LAST_OUT" | grep -q "orphan/old.txt"; then
  common_test_pass "a rename whose OLD half no slice claims refuses unclaimed_deletion_or_rename naming the OLD path, even though the NEW half is claimed"
else
  common_test_fail "rename OLD-half-unclaimed case" "expected exit 36 naming orphan/old.txt, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# =====================================================================
# old_path_claims (Decision D1/D2) -- the schema field this fix adds. Regression (a)/(b)/(c)
# below reuse the same make_repo_with_rename fixture as the case immediately above; (d) and (e)
# live beside ss_check_locked_slice_paths's and the build step's own test groups further down,
# where their own fixtures and helpers are already in scope.
# =====================================================================

# (a) a slice declaring the NEW name in paths and the OLD name in old_path_claims passes check
# at exit 0 -- where the SAME candidate without the field refuses unclaimed_deletion_or_rename
# (36), exactly the case immediately above.
repo="$(make_repo_with_rename)"
doc="$(base_doc | jq '.slices[0].old_path_claims = ["orphan/old.txt"]')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^OK$'; then
  common_test_pass "old_path_claims (a): a slice claiming a rename's OLD path via old_path_claims passes check at exit 0"
else
  common_test_fail "old_path_claims (a)" "expected exit 0 with OK, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# (b) that same old_path_claims entry matches ZERO paths of the rename-aware --name-only
# difference ss_check_assignment_and_globs enumerates (a rename's OLD half never appears there
# -- only its NEW half does), and must NOT trigger glob_empty (25): being invisible to that one
# check is old_path_claims's entire purpose (Decision D2), not an omission.
repo="$(make_repo_with_rename)"
doc="$(base_doc | jq '.slices[0].old_path_claims = ["orphan/old.txt"]')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -ne 25 ]; then
  common_test_pass "old_path_claims (b): an old_path_claims entry matching zero paths of the --name-only difference never triggers glob_empty (25)"
else
  common_test_fail "old_path_claims (b)" "exit 25 glob_empty must never fire for an old_path_claims entry, got: ${LAST_OUT}"
fi
rm -rf "$repo"

# (c) a document with no old_path_claims key at all behaves exactly as before the field
# existed -- the suite's own ordinary happy-path fixture/document and its exact expected counts
# line, reproduced verbatim, confirming the new `// []` defaults introduce no behavioral change.
repo="$(make_repo)"
doc="$(base_doc)"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^OK$' \
  && printf '%s' "$LAST_OUT" | grep -q '^assigned=3 unassigned=0 in_two_slices=0 not_landing=1$'; then
  common_test_pass "old_path_claims (c): a document with no old_path_claims key at all behaves exactly as before the field existed"
else
  common_test_fail "old_path_claims (c)" "expected exit 0, OK, assigned=3 unassigned=0 in_two_slices=0 not_landing=1, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc | jq '.not_landing = ["notland/*", "nowhere/*"]')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^OK$' \
  && printf '%s' "$LAST_OUT" | grep -qF 'not_landing_degraded=nowhere/* (no matching difference path; zero matches treated as a no-op)'; then
  common_test_pass "a not_landing glob matching zero difference paths degrades to a reported no-op, exit 0, under check"
else
  common_test_fail "not_landing zero-hit degrade case" "expected exit 0, OK, and a not_landing_degraded= note, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# The degrade also fires under `build`, not only `check` -- the shared-validation claim
# (ss_cmd_build routes through the same ss_check_assignment_and_globs / ss_print_degraded_notes
# pair) is tested rather than assumed.
repo="$(make_repo)"
doc="$(base_doc | jq '.not_landing = ["notland/*", "nowhere/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -qF 'not_landing_degraded=nowhere/* (no matching difference path; zero matches treated as a no-op)'; then
  common_test_pass "a not_landing glob matching zero difference paths degrades to a reported no-op under build too"
else
  common_test_fail "not_landing zero-hit degrade case under build" "expected exit 0 and a not_landing_degraded= note, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# make_repo_gitignored -- same shape as make_repo, but the base (common-ancestor) commit also
# carries a .gitignore ignoring "ignoredglob/". Placed in the BASE commit (not a later one on
# either branch) so it never appears in the target->work_ref difference itself -- the case below
# exercises only the NOTE's classification, never an extra diff path.
make_repo_gitignored() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  printf '/ignoredglob/\n' >"$d/.gitignore"
  git -C "$d" add README.md .gitignore >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA" "$d/sliceB" "$d/notland"
  echo one >"$d/sliceA/f1.txt"
  echo one >"$d/sliceA/f2.txt"
  echo one >"$d/sliceB/f1.txt"
  echo one >"$d/notland/ignored.txt"
  git -C "$d" add sliceA sliceB notland >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

# The degrade's reason is "gitignored" (rather than "no matching difference path") when the
# zero-hit not_landing pattern names a path this repository's own .gitignore actually ignores --
# the case exercising specs-ignore-lib.sh's classification branch (never its decision to
# degrade, which is unconditional for not_landing-kind globs).
repo="$(make_repo_gitignored)"
doc="$(base_doc | jq '.not_landing += ["ignoredglob/*"]')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -qF 'not_landing_degraded=ignoredglob/* (gitignored; zero matches treated as a no-op)'; then
  common_test_pass "a zero-hit not_landing glob naming a gitignored path degrades with reason=gitignored"
else
  common_test_fail "gitignored-reason degrade case" "expected exit 0 and a 'gitignored' not_landing_degraded= note, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# =====================================================================
# depends_on_unknown / depends_on_cycle
# =====================================================================
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = ["no-such-slice"]')"
run_ss_stdin "$repo" "$doc" check
assert_refusal "depends_on naming an undeclared slice refuses with depends_on_unknown, exit 26" 26 depends_on_unknown
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc | jq '.slices[0].depends_on = ["sliceB"]')" # sliceA<->sliceB cycle
run_ss_stdin "$repo" "$doc" check
assert_refusal "a depends_on cycle refuses with depends_on_cycle, exit 27" 27 depends_on_cycle
rm -rf "$repo"

# =====================================================================
# over_bar_no_reason is now advisory (exit 28 retained, emitted by nothing) / accepted reasons
# =====================================================================
repo="$(make_repo)"
# push sliceA and sliceB over a tiny bar with no reason -- advisory, not a refusal.
doc="$(base_doc | jq '.bar.lines = 0 | .bar.files = 0')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^OK$' \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceA .*over=yes reason=-$'; then
  common_test_pass "a slice over the bar with no over_bar_reason is advisory: exit 0, OK, and an over=yes reason=- SLICE line"
else
  common_test_fail "advisory over-bar-no-reason case" "expected exit 0, OK, and a 'SLICE sliceA ... over=yes reason=-' line, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc | jq '.bar.lines = 0 | .bar.files = 0 | .slices[0].over_bar_reason = "single_file" | .slices[1].over_bar_reason = "single_file"')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^OK$'; then
  common_test_pass "a slice over the bar with an accepted over_bar_reason (single_file) is not refused"
else
  common_test_fail "accepted over_bar_reason case" "expected exit 0 with OK, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# build also proceeds (not just check) for a document whose over-bar slice declares no reason --
# there is no longer a build-everything-else-anyway gap. Inlined field reads here (rather than
# the doc_field helper) because that helper is defined later in this file, after Phase 2's build
# cases.
repo="$(make_repo)"
doc="$(base_doc | jq '.bar.lines = 0 | .bar.files = 0')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
sliceA_state="$(jq -r '.slices[] | select(.id == "sliceA") | .state // ""' "$repo/candidate.json")"
sliceB_state="$(jq -r '.slices[] | select(.id == "sliceB") | .state // ""' "$repo/candidate.json")"
if [ "$LAST_CODE" -eq 0 ] && [ "$sliceA_state" = "built" ] && [ "$sliceB_state" = "built" ]; then
  common_test_pass "build completes (not only check) for a document whose over-bar slice declares no over_bar_reason"
else
  common_test_fail "build with advisory over-bar-no-reason" "expected exit 0 with both slices built, got exit ${LAST_CODE} sliceA=${sliceA_state} sliceB=${sliceB_state}: ${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc | jq '.bar.lines = 0 | .bar.files = 0 | .slices[0].over_bar_reason = "generated_tree" | .slices[1].over_bar_reason = "generated_tree"')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ]; then
  common_test_pass "a slice over the bar with the other accepted over_bar_reason (generated_tree) is not refused"
else
  common_test_fail "accepted over_bar_reason (generated_tree) case" "expected exit 0, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc | jq '.bar.lines = 0 | .bar.files = 0 | .slices[0].over_bar_reason = "because i said so" | .slices[1].over_bar_reason = "single_file"')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^OK$' \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceA .*over=yes reason=because i said so$'; then
  common_test_pass "an over_bar_reason outside the two accepted values is advisory too: carried through verbatim on the SLICE line, refusing nothing"
else
  common_test_fail "unrecognized over_bar_reason case" "expected exit 0, OK, and a 'SLICE sliceA ... over=yes reason=because i said so' line, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# =====================================================================
# Passing path: counts, via a file argument (not stdin) and via '-' stdin
# =====================================================================
repo="$(make_repo)"
doc="$(base_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^OK$' \
  && printf '%s' "$LAST_OUT" | grep -q '^diff_total=4$' \
  && printf '%s' "$LAST_OUT" | grep -q '^assigned=3 unassigned=0 in_two_slices=0 not_landing=1$' \
  && printf '%s' "$LAST_OUT" | grep -qF 'not_landing_standing=specs/** hits=0 (standing exclusion; task artifacts never land in a slice)' \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceA files=2 lines=2 ' \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceB files=1 lines=1 '; then
  common_test_pass "check on a valid candidate-document PATH prints the counts prompt 2 needs, plus the standing line with hits=0 (no specs/ paths present)"
else
  common_test_fail "valid candidate-document path case" "$LAST_OUT"
fi
rm -rf "$repo"

# =====================================================================
# Standing specs/** holdback: a specs/ difference path claimed by no slice and declared in no
# not_landing entry is held back (not_landing++, standing hits++), never refused; a slice's own
# claim on such a path still wins over the standing set. The pre-existing path_unassigned case
# above already pins that a non-specs/ unassigned path still refuses with exit 23 unchanged --
# the standing set is specs/**-scoped only, so it is not re-asserted here.
# =====================================================================

# make_repo_with_specs -- same shape as make_repo, plus one specs/ path in the work commit (no
# slice declares it, no not_landing entry declares it), so the standing holdback is exercised
# without touching the shared make_repo fixture or its own pinned happy-path counts.
make_repo_with_specs() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA" "$d/sliceB" "$d/notland" "$d/specs/716_x"
  echo one >"$d/sliceA/f1.txt"
  echo one >"$d/sliceA/f2.txt"
  echo one >"$d/sliceB/f1.txt"
  echo one >"$d/notland/ignored.txt"
  echo one >"$d/specs/716_x/plan.md"
  git -C "$d" add sliceA sliceB notland specs >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

repo="$(make_repo_with_specs)"
doc="$(base_doc)"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^OK$' \
  && printf '%s' "$LAST_OUT" | grep -q '^assigned=3 unassigned=0 in_two_slices=0 not_landing=2$' \
  && printf '%s' "$LAST_OUT" | grep -qF 'not_landing_standing=specs/** hits=1 (standing exclusion; task artifacts never land in a slice)'; then
  common_test_pass "a specs/ difference path claimed by no slice and declared in no not_landing entry is held back by the standing set, exit 0, not refused"
else
  common_test_fail "standing specs/** holdback case" "expected exit 0, not_landing=2, and standing hits=1, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo_with_specs)"
doc="$(base_doc | jq '.slices[0].paths += ["specs/**"]')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^OK$' \
  && printf '%s' "$LAST_OUT" | grep -q '^assigned=4 unassigned=0 in_two_slices=0 not_landing=1$' \
  && printf '%s' "$LAST_OUT" | grep -qF 'not_landing_standing=specs/** hits=0 (standing exclusion; task artifacts never land in a slice)'; then
  common_test_pass "a slice whose own paths claims a specs/ path wins over the standing holdback: assigned, standing hits=0"
else
  common_test_fail "slice-claims-specs/ precedence case" "expected exit 0, assigned=4, and standing hits=0, got exit ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc)"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^OK$'; then
  common_test_pass "check on a valid candidate document read from stdin ('-') succeeds and writes nothing durable"
else
  common_test_fail "valid candidate-document stdin case" "$LAST_OUT"
fi
if [ ! -e "$repo/specs/.orchestration/slices" ]; then
  common_test_pass "a validation-only check run writes no durable series state"
else
  common_test_fail "validation-only check run wrote durable state" "specs/.orchestration/slices exists"
fi
rm -rf "$repo"

# =====================================================================
# Phase 2: build -- private index, overlay, write-tree, commit-tree, compare-and-swap.
# =====================================================================

# snapshot_repo <repo> -- captures HEAD, the shared index's tracked content, and the unstaged
# diff over tracked files, so a post-build assertion can prove none of the three is disturbed.
# `build` deliberately creates new, not-yet-existing files (the series document it updates in
# place, a slice's pull-request body) -- that is its entire job, and naming those as a "working
# tree" violation would contradict the record's own Phase 2 task list. What "untouched" means
# here is the pre-existing TRACKED state: HEAD does not move, nothing new is staged
# (`ls-files -s` over the shared index is byte-identical), and no already-tracked file's content
# changes (`git diff` over tracked paths, unstaged, stays empty both before and after).
snapshot_repo() {
  local repo="$1"
  SNAP_HEAD="$(git -C "$repo" rev-parse HEAD)"
  SNAP_IDX="$(git -C "$repo" ls-files -s | md5sum)"
  SNAP_DIFF="$(git -C "$repo" diff)"
}

assert_untouched() {
  local repo="$1" label="$2"
  local head_after idx_after diff_after
  head_after="$(git -C "$repo" rev-parse HEAD)"
  idx_after="$(git -C "$repo" ls-files -s | md5sum)"
  diff_after="$(git -C "$repo" diff)"
  if [ "$head_after" = "$SNAP_HEAD" ] && [ "$idx_after" = "$SNAP_IDX" ] && [ "$diff_after" = "$SNAP_DIFF" ]; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "HEAD before=${SNAP_HEAD} after=${head_after}; index match=$([ "$idx_after" = "$SNAP_IDX" ] && echo yes || echo no); tracked-diff before=[${SNAP_DIFF}] after=[${diff_after}]"
  fi
}

doc_field() {
  local path="$1" id="$2" field="$3"
  jq -r --arg id "$id" --arg f "$field" '.slices[] | select(.id == $id) | .[$f] // ""' "$path"
}

# status_field is defined here (ahead of Phase 3's own section below, where it is used most)
# because a resolvable-linear-chain and a genuine-diamond build case, both earlier in this
# file, also assert on a `status` line's fields.
status_field() {
  local out="$1" id="$2" field="$3"
  printf '%s\n' "$out" | grep "^STATUS ${id} " | grep -oE "${field}=[^ ]*" | cut -d= -f2-
}

# -----------------------------------------------------------------------
# one-slice build (sliceB routed to not_landing so only sliceA is declared)
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
snapshot_repo "$repo"
run_ss "$repo" build candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceA built commit=' \
  && [ "$(doc_field "$repo/candidate.json" sliceA state)" = "built" ] \
  && [ -n "$(doc_field "$repo/candidate.json" sliceA commit)" ] \
  && [ -f "$repo/specs/.orchestration/slices/s1/sliceA.md" ]; then
  common_test_pass "a one-slice build: sliceA built, ref/body recorded, series document updated in place"
else
  common_test_fail "one-slice build" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
assert_untouched "$repo" "one-slice build leaves HEAD, the shared index, and the working tree unchanged"
rm -rf "$repo"

# -----------------------------------------------------------------------
# End-to-end three-way-bind regression: a series whose merged slice is depended on by a
# still-open one. Before the merged-slice exemption, no configuration of this series could be
# validated at all -- keeping the merged slice declared refused glob_empty (25), because its
# content had already landed and its globs matched zero paths of the difference; dropping it
# refused depends_on_unknown (26), because ss_check_depends_on resolves depends_on targets
# against the candidate's own slices[] only; and editing the open slice's depends_on to drop the
# dangling id refused locked_slice_paths (29), because D9 makes depends_on immutable for a
# pushed/open slice. The open slice could therefore never be rebuilt, re-pushed, or re-opened.
#
# BOTH halves are asserted, and the build half is not optional: a remedy keyed on
# ss_check_depends_on instead of this one passes `check` here while leaving `build` in a silent
# exit-0 `waiting` stall, which this case is what distinguishes.
# -----------------------------------------------------------------------
repo="$(make_bind_repo)"
mkdir -p "$repo/specs/.orchestration/slices"
bind_doc "$repo" >"$repo/specs/.orchestration/slices/s1.json"
run_ss "$repo" check specs/.orchestration/slices/s1.json
bind_check_code="$LAST_CODE"
bind_check_out="$LAST_OUT"
cp "$repo/specs/.orchestration/slices/s1.json" "$repo/candidate.json"
run_ss "$repo" build candidate.json
if [ "$bind_check_code" -eq 0 ] \
  && printf '%s' "$bind_check_out" | grep -q 'merged_slice_glob_exempt=sliceA/\*' \
  && [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceA already merged; skipped' \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceB built commit=' \
  && ! printf '%s' "$LAST_OUT" | grep -q 'SLICE sliceB waiting'; then
  common_test_pass "a series whose merged slice is depended on by a still-open one validates and rebuilds the open slice: check exits 0, build reports it built rather than waiting"
else
  common_test_fail "three-way-bind end-to-end regression" "check exit=${bind_check_code} out=${bind_check_out} || build exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# independent two-slice build (no depends_on edge between sliceA and sliceB)
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$doc" >"$repo/candidate.json"
target_tip="$(git -C "$repo" rev-parse "$BRANCH_TARGET")"
snapshot_repo "$repo"
run_ss "$repo" build candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(doc_field "$repo/candidate.json" sliceA state)" = "built" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceB state)" = "built" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceA base_commit)" = "$target_tip" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceB base_commit)" = "$target_tip" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceA base_slice)" = "" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceB base_slice)" = "" ]; then
  common_test_pass "an independent two-slice build: both slices built on the target's tip, base_slice empty"
else
  common_test_fail "independent two-slice build" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
assert_untouched "$repo" "independent two-slice build leaves HEAD, the shared index, and the working tree unchanged"
rm -rf "$repo"

# -----------------------------------------------------------------------
# build refuses every slice check refuses, via the same validation functions (no duplicated
# reimplementation) -- one representative refusal class is enough to pin the routing, since
# Phase 1's own cases already pin every refusal class's reason/exit code for `check` itself.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[0].depends_on = ["sliceB"]')" # sliceA<->sliceB cycle
run_ss_stdin "$repo" "$doc" build
assert_refusal "build refuses a depends_on cycle exactly as check does, exit 27" 27 depends_on_cycle
rm -rf "$repo"

# -----------------------------------------------------------------------
# a dependent slice built on its one unmerged dependency's commit
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc)" # sliceB depends_on sliceA, both proposed
printf '%s' "$doc" >"$repo/candidate.json"
snapshot_repo "$repo"
run_ss "$repo" build candidate.json
sliceA_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
sliceB_base="$(doc_field "$repo/candidate.json" sliceB base_commit)"
sliceB_base_slice="$(doc_field "$repo/candidate.json" sliceB base_slice)"
if [ "$LAST_CODE" -eq 0 ] \
  && [ -n "$sliceA_commit" ] \
  && [ "$sliceB_base" = "$sliceA_commit" ] \
  && [ "$sliceB_base_slice" = "sliceA" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceB state)" = "built" ] \
  && git -C "$repo" cat-file -e "${sliceA_commit}:sliceA/f1.txt" 2>/dev/null; then
  common_test_pass "a dependent slice is built on its one unmerged dependency's freshly built commit, recorded as base_slice"
else
  common_test_fail "dependent slice build" "exit=${LAST_CODE} sliceA_commit=${sliceA_commit} sliceB_base=${sliceB_base} out=${LAST_OUT}"
fi
assert_untouched "$repo" "dependent two-slice build leaves HEAD, the shared index, and the working tree unchanged"
rm -rf "$repo"

# -----------------------------------------------------------------------
# a genuine diamond: two unmerged dependencies with no single commit among them that is an
# ancestor of the other refuses with a distinct, named ambiguous-base outcome -- never built.
# -----------------------------------------------------------------------
make_repo3() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA" "$d/sliceB" "$d/sliceC"
  echo one >"$d/sliceA/f1.txt"
  echo one >"$d/sliceB/f1.txt"
  echo one >"$d/sliceC/f1.txt"
  git -C "$d" add sliceA sliceB sliceC >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

three_slice_doc() {
  cat <<EOF
{
  "series_id": "s1",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "sliceA", "title": "A", "paths": ["sliceA/*"], "depends_on": [], "over_bar_reason": "", "state": "proposed"},
    {"id": "sliceB", "title": "B", "paths": ["sliceB/*"], "depends_on": [], "over_bar_reason": "", "state": "proposed"},
    {"id": "sliceC", "title": "C", "paths": ["sliceC/*"], "depends_on": ["sliceA", "sliceB"], "over_bar_reason": "", "state": "proposed"}
  ]
}
EOF
}

repo="$(make_repo3)"
doc="$(three_slice_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
snapshot_repo "$repo"
run_ss "$repo" build candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceC blocked ambiguous_base=sliceA,sliceB$' \
  && [ "$(doc_field "$repo/candidate.json" sliceC state)" = "proposed" ] \
  && [ -z "$(doc_field "$repo/candidate.json" sliceC commit)" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceA state)" = "built" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceB state)" = "built" ]; then
  common_test_pass "a genuine diamond (two unmerged dependencies, neither an ancestor of the other) is reported blocked with a distinct ambiguous_base, and not built"
else
  common_test_fail "genuine-diamond ambiguous-base case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
run_ss "$repo" status candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ "$(status_field "$LAST_OUT" sliceC base_state)" = "ambiguous" ]; then
  common_test_pass "status reports base_state=ambiguous for the genuine-diamond slice"
else
  common_test_fail "status base_state=ambiguous for the diamond slice" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
assert_untouched "$repo" "the genuine-diamond build leaves HEAD, the shared index, and the working tree unchanged"
rm -rf "$repo"

# -----------------------------------------------------------------------
# a resolvable linear chain: a <- b, and c depends on both a and b. b's commit already contains
# a's, so b is the unambiguous base and c builds onto it -- this is NOT a diamond even though c
# declares two unmerged dependencies.
# -----------------------------------------------------------------------
make_repo4() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA" "$d/sliceB" "$d/sliceC"
  echo one >"$d/sliceA/f1.txt"
  echo one >"$d/sliceB/f1.txt"
  echo one >"$d/sliceC/f1.txt"
  git -C "$d" add sliceA sliceB sliceC >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

chain_doc() {
  cat <<EOF
{
  "series_id": "s1",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "sliceA", "title": "A", "paths": ["sliceA/*"], "depends_on": [], "over_bar_reason": "", "state": "proposed"},
    {"id": "sliceB", "title": "B", "paths": ["sliceB/*"], "depends_on": ["sliceA"], "over_bar_reason": "", "state": "proposed"},
    {"id": "sliceC", "title": "C", "paths": ["sliceC/*"], "depends_on": ["sliceA", "sliceB"], "over_bar_reason": "", "state": "proposed"}
  ]
}
EOF
}

repo="$(make_repo4)"
doc="$(chain_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
snapshot_repo "$repo"
run_ss "$repo" build candidate.json
sliceB_commit="$(doc_field "$repo/candidate.json" sliceB commit)"
sliceC_base="$(doc_field "$repo/candidate.json" sliceC base_commit)"
sliceC_base_slice="$(doc_field "$repo/candidate.json" sliceC base_slice)"
sliceC_commit="$(doc_field "$repo/candidate.json" sliceC commit)"
if [ "$LAST_CODE" -eq 0 ] \
  && [ -n "$sliceB_commit" ] \
  && [ "$sliceC_base" = "$sliceB_commit" ] \
  && [ "$sliceC_base_slice" = "sliceB" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceC state)" = "built" ] \
  && [ -n "$sliceC_commit" ] \
  && ! printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceC waiting' \
  && ! printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceC blocked'; then
  common_test_pass "a resolvable linear chain (a <- b, c depends on both) builds c onto b, the unambiguous descendant-most tip"
else
  common_test_fail "resolvable linear chain case" "exit=${LAST_CODE} sliceB_commit=${sliceB_commit} sliceC_base=${sliceC_base} sliceC_base_slice=${sliceC_base_slice} out=${LAST_OUT}"
fi
run_ss "$repo" status candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(status_field "$LAST_OUT" sliceC base_state)" = "resolved" ] \
  && [ "$(status_field "$LAST_OUT" sliceC base_slice)" = "sliceB" ]; then
  common_test_pass "status reports base_state=resolved base_slice=sliceB for the chained slice"
else
  common_test_fail "status base_state/base_slice for the linear-chain slice" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
assert_untouched "$repo" "the resolvable linear-chain build leaves HEAD, the shared index, and the working tree unchanged"
rm -rf "$repo"

# -----------------------------------------------------------------------
# a path the work ref deletes
# -----------------------------------------------------------------------
make_repo_delete() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  mkdir -p "$d/sliceA"
  echo one >"$d/sliceA/f1.txt"
  echo two >"$d/sliceA/f2.txt"
  echo base >"$d/README.md"
  git -C "$d" add README.md sliceA >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  git -C "$d" rm -q sliceA/f1.txt >/dev/null 2>&1
  echo changed >"$d/sliceA/f2.txt"
  git -C "$d" add sliceA/f2.txt >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

one_slice_doc() {
  cat <<EOF
{
  "series_id": "s1",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "sliceA", "title": "A", "paths": ["sliceA/*"], "depends_on": [], "over_bar_reason": "", "state": "proposed"}
  ]
}
EOF
}

repo="$(make_repo_delete)"
doc="$(one_slice_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
snapshot_repo "$repo"
run_ss "$repo" build candidate.json
built_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$built_commit" ] \
  && ! git -C "$repo" cat-file -e "${built_commit}:sliceA/f1.txt" 2>/dev/null \
  && git -C "$repo" cat-file -e "${built_commit}:sliceA/f2.txt" 2>/dev/null \
  && git -C "$repo" cat-file -e "${built_commit}:README.md" 2>/dev/null; then
  common_test_pass "a path the work ref deletes is force-removed from the slice's overlaid tree"
else
  common_test_fail "deleted-path overlay case" "exit=${LAST_CODE} commit=${built_commit} out=${LAST_OUT}"
fi
assert_untouched "$repo" "the deleted-path build leaves HEAD, the shared index, and the working tree unchanged"
rm -rf "$repo"

# -----------------------------------------------------------------------
# old_path_claims (e): the build step's overlay force-removes an old_path_claims-declared OLD
# path -- the correctness half of Decision D1, not a lint formality. Without appending
# old_path_claims as `:(literal)` pathspecs in ss_slice_diff_entries, the built tree would
# retain BOTH the stale OLD blob and the NEW one. Mirrors make_repo_with_rename's shape (a
# target-branch-only file git-mv'd, with no content change, into the slice on the work branch)
# but trimmed to one slice, matching make_repo_delete's single-slice shape above so the only
# declared slice's own paths/old_path_claims decide the whole diff with no unassigned path.
# -----------------------------------------------------------------------
make_repo_rename_for_build() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  mkdir -p "$d/orphan"
  echo content >"$d/orphan/old.txt"
  git -C "$d" add README.md orphan >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA"
  echo one >"$d/sliceA/f1.txt"
  git -C "$d" mv orphan/old.txt sliceA/renamed.txt
  git -C "$d" add sliceA >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

repo="$(make_repo_rename_for_build)"
doc="$(one_slice_doc | jq '.slices[0].old_path_claims = ["orphan/old.txt"]')"
printf '%s' "$doc" >"$repo/candidate.json"
snapshot_repo "$repo"
run_ss "$repo" build candidate.json
built_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$built_commit" ] \
  && ! git -C "$repo" cat-file -e "${built_commit}:orphan/old.txt" 2>/dev/null \
  && git -C "$repo" cat-file -e "${built_commit}:sliceA/renamed.txt" 2>/dev/null \
  && git -C "$repo" cat-file -e "${built_commit}:sliceA/f1.txt" 2>/dev/null \
  && git -C "$repo" cat-file -e "${built_commit}:README.md" 2>/dev/null; then
  common_test_pass "old_path_claims (e): the build step's overlay force-removes an old_path_claims-declared OLD path (a no-common-substring rename's old half)"
else
  common_test_fail "old_path_claims (e)" "exit=${LAST_CODE} commit=${built_commit} out=${LAST_OUT}"
fi
assert_untouched "$repo" "the old_path_claims rename build leaves HEAD, the shared index, and the working tree unchanged"
rm -rf "$repo"

# -----------------------------------------------------------------------
# compare-and-swap refusal when the ref moved between read and write
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json # first build: creates the ref
if [ "$LAST_CODE" -ne 0 ]; then
  common_test_fail "compare-and-swap fixture setup" "first build did not succeed: exit=${LAST_CODE} out=${LAST_OUT}"
  rm -rf "$repo"
else
  race_hook="$(mktemp -p "$WORKDIR")"
  cat >"$race_hook" <<'HOOK'
#!/usr/bin/env bash
# Test-only race simulator: moves the named ref to an unrelated commit right before the
# script's own compare-and-swap attempt, so the swap's captured "old" value is stale.
ref="$1"
git update-ref "$ref" "$(git rev-parse HEAD)"
HOOK
  chmod +x "$race_hook"
  snapshot_repo "$repo"
  LAST_OUT="$(cd "$repo" && SS_TEST_PRE_SWAP_HOOK="$race_hook" bash .claude/scripts/slice-series.sh build candidate.json 2>&1)"
  LAST_CODE=$?
  assert_refusal "a compare-and-swap refusal when the ref moved concurrently, exit 30" 30 ref_compare_and_swap_conflict
  assert_untouched "$repo" "a compare-and-swap refusal leaves HEAD, the shared index, and the working tree unchanged"
  rm -f "$race_hook"
  rm -rf "$repo"
fi

# =====================================================================
# Phase 3: status, the union check, and the repo-agnosticism assertion.
# =====================================================================

# REMOTE_NAME is neither a default remote name ("origin") nor a default branch name, per the
# same fixture-naming convention BRANCH_TARGET/BRANCH_WORK already follow.
REMOTE_NAME="forgehub"

doc_with_remote() {
  base_doc | jq --arg r "$REMOTE_NAME" '.target.remote = $r'
}

# -----------------------------------------------------------------------
# a built-but-unpushed slice
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(doc_with_remote | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
run_ss "$repo" status candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(status_field "$LAST_OUT" sliceA local_ref)" = "exists" ] \
  && [ "$(status_field "$LAST_OUT" sliceA local_matches_recorded)" = "yes" ] \
  && [ "$(status_field "$LAST_OUT" sliceA remote_ref)" = "absent" ] \
  && [ "$(status_field "$LAST_OUT" sliceA remote_matches_recorded)" = "n/a" ] \
  && [ "$(status_field "$LAST_OUT" sliceA merged)" = "no" ]; then
  common_test_pass "status on a built-but-unpushed slice reports local=exists, remote=absent"
else
  common_test_fail "built-but-unpushed status case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# a pushed slice whose remote ref matches
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(doc_with_remote | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
built_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
# Simulate a completed push's resulting remote-tracking ref directly (never via `git push`,
# which this suite never invokes -- the operator's push is out of scope for this script).
git -C "$repo" update-ref "refs/remotes/${REMOTE_NAME}/slice/s1/sliceA" "$built_commit"
run_ss "$repo" status candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(status_field "$LAST_OUT" sliceA remote_ref)" = "exists" ] \
  && [ "$(status_field "$LAST_OUT" sliceA remote_matches_recorded)" = "yes" ]; then
  common_test_pass "status on a pushed slice whose remote ref matches the recorded commit"
else
  common_test_fail "pushed-and-matching status case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# a pushed slice whose remote ref diverges from the recorded commit
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(doc_with_remote | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
target_tip="$(git -C "$repo" rev-parse "$BRANCH_TARGET")"
# An unrelated commit stands in for a remote ref that has diverged from what this document
# recorded (e.g. someone else pushed over it).
git -C "$repo" update-ref "refs/remotes/${REMOTE_NAME}/slice/s1/sliceA" "$target_tip"
run_ss "$repo" status candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(status_field "$LAST_OUT" sliceA remote_ref)" = "exists" ] \
  && [ "$(status_field "$LAST_OUT" sliceA remote_matches_recorded)" = "no" ]; then
  common_test_pass "status on a pushed slice whose remote ref diverges from the recorded commit"
else
  common_test_fail "pushed-and-diverging status case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# a slice merged by squash (recognised by content, never by commit ancestry)
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(doc_with_remote | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
# Land sliceA's own content directly on the target branch with a fresh, unrelated commit --
# a squash merge has no shared history with the slice's own commit, only identical content.
( cd "$repo" && git checkout -q "$BRANCH_TARGET" \
  && mkdir -p sliceA && echo one >sliceA/f1.txt && echo one >sliceA/f2.txt \
  && git add sliceA/f1.txt sliceA/f2.txt >/dev/null 2>&1 \
  && git commit -q -m "squash merge sliceA" >/dev/null 2>&1 )
run_ss "$repo" status candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ "$(status_field "$LAST_OUT" sliceA merged)" = "yes" ]; then
  common_test_pass "status recognises a squash-merged slice by content, with no shared commit history"
else
  common_test_fail "squash-merge content recognition" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# an unmerged slice whose base has moved: status names a rebuild as due
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(doc_with_remote | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
run_ss "$repo" status candidate.json
rebuild_due_before="$(status_field "$LAST_OUT" sliceA rebuild_due)"
( cd "$repo" && git checkout -q "$BRANCH_TARGET" \
  && echo unrelated >unrelated.txt && git add unrelated.txt >/dev/null 2>&1 \
  && git commit -q -m "unrelated target progress" >/dev/null 2>&1 )
run_ss "$repo" status candidate.json
if [ "$rebuild_due_before" = "no" ] \
  && [ "$LAST_CODE" -eq 0 ] \
  && [ "$(status_field "$LAST_OUT" sliceA rebuild_due)" = "yes" ] \
  && [ "$(status_field "$LAST_OUT" sliceA merged)" = "no" ] \
  && [ "$(status_field "$LAST_OUT" sliceA own_path_drift)" = "no" ]; then
  common_test_pass "status names a rebuild due for an unmerged slice whose base has moved, writing and merging nothing, and does NOT report own-path drift for a base-only move"
else
  common_test_fail "rebuild-due-on-moved-base case" "before=${rebuild_due_before} exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# own-path drift: a built slice whose own declared paths change on the work ref must report
# rebuild_due=yes and own_path_drift=yes, even though its base never moved.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(doc_with_remote | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
run_ss "$repo" status candidate.json
drift_before="$(status_field "$LAST_OUT" sliceA own_path_drift)"
rebuild_due_before2="$(status_field "$LAST_OUT" sliceA rebuild_due)"
( cd "$repo" && git checkout -q "$BRANCH_WORK" \
  && echo two >sliceA/f3.txt && git add sliceA/f3.txt >/dev/null 2>&1 \
  && git commit -q -m "own-path drift on the work ref" >/dev/null 2>&1 \
  && git checkout -q "$BRANCH_TARGET" )
snapshot_repo "$repo"
run_ss "$repo" status candidate.json
if [ "$drift_before" = "no" ] && [ "$rebuild_due_before2" = "no" ] \
  && [ "$LAST_CODE" -eq 0 ] \
  && [ "$(status_field "$LAST_OUT" sliceA own_path_drift)" = "yes" ] \
  && [ "$(status_field "$LAST_OUT" sliceA rebuild_due)" = "yes" ] \
  && [ "$(status_field "$LAST_OUT" sliceA merged)" = "no" ]; then
  common_test_pass "status reports own-path drift (and a resulting rebuild_due) when a slice's own declared paths change on the work ref, writing nothing durable"
else
  common_test_fail "own-path-drift case" "before=${drift_before}/${rebuild_due_before2} exit=${LAST_CODE} out=${LAST_OUT}"
fi
assert_untouched "$repo" "the own-path-drift status call writes nothing durable (HEAD, the shared index, and the working tree unchanged)"
rm -rf "$repo"

# =====================================================================
# abandon: deletes a discarded series' document plus every local ref it records, printing each
# removal; refuses and deletes nothing at all when a slice is not purely local. The per-slice
# body files under specs/.orchestration/slices/<series_id>/ are deliberately left in place by
# abandon -- their survival here is not a bug, just outside this record's scope.
# =====================================================================

# -----------------------------------------------------------------------
# a built, local-only two-slice series: every ref plus the document are removed
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
run_ss "$repo" abandon candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q "removed ref=refs/heads/slice/s1/sliceA" \
  && printf '%s' "$LAST_OUT" | grep -q "removed ref=refs/heads/slice/s1/sliceB" \
  && printf '%s' "$LAST_OUT" | grep -q "ABANDON document removed path=candidate.json" \
  && ! git -C "$repo" rev-parse -q --verify refs/heads/slice/s1/sliceA >/dev/null 2>&1 \
  && ! git -C "$repo" rev-parse -q --verify refs/heads/slice/s1/sliceB >/dev/null 2>&1 \
  && [ ! -f "$repo/candidate.json" ]; then
  common_test_pass "abandon on a built local-only series removes every ref plus the document, printing each removal"
else
  common_test_fail "built local-only abandon case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# a never-built series: each slice is reported "no local ref to remove", not silently skipped
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" abandon candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q "ABANDON sliceA no local ref to remove" \
  && printf '%s' "$LAST_OUT" | grep -q "ABANDON sliceB no local ref to remove" \
  && [ ! -f "$repo/candidate.json" ]; then
  common_test_pass "abandon on a never-built series reports 'no local ref to remove' per slice and still removes the document"
else
  common_test_fail "never-built abandon case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# a recorded request_url on the SECOND slice refuses and deletes nothing at all -- proving the
# two-pass discipline rather than a lucky ordering (the first slice's ref must survive a
# refusal discovered after it).
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
jq '.slices |= map(if .id == "sliceB" then .request_url = "https://forge.example/pr/1" else . end)' \
  "$repo/candidate.json" >"$repo/candidate.json.tmp"
mv "$repo/candidate.json.tmp" "$repo/candidate.json"
run_ss "$repo" abandon candidate.json
assert_refusal "a recorded request_url on the second slice refuses abandon_open_request (33)" 33 abandon_open_request
if printf '%s' "$LAST_OUT" | grep -q "sliceB" \
  && git -C "$repo" rev-parse -q --verify refs/heads/slice/s1/sliceA >/dev/null 2>&1 \
  && git -C "$repo" rev-parse -q --verify refs/heads/slice/s1/sliceB >/dev/null 2>&1 \
  && [ -f "$repo/candidate.json" ]; then
  common_test_pass "the request_url refusal names sliceB and leaves both refs plus the document intact"
else
  common_test_fail "request_url refusal survival case" "out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# a pushed-but-unopened remote ref (no request_url) no longer refuses abandon -- it succeeds,
# prints the delete line for the operator to type, and removes every local ref plus the
# document (no network, no push -- the remote-tracking ref is seeded directly, as the status
# cases above do). Re-points the former "a remote ref in the local ref database refuses
# abandon_open_request (33)" case to this success case: `abandon` now refuses only for a slice
# with an open REQUEST, never for a merely-pushed, never-opened branch.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(doc_with_remote)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
built_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
git -C "$repo" update-ref "refs/remotes/${REMOTE_NAME}/slice/s1/sliceA" "$built_commit"
run_ss "$repo" abandon candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q "ABANDON sliceA pushed, no request: git push ${REMOTE_NAME} --delete slice/s1/sliceA" \
  && printf '%s' "$LAST_OUT" | grep -q "ABANDON sliceA removed ref=refs/heads/slice/s1/sliceA" \
  && printf '%s' "$LAST_OUT" | grep -q "ABANDON sliceB removed ref=refs/heads/slice/s1/sliceB" \
  && ! git -C "$repo" rev-parse -q --verify refs/heads/slice/s1/sliceA >/dev/null 2>&1 \
  && ! git -C "$repo" rev-parse -q --verify refs/heads/slice/s1/sliceB >/dev/null 2>&1 \
  && [ ! -f "$repo/candidate.json" ]; then
  common_test_pass "abandon on a series with a pushed, unopened branch succeeds, prints the delete line, and removes the local refs and the document"
else
  common_test_fail "pushed-no-request abandon success case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# abandon - refuses before loading anything; no document argument is a usage error; a missing
# document path refuses document_unreadable (the reused ss_load_document path).
# -----------------------------------------------------------------------
repo="$(make_repo)"
run_ss_stdin "$repo" "$(base_doc)" abandon
assert_refusal "abandon - refuses abandon_stdin_unsupported (32) before loading anything" 32 abandon_stdin_unsupported
rm -rf "$repo"

repo="$(make_repo)"
run_ss "$repo" abandon
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "abandon with no document argument exits 2 (usage) rather than defaulting"
else
  common_test_fail "abandon with no document argument" "expected exit 2, got ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo)"
run_ss "$repo" abandon /no/such/document.json
assert_refusal "abandon /no/such/document.json refuses document_unreadable (11)" 11 document_unreadable
rm -rf "$repo"

# =====================================================================
# Static assertion: no literal default remote name and no literal default branch name.
# =====================================================================
default_name_hits="$(grep -nE '\borigin\b|\bmain\b|\bmaster\b' "$SS" || true)"
if [ -z "$default_name_hits" ]; then
  common_test_pass "static check: slice-series.sh names no default remote or branch name"
else
  common_test_fail "static check: found a literal default remote/branch name" "$default_name_hits"
fi

# =====================================================================
# Static assertion: no source of, or invocation of, review-stack-prepare.sh or any script
# outside lib/ and deploy-root-guard.sh.
# =====================================================================
dep_hits="$(grep -nE 'review-stack-prepare' "$SS" | grep -v '^[0-9]*:#' || true)"
if [ -z "$dep_hits" ]; then
  common_test_pass "static check: slice-series.sh neither sources nor invokes review-stack-prepare.sh"
else
  common_test_fail "static check: found a review-stack-prepare.sh reference" "$dep_hits"
fi

other_source_hits="$(grep -nE '^\s*(source|\.)\s+"?\$\{?SCRIPT_DIR\}?/' "$SS" | grep -v '/lib/' | grep -v 'deploy-root-guard\.sh' || true)"
if [ -z "$other_source_hits" ]; then
  common_test_pass "static check: slice-series.sh sources nothing outside lib/ and deploy-root-guard.sh"
else
  common_test_fail "static check: found an unexpected source/invocation" "$other_source_hits"
fi

# =====================================================================
# The union check: the target's tree overlaid with every built slice equals the work ref's
# tree on every assigned path. Compared over resolved tree content, never a commit range.
# =====================================================================
assert_union_property() {
  local repo="$1" doc_path="$2" label="$3"
  local work_ref_commit
  work_ref_commit="$(git -C "$repo" rev-parse "$BRANCH_WORK")"
  local -a ids
  mapfile -d '' -t ids < <(jq -j '.slices[].id | . + "\u0000"' "$doc_path")
  local mismatch="" id
  for id in "${ids[@]}"; do
    [ -n "$id" ] || continue
    local commit
    commit="$(jq -r --arg id "$id" '.slices[] | select(.id == $id) | .commit // ""' "$doc_path")"
    [ -n "$commit" ] || continue
    local -a globs pathspecs
    mapfile -d '' -t globs < <(jq -j --arg id "$id" '
      .slices[] | select(.id == $id) | (.paths // [])[] | . + "\u0000"' "$doc_path")
    pathspecs=()
    local g
    for g in "${globs[@]}"; do
      [ -n "$g" ] || continue
      pathspecs+=(":(glob)${g}")
    done
    [ "${#pathspecs[@]}" -gt 0 ] || continue
    local diff_out
    diff_out="$(git -C "$repo" diff --name-only "$commit" "$work_ref_commit" -- "${pathspecs[@]}" 2>/dev/null)"
    if [ -n "$diff_out" ]; then
      mismatch="${mismatch}slice ${id}: ${diff_out}; "
    fi
  done
  if [ -z "$mismatch" ]; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "$mismatch"
  fi
}

repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')" # sliceA and sliceB, independent, both assigned
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
assert_union_property "$repo" "$repo/candidate.json" "the union check: target overlaid with every built slice equals the work ref on every assigned path"
rm -rf "$repo"

# =====================================================================
# Phase 2 (build --only): the per-slice build selector.
# =====================================================================

# -----------------------------------------------------------------------
# (1) build --only <id> creates exactly one ref and every other slice's commit/ref/base_commit/
# state in the rewritten document are byte-identical to their pre-run values.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')" # sliceA and sliceB, independent, both assigned
printf '%s' "$doc" >"$repo/candidate.json"
sliceB_before="$(jq -c '.slices[] | select(.id == "sliceB")' "$repo/candidate.json")"
run_ss "$repo" build --only sliceA candidate.json
sliceB_after="$(jq -c '.slices[] | select(.id == "sliceB")' "$repo/candidate.json")"
sliceA_ref_count="$(git -C "$repo" for-each-ref 'refs/heads/slice/s1/*' | wc -l | tr -d ' ')"
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceA built commit=' \
  && ! printf '%s' "$LAST_OUT" | grep -qE '^SLICE sliceB (built|waiting|already merged)' \
  && [ "$(doc_field "$repo/candidate.json" sliceA state)" = "built" ] \
  && [ "$sliceB_before" = "$sliceB_after" ] \
  && [ "$sliceA_ref_count" = "1" ]; then
  common_test_pass "build --only <id> creates exactly one ref; every other slice's recorded fields are byte-identical"
else
  common_test_fail "build --only <id> single-ref isolation" "exit=${LAST_CODE} out=${LAST_OUT} sliceB_before=${sliceB_before} sliceB_after=${sliceB_after} ref_count=${sliceA_ref_count}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (2) build --only <unknown-id> refuses with exit 31 and the document is byte-identical
# afterward.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$doc" >"$repo/candidate.json"
doc_before="$(cat "$repo/candidate.json")"
run_ss "$repo" build --only no-such-slice candidate.json
doc_after="$(cat "$repo/candidate.json")"
if [ "$LAST_CODE" -eq 31 ] \
  && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-series.sh: only_slice_unknown:" \
  && [ "$doc_before" = "$doc_after" ]; then
  common_test_pass "build --only <unknown-id> refuses with exit 31 only_slice_unknown, writing nothing"
else
  common_test_fail "build --only <unknown-id>" "exit=${LAST_CODE} out=${LAST_OUT} doc_changed=$([ "$doc_before" = "$doc_after" ] && echo no || echo yes)"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (3) build --only <already-merged-id> prints the merged-skip line and exits 0 with the
# document unchanged.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = [] | .slices[0].state = "merged"')"
printf '%s' "$doc" >"$repo/candidate.json"
doc_before="$(cat "$repo/candidate.json")"
run_ss "$repo" build --only sliceA candidate.json
doc_after="$(cat "$repo/candidate.json")"
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -qF 'SLICE sliceA already merged; skipped' \
  && [ "$doc_before" = "$doc_after" ]; then
  common_test_pass "build --only <already-merged-id> prints the merged-skip line, exit 0, document unchanged"
else
  common_test_fail "build --only <already-merged-id>" "exit=${LAST_CODE} out=${LAST_OUT} doc_changed=$([ "$doc_before" = "$doc_after" ] && echo no || echo yes)"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (4) plain build with no --only still builds every buildable slice (regression against the
# existing independent two-slice and dependent-slice cases).
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(doc_field "$repo/candidate.json" sliceA state)" = "built" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceB state)" = "built" ]; then
  common_test_pass "plain build with no --only still builds every buildable slice (regression)"
else
  common_test_fail "plain build regression" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc)" # sliceB depends_on sliceA, both proposed
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(doc_field "$repo/candidate.json" sliceA state)" = "built" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceB state)" = "built" ]; then
  common_test_pass "plain build with no --only still builds a dependent slice chain (regression)"
else
  common_test_fail "plain build dependent-chain regression" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (4b) Overlay fidelity when a slice's OWN diff contains a git-detected rename.
#
# The overlay primitive (ss_overlay_slice_tree) consumes ss_slice_diff_entries two
# NUL-delimited tokens at a time, which is that function's own documented contract. Rename
# detection is git's default (diff.renames, on since 2.9) and emits a THREE-token record
# (`R###`\0old\0new), so without `--no-renames` on the enumerating `git diff` a single rename
# desynchronizes every record after it: the built tree silently loses paths the slice declares.
#
# make_repo_with_overlay_rename below puts BOTH halves of the rename inside one slice's own
# glob -- required, because a pathspec matching only the new half makes git report a plain `A`
# and the three-token record never appears. `sliceA/zz-after.txt` sorts after the rename
# record and is the path the desync drops; `sliceA/f1.txt` sorts before it and survives either
# way, so asserting both discriminates a desync from a wholesale build failure.
#
# Measured against the pre-fix script during implementation: sliceA's built tree contained
# f1.txt and renamed-to.txt but was MISSING zz-after.txt, and additionally retained the
# renamed-FROM path (the `R###` record takes the overlay's non-`D` branch, which runs
# `git ls-tree` against the old path -- absent at the work commit -- so it no-ops instead of
# removing it). Both halves of that are asserted here.
# -----------------------------------------------------------------------
make_repo_with_overlay_rename() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  mkdir -p "$d/sliceA"
  # Long enough, and similar enough across the move, that git scores it a rename rather than
  # an unrelated delete/add pair.
  printf 'alpha bravo charlie delta echo foxtrot\ngolf hotel india juliett kilo\nlima mike november oscar papa\n' \
    >"$d/sliceA/renamed-from.txt"
  echo one >"$d/sliceA/f1.txt"
  git -C "$d" add README.md sliceA >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceB" "$d/notland"
  git -C "$d" mv sliceA/renamed-from.txt sliceA/renamed-to.txt
  echo changed >>"$d/sliceA/f1.txt"
  echo after >"$d/sliceA/zz-after.txt"
  echo one >"$d/sliceB/f1.txt"
  echo one >"$d/notland/ignored.txt"
  git -C "$d" add sliceA sliceB notland >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

repo="$(make_repo_with_overlay_rename)"
doc="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build --only sliceA candidate.json
sliceA_ref="$(doc_field "$repo/candidate.json" sliceA ref)"
overlay_tree="$(cd "$repo" && git ls-tree -r --name-only "$sliceA_ref" 2>/dev/null)"
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s\n' "$overlay_tree" | grep -qx 'sliceA/f1.txt' \
  && printf '%s\n' "$overlay_tree" | grep -qx 'sliceA/renamed-to.txt' \
  && printf '%s\n' "$overlay_tree" | grep -qx 'sliceA/zz-after.txt' \
  && ! printf '%s\n' "$overlay_tree" | grep -qx 'sliceA/renamed-from.txt'; then
  common_test_pass "a rename inside a slice's own diff does not desynchronize the overlay: every declared path after the rename record is present and the renamed-from path is removed"
else
  common_test_fail "overlay rename desync regression" \
    "exit=${LAST_CODE} ref=${sliceA_ref} tree=[$(printf '%s' "$overlay_tree" | tr '\n' ' ')] out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (5) build --only with no id value exits 2 (usage_error).
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build --only
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "build --only with no id value exits 2 (usage_error)"
else
  common_test_fail "build --only with no id value" "expected exit 2, got ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"


# =====================================================================
# Static assertion: no scoring, weighting, ranking, fan-out-counting, or topological-sort code
# was introduced. The array order already carries the priority signal (record's own exclusion).
# =====================================================================
ranker_hits="$(grep -nEi 'score|weight|rank|fan.?out|topolog' "$SS" | grep -v '^[0-9]*:#' || true)"
if [ -z "$ranker_hits" ]; then
  common_test_pass "static check: slice-series.sh contains no scoring, weighting, ranking, fan-out-counting, or topological-sort code"
else
  common_test_fail "static check: found scoring/weighting/ranking/fan-out/topological code" "$ranker_hits"
fi

# =====================================================================
# Milestone-derived request body: content, no-task-reference, no-bare-id, write-once, and
# degrade-path coverage. New cases only -- every existing assertion above stays unmodified.
# =====================================================================

# shellcheck source=../lib/task-reference-patterns.sh disable=SC1091
source "$LIBDIR/task-reference-patterns.sh"

repo="$(make_repo)"
install_milestone_fixture "$repo"
doc="$(milestone_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
body_path="$repo/specs/.orchestration/slices/s1/bodytest.md"
if [ "$LAST_CODE" -eq 0 ] && [ -f "$body_path" ]; then
  body="$(cat "$body_path")"
else
  body=""
fi

if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$body" | grep -qF "Fixture Milestone Title For Body Generation" \
  && printf '%s' "$body" | grep -qF "Prove the generated request body carries this milestone's own declared aim text." \
  && printf '%s' "$body" | grep -qF "The fixture gate text must appear verbatim in the rendered request body."; then
  common_test_pass "a milestone-derived build's body contains the milestone's title, aim, and gate"
else
  common_test_fail "milestone-derived body content (title/aim/gate)" "exit=${LAST_CODE} body=[${body}]"
fi

if printf '%s' "$body" | grep -qF "Active fixture member handles the active half" \
  && printf '%s' "$body" | grep -qF "Archived fixture member handles the archived half"; then
  common_test_pass "the body contains one entry per member title, including the archive-resolved member"
else
  common_test_fail "milestone-derived body member entries" "body=[${body}]"
fi

if printf '%s' "$body" | grep -iqE "$TASK_PATTERN"; then
  common_test_fail "the rendered body matches no task-number reference pattern" "body=[${body}]"
else
  common_test_pass "the rendered body matches no task-number reference pattern (scripts/lib/task-reference-patterns.sh)"
fi

above_provenance="$(printf '%s' "$body" | awk '/^---$/{exit} {print}')"
if printf '%s' "$above_provenance" | grep -qE '\b(bodytest|s1)\b'; then
  common_test_fail "no bare slice id and no bare series id above the trailing provenance line" "above=[${above_provenance}]"
else
  common_test_pass "no bare slice id and no bare series id appears above the trailing provenance line"
fi

if printf '%s' "$body" | tail -2 | grep -qF "Slice bodytest of series s1"; then
  common_test_pass "the trailing provenance line names the slice id and the series id"
else
  common_test_fail "trailing provenance line" "body=[${body}]"
fi

if printf '%s' "$body" | grep -qF 'bash .claude/scripts/verify-deploy.sh' \
  && printf '%s' "$body" | grep -qF 'own close asserts over the merged result.' \
  && printf '%s' "$body" | grep -qF 'No per-slice check ran:' \
  && printf '%s' "$body" | grep -qF 'was not built or tested in isolation.'; then
  common_test_pass "the how-to-check line names D4's resolved gate command, fallback path (no verification_scope declared)"
else
  common_test_fail "how-to-check line" "body=[${body}]"
fi
rm -rf "$repo"

# write-once contract: a pre-seeded hand-written body survives a rebuild byte-for-byte.
repo="$(make_repo)"
install_milestone_fixture "$repo"
doc="$(milestone_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
mkdir -p "$repo/specs/.orchestration/slices/s1"
printf 'HAND-WRITTEN BODY, NOT GENERATED\n' >"$repo/specs/.orchestration/slices/s1/bodytest.md"
pre_body="$(cat "$repo/specs/.orchestration/slices/s1/bodytest.md")"
run_ss "$repo" build candidate.json
post_body="$(cat "$repo/specs/.orchestration/slices/s1/bodytest.md" 2>/dev/null)"
if [ "$LAST_CODE" -eq 0 ] && [ "$pre_body" = "$post_body" ]; then
  common_test_pass "an existing hand-edited body survives a rebuild byte-for-byte (write-once contract)"
else
  common_test_fail "write-once contract" "exit=${LAST_CODE} pre=[${pre_body}] post=[${post_body}]"
fi
rm -rf "$repo"

# D5 degrade path: no specs/state.json at all (the existing fixture's default shape) produces
# the exact three-line stub, compared against a literal expected string.
repo="$(make_repo)"
doc="$(base_doc | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
expected_stub=$'# A\n\nSlice: sliceA\nSeries: s1'
actual_stub="$(cat "$repo/specs/.orchestration/slices/s1/sliceA.md" 2>/dev/null)"
if [ "$LAST_CODE" -eq 0 ] && [ "$actual_stub" = "$expected_stub" ]; then
  common_test_pass "D5: a build with no resolvable milestone produces the exact three-line stub, compared literally"
else
  common_test_fail "D5 degrade-path literal stub" "exit=${LAST_CODE} actual=[${actual_stub}] expected=[${expected_stub}]"
fi
rm -rf "$repo"

# =====================================================================
# defer subcommand -- an operator-intent axis orthogonal to state (Decision: a sibling field,
# not a sixth state value)
# =====================================================================

# defer sets both open_deferred and open_deferred_at on exactly the named slice.
repo="$(make_repo)"
doc="$(base_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" defer candidate.json sliceA
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^DEFER sliceA open_deferred=true open_deferred_at=' \
  && [ "$(doc_field "$repo/candidate.json" sliceA open_deferred)" = "true" ] \
  && [ -n "$(doc_field "$repo/candidate.json" sliceA open_deferred_at)" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceB open_deferred)" = "" ]; then
  common_test_pass "defer: sets open_deferred/open_deferred_at on exactly the named slice, touching no other slice"
else
  common_test_fail "defer: set both fields on exactly the named slice" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

# state is untouched by defer (still "proposed" from base_doc).
if [ "$(doc_field "$repo/candidate.json" sliceA state)" = "proposed" ]; then
  common_test_pass "defer: state is untouched (deferral is an orthogonal axis, not a state transition)"
else
  common_test_fail "defer: state should stay 'proposed'" "got '$(doc_field "$repo/candidate.json" sliceA state)'"
fi

# status surfaces both fields, appended after the existing fields.
run_ss "$repo" status candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(status_field "$LAST_OUT" sliceA open_deferred)" = "true" ] \
  && [ -n "$(status_field "$LAST_OUT" sliceA open_deferred_at)" ] \
  && [ "$(status_field "$LAST_OUT" sliceB open_deferred)" = "false" ]; then
  common_test_pass "status: surfaces open_deferred/open_deferred_at per slice"
else
  common_test_fail "status: expected open_deferred=true on sliceA and false on sliceB" "out=${LAST_OUT}"
fi

# defer --clear removes both fields, and the round trip leaves state byte-identical.
state_before_clear="$(doc_field "$repo/candidate.json" sliceA state)"
run_ss "$repo" defer candidate.json sliceA --clear
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^DEFER sliceA cleared' \
  && [ "$(doc_field "$repo/candidate.json" sliceA open_deferred)" = "" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceA open_deferred_at)" = "" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceA state)" = "$state_before_clear" ]; then
  common_test_pass "defer --clear: removes both fields and leaves state byte-identical across the defer/clear round trip"
else
  common_test_fail "defer --clear: expected both fields removed, state unchanged" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# defer on an unknown id refuses with the documented exit code, writing nothing.
repo="$(make_repo)"
doc="$(base_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
before_defer_unknown="$(cat "$repo/candidate.json")"
run_ss "$repo" defer candidate.json no-such-slice
assert_refusal "defer: an unknown id refuses defer_slice_unknown, exit 35" 35 defer_slice_unknown
after_defer_unknown="$(cat "$repo/candidate.json")"
if [ "$before_defer_unknown" = "$after_defer_unknown" ]; then
  common_test_pass "defer: an unknown id writes nothing to the document"
else
  common_test_fail "defer: an unknown id should write nothing" "before=[${before_defer_unknown}] after=[${after_defer_unknown}]"
fi
rm -rf "$repo"

# defer refuses stdin (34), the same rationale abandon already applies to itself. The refusal
# fires before the document is ever loaded, so no stdin content needs to be piped at all.
repo="$(make_repo)"
run_ss "$repo" defer - sliceA
assert_refusal "defer: stdin ('-') refuses defer_stdin_unsupported, exit 34" 34 defer_stdin_unsupported
rm -rf "$repo"

# =====================================================================
# Static assertion, RE-ASSERTED over the extended script: no push/checkout/switch/merge/
# rebase/replay/gh/glab invocation still holds after the defer subcommand and the open-prompt
# selection/revise edits landed.
# =====================================================================
forbidden_hits_final="$(grep -nE '\bgit[[:space:]]+(push|checkout|switch|rebase)\b|\bgit[[:space:]]+merge([[:space:]]|$)|git-replay|\bgh[[:space:]]+(pr[[:space:]]+(create|close|edit|merge|review|comment)|api)\b|\bglab[[:space:]]+mr[[:space:]]+(create|close|edit|update|merge|approve)\b' "$SS" | grep -v '^[0-9]*:#' | grep -v "NEVER CALLS" || true)"
if [ -z "$forbidden_hits_final" ]; then
  common_test_pass "static check (re-asserted): slice-series.sh still contains no push/checkout/switch/merge/rebase/replay/forge-write (gh pr write-verb/glab mr write-verb) invocation"
else
  common_test_fail "static check (re-asserted): found forbidden invocation(s)" "$forbidden_hits_final"
fi

# =====================================================================
# Static assertion over commands/slice.md: every forge invocation that carries a body
# references the body path via --body-file or $(cat ...), never an inline literal body; and
# the command's allowed-tools frontmatter line gains neither Agent nor Skill (the body-visible
# open prompt and the revise/defer additions need no new tool grant).
# =====================================================================
forge_create_line_nums="$(grep -nE 'gh pr create|glab mr create' "$CMD" | cut -d: -f1 || true)"
bad_create_lines=""
if [ -n "$forge_create_line_nums" ]; then
  while IFS= read -r fc_line; do
    [ -n "$fc_line" ] || continue
    # Join the matched line with the NEXT one before testing: this command's own prose may wrap
    # the --body-file/$(cat ...) reference onto the following line.
    fc_window="$(sed -n "${fc_line},$((fc_line + 1))p" "$CMD" | tr '\n' ' ')"
    if ! printf '%s' "$fc_window" | grep -qE -- '--body-file |\$\(cat '; then
      bad_create_lines="${bad_create_lines}${fc_line}: ${fc_window}"$'\n'
    fi
  done <<<"$forge_create_line_nums"
fi
if [ -n "$forge_create_line_nums" ] && [ -z "$bad_create_lines" ]; then
  common_test_pass "static check: commands/slice.md's forge create lines (gh pr create / glab mr create) all reference the body path via --body-file or \$(cat ...)"
else
  common_test_fail "static check: a forge create line is missing a body-path reference, or no forge create line was found" "forge_create_line_nums=[${forge_create_line_nums}] bad=[${bad_create_lines}]"
fi

inline_body_hits="$(grep -nE -- '--body "|--description "[^$]' "$CMD" || true)"
if [ -z "$inline_body_hits" ]; then
  common_test_pass "static check: commands/slice.md passes no inline --body/--description literal on any forge line"
else
  common_test_fail "static check: found an inline literal body argument" "$inline_body_hits"
fi

allowed_tools_line="$(grep -n '^allowed-tools:' "$CMD" || true)"
if [ -n "$allowed_tools_line" ] \
  && ! printf '%s' "$allowed_tools_line" | grep -qE '\bAgent\b' \
  && ! printf '%s' "$allowed_tools_line" | grep -qE '\bSkill\b'; then
  common_test_pass "static check: commands/slice.md's allowed-tools line contains neither Agent nor Skill"
else
  common_test_fail "static check: allowed-tools line missing, or names Agent or Skill" "$allowed_tools_line"
fi

# =====================================================================
# Static assertions over commands/slice.md: the command has been re-authored around the two
# workflows (--pr / --stack), commit-range division by default, the per-landing-line resolution
# wiring (D5), and one approval on the division (D2/D4). These assertions re-synchronize this
# suite with that rewrite: zero-occurrence checks for every removed surface, presence checks for
# every added surface, and structural checks on the surviving AskUserQuestion shapes.
# =====================================================================

# 1. Zero remaining occurrences of every removed surface: --plan and its whole terminal step,
#    STEP 4a/4b/4c/4d, goal-grain maturity, the bar's over_bar_reason UX, --skip-review, and the
#    (phase-2-removed) slice-series.sh next invocation.
removed_surface_hits=""
for pat in '\-\-plan\b' 'STEP 4a' 'STEP 4b' 'STEP 4c' 'STEP 4d' 'goal_maturity' 'over_bar_reason' '\-\-skip-review' 'slice-series\.sh next'; do
  hit_count="$(grep -c -- "$pat" "$CMD" 2>/dev/null || true)"
  if [ "${hit_count:-0}" -ne 0 ]; then
    removed_surface_hits="${removed_surface_hits}${pat}=${hit_count} "
  fi
done
if [ -z "$removed_surface_hits" ]; then
  common_test_pass "static check: commands/slice.md carries zero occurrences of every removed surface (--plan, STEP 4a-4d, goal_maturity, over_bar_reason, --skip-review, slice-series.sh next)"
else
  common_test_fail "static check: a removed surface still appears in commands/slice.md" "$removed_surface_hits"
fi

# 2. The front matter's allowed-tools line grants neither Write nor any of the three
#    prep-task-only scripts (audit-task-proposals.sh, manage-topics.sh, state-write.sh), and the
#    argument-hint line names --review but neither --plan nor --skip-review.
if ! printf '%s' "$allowed_tools_line" | grep -qE '(^|, )Write(,|$)' \
  && ! printf '%s' "$allowed_tools_line" | grep -qF 'audit-task-proposals.sh' \
  && ! printf '%s' "$allowed_tools_line" | grep -qF 'manage-topics.sh' \
  && ! printf '%s' "$allowed_tools_line" | grep -qF 'state-write.sh'; then
  common_test_pass "static check: allowed-tools line grants neither Write nor any of the three prep-task-only scripts"
else
  common_test_fail "static check: allowed-tools line still grants Write or a prep-task-only script" "$allowed_tools_line"
fi

argument_hint_line="$(grep -n '^argument-hint:' "$CMD" || true)"
if printf '%s' "$argument_hint_line" | grep -qF -- '--review' \
  && ! printf '%s' "$argument_hint_line" | grep -qF -- '--plan' \
  && ! printf '%s' "$argument_hint_line" | grep -qF -- '--skip-review'; then
  common_test_pass "static check: argument-hint line names --review, and neither --plan nor --skip-review"
else
  common_test_fail "static check: argument-hint line missing --review, or still names --plan/--skip-review" "$argument_hint_line"
fi

# 3. Vocabulary: no Plan entry; a Landing line entry naming the (work ref, target) pair.
vocab_start_line="$(grep -n '^## Vocabulary' "$CMD" | head -1 | cut -d: -f1 || true)"
vocab_end_line="$(grep -n '^## Usage' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$vocab_start_line" ] && [ -n "$vocab_end_line" ]; then
  vocab_body="$(sed -n "${vocab_start_line},$((vocab_end_line - 1))p" "$CMD")"
  if ! printf '%s\n' "$vocab_body" | grep -qE -- '\*\*Plan\*\*:' \
    && printf '%s\n' "$vocab_body" | grep -qE -- '\*\*Landing line\*\*:' \
    && printf '%s\n' "$vocab_body" | grep -qF '(work ref, target)'; then
    common_test_pass "static check: Vocabulary drops the Plan entry and adds a Landing line entry naming the (work ref, target) pair"
  else
    common_test_fail "static check: Vocabulary still carries Plan, or is missing Landing line" "$vocab_body"
  fi
else
  common_test_fail "static check: could not bound the Vocabulary section" "start=[${vocab_start_line}] end=[${vocab_end_line}]"
fi

# 4. The mutual-exclusion refusal names both flags and appears ahead of STEP 1.
mutex_line="$(grep -n 'Refused: --pr and$' "$CMD" | head -1 | cut -d: -f1 || true)"
lm_step1_line="$(grep -n '^### STEP 1:' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$mutex_line" ] && [ -n "$lm_step1_line" ] && [ "$mutex_line" -lt "$lm_step1_line" ]; then
  common_test_pass "static check: the --pr/--stack mutual-exclusion refusal appears ahead of STEP 1"
else
  common_test_fail "static check: mutual-exclusion refusal missing or misplaced" "mutex=${mutex_line} step1=${lm_step1_line}"
fi

# 5. Decision D5's per-landing-line wiring: series-find --work-ref and landing-mode get
#    --work-ref both appear, and the series-lock refusal names the series id, its locked mode,
#    and the flag named -- keyed on the (work ref, target) survivor, never the work ref alone.
if grep -qF 'series-find --work-ref' "$CMD" \
  && grep -qF 'landing-mode get --work-ref' "$CMD" \
  && grep -qF 'landing-mode set --work-ref' "$CMD"; then
  common_test_pass "static check: commands/slice.md wires series-find --work-ref and the keyed landing-mode get/set forms"
else
  common_test_fail "static check: the per-landing-line series-find/landing-mode wiring is missing" ""
fi

series_lock_line="$(grep -n 'Refused: series' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$series_lock_line" ]; then
  series_lock_window="$(sed -n "${series_lock_line},$((series_lock_line + 2))p" "$CMD" | tr '\n' ' ')"
  if printf '%s' "$series_lock_window" | grep -qF 'is locked to landing mode' \
    && printf '%s' "$series_lock_window" | grep -qF 'a series in flight keeps the mode it was started in'; then
    common_test_pass "static check: the series-lock refusal names the series id, its locked mode, and the flag named"
  else
    common_test_fail "static check: the series-lock refusal text is incomplete" "$series_lock_window"
  fi
else
  common_test_fail "static check: could not locate the series-lock refusal in commands/slice.md" ""
fi

# 6. STEP 4's response loop is exactly approve/revise/cancel -- no adjust-bar and no create-prep-
#    task arm.
step4_q_line="$(grep -n '"question": "Approve this division?"' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$step4_q_line" ]; then
  step4_q_block="$(sed -n "${step4_q_line},$((step4_q_line + 8))p" "$CMD")"
  step4_label_count="$(printf '%s\n' "$step4_q_block" | grep -c '"label":' || true)"
  if [ "${step4_label_count:-0}" -eq 3 ] \
    && printf '%s' "$step4_q_block" | grep -q '"label": "approve"' \
    && printf '%s' "$step4_q_block" | grep -q '"label": "revise"' \
    && printf '%s' "$step4_q_block" | grep -q '"label": "cancel"' \
    && ! printf '%s' "$step4_q_block" | grep -qF 'adjust bar' \
    && ! printf '%s' "$step4_q_block" | grep -qF 'create prep task'; then
    common_test_pass "static check: STEP 4's AskUserQuestion carries exactly approve/revise/cancel -- no adjust-bar, no create-prep-task"
  else
    common_test_fail "static check: STEP 4's AskUserQuestion options are not exactly approve/revise/cancel" "$step4_q_block"
  fi
else
  common_test_fail "static check: could not locate STEP 4's AskUserQuestion block" ""
fi

# 7. STEP 3 is gated on --review, default OFF: the skip line is printed without it, and the
#    gate gives way to STEP 4 with nothing else run.
if grep -qF '### STEP 3: The review pass (`--review` only)' "$CMD" \
  && grep -qF '(pass --review to run it)' "$CMD" \
  && grep -qF 'running nothing else' "$CMD"; then
  common_test_pass "static check: STEP 3 is flag-gated on --review, default OFF, with a printed skip line"
else
  common_test_fail "static check: STEP 3's --review gate is missing or incomplete" ""
fi

# 8. STEP 6 carries exactly one multiSelect:true AskUserQuestion block (the one open question),
#    and no reviewer-pool or per-slice reviewer question survives anywhere in the file.
multiselect_true_count="$(grep -c '"multiSelect": true' "$CMD" || true)"
pick_reviewer_hits="$(grep -c 'Pick Reviewer' "$CMD" || true)"
if [ "${multiselect_true_count:-0}" -eq 1 ] && [ "${pick_reviewer_hits:-0}" -eq 0 ]; then
  common_test_pass "static check: STEP 6 carries exactly one multiSelect:true AskUserQuestion, and no reviewer-pool/Pick-Reviewer question survives"
else
  common_test_fail "static check: STEP 6 multiSelect/reviewer-pool check" "multiselect_count=${multiselect_true_count} pick_reviewer_hits=${pick_reviewer_hits}"
fi


# =====================================================================
# Decision D9: a pushed/open/merged slice's declared paths are locked once a durable series
# document (specs/.orchestration/slices/<series_id>.json) already records them --
# ss_check_locked_slice_paths, called from both check and build immediately after
# ss_check_assignment_and_globs. Dropping a MERGED slice's id is exempt (see the recut-shaped
# merged-prefix regression below); abandon's own read-only forge reconciliation and fail-closed
# behavior get their own section further down.
# =====================================================================

# install_durable_doc <repo> <doc-json> -- writes the given document to the CANONICAL durable
# path ss_check_locked_slice_paths reads from (specs/.orchestration/slices/<series_id>.json),
# distinct from "candidate.json" (the throwaway candidate every other case in this file passes
# as its own document-path argument). series_id is read from the document itself.
install_durable_doc() {
  local repo="$1" doc="$2"
  local sid
  sid="$(printf '%s' "$doc" | jq -r '.series_id')"
  mkdir -p "$repo/specs/.orchestration/slices"
  printf '%s' "$doc" >"$repo/specs/.orchestration/slices/${sid}.json"
}

# -----------------------------------------------------------------------
# D9: a candidate dropping an `open` slice's id entirely refuses locked_slice_paths (29).
# -----------------------------------------------------------------------
repo="$(make_repo)"
durable="$(base_doc | jq '.slices[1].depends_on = [] | .slices[0].state = "open" | .slices[0].request_url = "https://forge.example/pr/1"')"
install_durable_doc "$repo" "$durable"
candidate="$(base_doc | jq 'del(.slices[0]) | .slices[0].depends_on = [] | .not_landing += ["sliceA/*"]')"
printf '%s' "$candidate" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "D9: a candidate dropping an open slice's id refuses locked_slice_paths (29)" 29 locked_slice_paths
rm -rf "$repo"

# -----------------------------------------------------------------------
# D9: a candidate that redeclares a DIFFERENT paths set for a `pushed` slice it still declares
# refuses locked_slice_paths (29).
# -----------------------------------------------------------------------
repo="$(make_repo)"
durable="$(base_doc | jq '.slices[1].depends_on = [] | .slices[0].state = "pushed"')"
install_durable_doc "$repo" "$durable"
candidate="$(base_doc | jq '.slices[1].depends_on = [] | .slices[0].paths = ["sliceA/*", "notland/*"] | .not_landing = []')"
printf '%s' "$candidate" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "D9: a candidate redeclaring a pushed slice's paths refuses locked_slice_paths (29)" 29 locked_slice_paths
rm -rf "$repo"

# -----------------------------------------------------------------------
# old_path_claims (d): a re-cut candidate altering a pushed slice's old_path_claims (same
# `paths`, different old_path_claims) refuses locked_slice_paths (29) -- the old_path_claims
# counterpart of the `paths` case immediately above; old_path_claims is immutable for a locked
# slice on the same footing as `paths` (Decision D9).
# -----------------------------------------------------------------------
repo="$(make_repo)"
durable="$(base_doc | jq '.slices[1].depends_on = [] | .slices[0].state = "pushed" | .slices[0].old_path_claims = ["orphan/old.txt"]')"
install_durable_doc "$repo" "$durable"
candidate="$(base_doc | jq '.slices[1].depends_on = [] | .slices[0].old_path_claims = ["orphan/different.txt"]')"
printf '%s' "$candidate" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "old_path_claims (d): a candidate altering a pushed slice's old_path_claims refuses locked_slice_paths (29)" 29 locked_slice_paths
rm -rf "$repo"

# -----------------------------------------------------------------------
# D9: a candidate identical to the durable document (same locked paths) still passes -- no
# special case is needed; it compares equal to itself by construction.
# -----------------------------------------------------------------------
repo="$(make_repo)"
durable="$(base_doc | jq '.slices[1].depends_on = [] | .slices[0].state = "open"')"
install_durable_doc "$repo" "$durable"
printf '%s' "$durable" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
if [ "$LAST_CODE" -eq 0 ]; then
  common_test_pass "D9: a candidate identical to the durable document (same locked paths) passes check"
else
  common_test_fail "D9: identical-candidate case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# D9: a series with no prior durable document at all is an untouched no-op pass through the
# lock check.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
if [ "$LAST_CODE" -eq 0 ]; then
  common_test_pass "D9: a series with no durable document yet is an untouched no-op pass through the lock check"
else
  common_test_fail "D9: no-durable-document case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# D9 does not narrow the shipped base-move rebuild precedent: `build --only <id>` on an
# already-`open` slice still rebuilds cleanly when only its base/content move, never its
# declared paths -- the lock is on the path SET, not on rebuilding.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(doc_with_remote | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
built_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
jq '.slices |= map(if .id == "sliceA" then .state = "open" | .request_url = "https://forge.example/pr/5" else . end)' \
  "$repo/candidate.json" >"$repo/candidate.json.tmp"
mv "$repo/candidate.json.tmp" "$repo/candidate.json"
install_durable_doc "$repo" "$(cat "$repo/candidate.json")"
( cd "$repo" && git checkout -q "$BRANCH_TARGET" \
  && echo unrelated >unrelated2.txt && git add unrelated2.txt >/dev/null 2>&1 \
  && git commit -q -m "unrelated target progress (D9 base-move fixture)" >/dev/null 2>&1 \
  && git checkout -q "$BRANCH_WORK" \
  && git merge -q "$BRANCH_TARGET" -m "merge target into work (D9 base-move fixture)" >/dev/null 2>&1 \
  && git checkout -q "$BRANCH_TARGET" )
run_ss "$repo" status candidate.json
rebuild_due_setup="$(status_field "$LAST_OUT" sliceA rebuild_due)"
run_ss "$repo" build --only sliceA candidate.json
new_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
final_paths="$(jq -c '.slices[] | select(.id == "sliceA") | .paths' "$repo/candidate.json")"
orig_paths="$(printf '%s' "$doc" | jq -c '.slices[0].paths')"
if [ "$rebuild_due_setup" = "yes" ] \
  && [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceA built commit=' \
  && [ "$new_commit" != "$built_commit" ] \
  && [ "$(doc_field "$repo/candidate.json" sliceA state)" = "open" ] \
  && [ "$final_paths" = "$orig_paths" ]; then
  common_test_pass "D9 does not block the shipped base-move rebuild for an already-open slice: build --only still rebuilds cleanly, with state and declared paths unchanged"
else
  common_test_fail "D9/base-move rebuild case" "setup_rebuild_due=${rebuild_due_setup} exit=${LAST_CODE} old=${built_commit} new=${new_commit} final_paths=${final_paths} orig_paths=${orig_paths} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# Recut-shaped merged-prefix regression: once sliceA's content is genuinely merged into the
# target and the work ref is reconciled, a FRESH candidate for the same (target, work_ref) pair
# that simply omits sliceA (the normal re-cut once its milestone is closed) passes cleanly --
# its paths are absent from diff_total, and D9 never refuses the omission of a MERGED slice.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(doc_with_remote | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
( cd "$repo" && git checkout -q "$BRANCH_TARGET" \
  && mkdir -p sliceA && echo one >sliceA/f1.txt && echo one >sliceA/f2.txt \
  && git add sliceA/f1.txt sliceA/f2.txt >/dev/null 2>&1 \
  && git commit -q -m "squash merge sliceA (recut regression fixture)" >/dev/null 2>&1 \
  && git checkout -q "$BRANCH_WORK" \
  && git merge -q "$BRANCH_TARGET" -m "merge target into work (recut regression fixture)" >/dev/null 2>&1 \
  && git checkout -q "$BRANCH_TARGET" )
jq '.slices |= map(if .id == "sliceA" then .state = "merged" else . end)' \
  "$repo/candidate.json" >"$repo/candidate.json.tmp"
mv "$repo/candidate.json.tmp" "$repo/candidate.json"
install_durable_doc "$repo" "$(cat "$repo/candidate.json")"
fresh="$(base_doc | jq 'del(.slices[0]) | .slices[0].depends_on = []')"
printf '%s' "$fresh" >"$repo/candidate_fresh.json"
run_ss "$repo" check candidate_fresh.json
diff_total_fresh="$(printf '%s' "$LAST_OUT" | grep -oE 'diff_total=[0-9]+' | cut -d= -f2)"
if [ "$LAST_CODE" -eq 0 ] && [ "$diff_total_fresh" = "2" ]; then
  common_test_pass "recut-shaped merged-prefix regression: a fresh check omitting an already-merged slice passes, with its paths absent from diff_total"
else
  common_test_fail "recut-shaped merged-prefix regression" "exit=${LAST_CODE} diff_total=${diff_total_fresh} out=${LAST_OUT}"
fi
rm -rf "$repo"

# =====================================================================
# abandon's Decision D9 read-only forge reconciliation: the fail-closed case (a recorded
# request_url with no forge tool reachable on PATH still refuses abandon_open_request (33)).
# The reconciled (CLOSED/MERGED) success path needs a live or stubbed gh/glab to exercise and
# is covered by this record's own manual verification rather than a suite case, matching this
# file's existing convention of never shelling out to a real forge.
# =====================================================================

# narrow_path_without_forge_tools -- a directory containing symlinks to every external binary
# slice-series.sh's abandon subcommand needs (git, jq, mktemp, date, cat, rm, awk, grep, printf,
# seq, mkdir, sh) but deliberately EXCLUDING gh and glab, so a PATH override consisting solely
# of this directory makes the forge CLI unreachable regardless of whether the host running this
# suite actually has gh/glab installed.
narrow_path_without_forge_tools() {
  local dir
  dir="$(mktemp -d -p "$WORKDIR")"
  # Symlink every executable from the real bin directories bash/git/jq themselves resolve to
  # (rather than hand-picking individual tool names, which is exactly what broke the first
  # attempt at this helper: slice-series.sh and the lib/common.sh it sources reach for several
  # further coreutils -- dirname among them -- this test has no reason to enumerate by hand).
  # gh and glab are explicitly excluded by name, regardless of which of these directories they
  # would otherwise come from, so the forge CLI stays unreachable through this PATH.
  local srcdir bin base
  for srcdir in "$(dirname "$(command -v bash)")" "$(dirname "$(command -v git)")" "$(dirname "$(command -v jq)")"; do
    [ -d "$srcdir" ] || continue
    for bin in "$srcdir"/*; do
      base="$(basename "$bin")"
      case "$base" in
        gh | glab) continue ;;
      esac
      [ -x "$bin" ] && [ ! -e "$dir/$base" ] && ln -sf "$bin" "$dir/$base" 2>/dev/null
    done
  done
  printf '%s' "$dir"
}

repo="$(make_repo)"
doc="$(base_doc | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
jq '.slices |= map(if .id == "sliceA" then .request_url = "https://github.com/example/repo/pull/9" else . end)' \
  "$repo/candidate.json" >"$repo/candidate.json.tmp"
mv "$repo/candidate.json.tmp" "$repo/candidate.json"
narrow_path="$(narrow_path_without_forge_tools)"
bash_abs="$(command -v bash)"
# Invoked by its absolute path (a word containing "/"), so bash's own lookup never consults
# PATH at all -- only the slice-series.sh process it execs, and everything IT shells out to,
# resolves against the narrowed PATH assigned below.
LAST_OUT="$(cd "$repo" && PATH="$narrow_path" "$bash_abs" .claude/scripts/slice-series.sh abandon candidate.json 2>&1)"
LAST_CODE=$?
assert_refusal "abandon with a request_url and no forge tool on PATH still refuses abandon_open_request (33)" 33 abandon_open_request
if [ -f "$repo/candidate.json" ] && git -C "$repo" rev-parse -q --verify refs/heads/slice/s1/sliceA >/dev/null 2>&1; then
  common_test_pass "the fail-closed (no forge tool reachable) abandon refusal leaves the document and local ref intact"
else
  common_test_fail "fail-closed abandon survival case" "out=${LAST_OUT}"
fi
rm -rf "$repo" "$narrow_path"

# =====================================================================
# Static assertions: STEP 5 item 1's check-refusal branch names the blocking slice's status,
# request_url, and points at abandon (STEP 6); STEP 6 item 1 itself explains the
# close-the-request-by-hand remedy; the D9 paths-immutability-plus-reconciliation subsection
# exists in slice.md's "re-derive, never rebase" section, including the merged-drop exemption.
# =====================================================================
if grep -qF 'request_url' "$CMD" \
  && grep -qF 'run slice-series.sh abandon <path> (STEP 6)' "$CMD" \
  && grep -qF 'while any slice still carries an open request' "$CMD"; then
  common_test_pass "static check: STEP 5 item 1's check-refusal branch names request_url and points at abandon (STEP 6)"
else
  common_test_fail "static check: STEP 5 item 1's refusal text missing expected content" ""
fi

if grep -qF 'Close the request on the forge by hand first' "$CMD"; then
  common_test_pass "static check: STEP 6 item 1 names the close-the-request-by-hand remedy for abandon's open-request refusal"
else
  common_test_fail "static check: STEP 6 item 1's abandon remedy text is missing" ""
fi

if grep -qF 'immutable while still declared (Decision' "$CMD" \
  && grep -qF "\`abandon\`'s read-only forge reconciliation" "$CMD" \
  && grep -qF 'locked_slice_paths' "$CMD" \
  && grep -qF 'may be dropped by a re-cut' "$CMD"; then
  common_test_pass "static check: the D9 paths-immutability and abandon-reconciliation subsection exists in slice.md, including the merged-drop exemption"
else
  common_test_fail "static check: the D9 subsection is missing expected content" ""
fi

# =====================================================================
# Static assertion: STEP 4 states the undeclared-greenness condition explicitly, in this
# repository's phrasing (neither key declared -- the "UNVERIFIABLE" state), rather than that
# surfacing only later as a post-build exit-20 skipped-no-command report.
# =====================================================================
if grep -qF 'greenness  UNVERIFIABLE' "$CMD" \
  && grep -qF 'no verification_scope.closing_gate declared' "$CMD" \
  && grep -qF 'neither predict nor later' "$CMD"; then
  common_test_pass "static check: STEP 4 carries the undeclared-greenness-verifiability statement"
else
  common_test_fail "static check: the undeclared-greenness statement is missing from STEP 4" ""
fi

# =====================================================================
# Static assertion: STEP 4's proposal carries the per-slice predicted-gate-status report,
# invoking slice-gate-forecast.sh and printing its output as its own labeled block beside the
# table -- never folded into the `generated` bar-counting exemption line.
# =====================================================================
if grep -qF 'slice-gate-forecast.sh forecast' "$CMD" \
  && grep -qF 'predicted-gate-status forecast' "$CMD" \
  && grep -qF 'forecast   a  RED' "$CMD"; then
  common_test_pass "static check: STEP 4's proposal carries the per-slice predicted-gate-status forecast report"
else
  common_test_fail "static check: the per-slice predicted-gate-status forecast report is missing from STEP 4" ""
fi


# =====================================================================
# 655 -- declared generated_paths (document-level) excluded from ss_check_bar's lines= sum
# only. files= stays the full count; ss_print_generated_line replaces the old fixed placeholder
# with a real, zeros-shown-as-zeros disclosure. See the schema block atop slice-series.sh.
# =====================================================================

# (i) a declared generated path reduces lines and leaves files unchanged on the same fixture.
repo="$(make_repo)"
doc="$(base_doc | jq 'del(.slices[1]) | .not_landing += ["sliceB/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
files_before="$(printf '%s' "$LAST_OUT" | grep '^SLICE sliceA ' | grep -oE ' files=[0-9]+' | tr -d ' ' | cut -d= -f2)"
lines_before="$(printf '%s' "$LAST_OUT" | grep '^SLICE sliceA ' | grep -oE ' lines=[0-9]+' | tr -d ' ' | cut -d= -f2)"
doc_gen="$(printf '%s' "$doc" | jq '.generated_paths = ["sliceA/f2.txt"]')"
printf '%s' "$doc_gen" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
files_after="$(printf '%s' "$LAST_OUT" | grep '^SLICE sliceA ' | grep -oE ' files=[0-9]+' | tr -d ' ' | cut -d= -f2)"
lines_after="$(printf '%s' "$LAST_OUT" | grep '^SLICE sliceA ' | grep -oE ' lines=[0-9]+' | tr -d ' ' | cut -d= -f2)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$files_before" ] && [ "$files_after" = "$files_before" ] \
  && [ "$lines_after" -lt "$lines_before" ]; then
  common_test_pass "655: a declared generated path reduces lines and leaves files unchanged on the same fixture"
else
  common_test_fail "655 (i)" "files_before=${files_before} files_after=${files_after} lines_before=${lines_before} lines_after=${lines_after} out=${LAST_OUT}"
fi
rm -rf "$repo"

# (ii) a series declaring no generated_paths prints the 'none declared' disclosure line, and
# every existing bar row is unaffected (regression already covered by the unchanged 176-case
# baseline; this case asserts the disclosure line itself).
repo="$(make_repo)"
doc="$(base_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -qF 'not_landing_generated=none declared; every path counts toward the bar'; then
  common_test_pass "655: a series with no generated_paths declaration prints the 'none declared' disclosure line"
else
  common_test_fail "655 (ii)" "out=${LAST_OUT}"
fi
rm -rf "$repo"

# (iii) the disclosure line's count matches the number of diff paths actually excluded (two
# declared generated globs, each matching exactly one diff path).
repo="$(make_repo)"
doc="$(base_doc | jq '.generated_paths = ["sliceA/f1.txt", "sliceB/f1.txt"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -qF 'not_landing_generated=2 paths excluded from the line count'; then
  common_test_pass "655: the disclosure line's count matches the number of paths actually excluded"
else
  common_test_fail "655 (iii)" "out=${LAST_OUT}"
fi
rm -rf "$repo"

# =====================================================================
# 866 -- a pushed/open slice may gain ONE declared deletion and be re-cut in place with its
# request still open (ss_check_locked_slice_paths's narrow superset-by-deletion-only
# allowance). Every other divergence -- a path moved to a different slice, a depends_on
# change, or a retarget -- still refuses 29 exactly as before this allowance existed.
# =====================================================================

# (i) a pushed slice gaining one declared deletion passes check and build --only replaces its
# head, recording the supersession (prior_commit, paths_added, reason). Built shape: sliceA is
# pushed and built cleanly against a repository with no unclaimed deletion yet (make_repo's own
# plain fixture); only AFTER that build does the work ref advance further, deleting a
# target-only file (README.md, untouched by any slice's paths) -- the exact "missing declared
# deletion" shape the decision record's 866 bullet describes, which the re-cut below repairs by
# adding "README.md" to sliceA's own paths.
repo="$(make_repo)"
durable="$(base_doc)"
printf '%s' "$durable" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
prior_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
jq '.slices |= map(if .id == "sliceA" then .state = "pushed" | .request_url = "https://forge.example/pr/866" else . end)' \
  "$repo/candidate.json" >"$repo/candidate.json.tmp"
mv "$repo/candidate.json.tmp" "$repo/candidate.json"
install_durable_doc "$repo" "$(cat "$repo/candidate.json")"
( cd "$repo" && git checkout -q "$BRANCH_WORK" && git rm -q README.md >/dev/null 2>&1 \
  && git commit -q -m "drop a target-only file (866 fixture: a later revision deletes it)" >/dev/null 2>&1 \
  && git checkout -q "$BRANCH_TARGET" )
candidate="$(cat "$repo/candidate.json" | jq '.slices[0].paths += ["README.md"]')"
printf '%s' "$candidate" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
check_code="$LAST_CODE"
run_ss "$repo" build --only sliceA candidate.json
build_code="$LAST_CODE"
new_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
supersession_prior="$(jq -r '.slices[] | select(.id == "sliceA") | .supersession.prior_commit // empty' "$repo/candidate.json")"
supersession_added="$(jq -c '.slices[] | select(.id == "sliceA") | .supersession.paths_added // []' "$repo/candidate.json")"
if [ "$check_code" -eq 0 ] && [ "$build_code" -eq 0 ] \
  && [ "$new_commit" != "$prior_commit" ] \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceA built commit=' \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceA supersession recorded prior_commit=' \
  && [ "$supersession_prior" = "$prior_commit" ] \
  && [ "$supersession_added" = '["README.md"]' ]; then
  common_test_pass "866: a pushed slice gaining one declared deletion passes check and build --only replaces its head, recording the supersession"
else
  common_test_fail "866 (i)" "check_code=${check_code} build_code=${build_code} prior=${prior_commit} new=${new_commit} supersession_prior=${supersession_prior} supersession_added=${supersession_added} out=${LAST_OUT}"
fi
rm -rf "$repo"

# (ii) moving a path between slices (dropped from the locked slice's own set, even though a
# sibling slice gains it) still refuses 29 -- the allowance is a superset only, never a swap.
repo="$(make_repo)"
durable="$(base_doc | jq '.slices[0].state = "pushed" | .slices[0].request_url = "https://forge.example/pr/1" | .slices[1].depends_on = []')"
install_durable_doc "$repo" "$durable"
candidate="$(base_doc | jq '.slices[0].paths = [] | .slices[1].paths += ["sliceA/*"] | .slices[1].depends_on = []')"
printf '%s' "$candidate" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "866 (ii): moving a path from a pushed slice to a sibling slice still refuses locked_slice_paths (29)" 29 locked_slice_paths
rm -rf "$repo"

# (iii) a depends_on change on a pushed slice still refuses 29 (866 extends the lock to
# depends_on on the same footing as paths/old_path_claims).
repo="$(make_repo)"
durable="$(base_doc | jq '.slices[1].state = "pushed" | .slices[1].request_url = "https://forge.example/pr/2"')"
install_durable_doc "$repo" "$durable"
candidate="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$candidate" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "866 (iii): a depends_on change on a pushed slice still refuses locked_slice_paths (29)" 29 locked_slice_paths
rm -rf "$repo"

# (iv) a retarget (document-level target change) while a slice is pushed/open still refuses 29.
repo="$(make_repo)"
durable="$(base_doc | jq '.slices[0].state = "pushed" | .slices[0].request_url = "https://forge.example/pr/3" | .slices[1].depends_on = []')"
install_durable_doc "$repo" "$durable"
candidate="$(base_doc | jq --arg r "$REMOTE_NAME" '.target.remote = $r | .slices[1].depends_on = []')"
printf '%s' "$candidate" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "866 (iv): a retarget while a slice is pushed/open still refuses locked_slice_paths (29)" 29 locked_slice_paths
rm -rf "$repo"

# (v) the CI tracker reports the pre-repair verdict stale after the re-cut moves `commit` --
# this follows from sct_cmd_check's existing local head_sha-versus-current-commit comparison
# and needs no new code in slice-ci-tracker.sh itself. Same corrected fixture shape as (i): the
# unclaimed deletion is introduced only AFTER the first (pre-repair) build has already recorded
# its tracker entry.
repo="$(make_repo)"
install_sct_script "$repo"
durable="$(base_doc)"
printf '%s' "$durable" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
pre_repair_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
jq '.slices |= map(if .id == "sliceA" then .state = "pushed" | .request_url = "https://forge.example/pr/866v" else . end)' \
  "$repo/candidate.json" >"$repo/candidate.json.tmp"
mv "$repo/candidate.json.tmp" "$repo/candidate.json"
install_durable_doc "$repo" "$(cat "$repo/candidate.json")"
( cd "$repo" && bash .claude/scripts/slice-ci-tracker.sh record candidate.json sliceA "https://forge.example/pr/866v" "$pre_repair_commit" >/dev/null 2>&1 )
( cd "$repo" && git checkout -q "$BRANCH_WORK" && git rm -q README.md >/dev/null 2>&1 \
  && git commit -q -m "drop a target-only file (866 fixture: a later revision deletes it)" >/dev/null 2>&1 \
  && git checkout -q "$BRANCH_TARGET" )
candidate="$(cat "$repo/candidate.json" | jq '.slices[0].paths += ["README.md"]')"
printf '%s' "$candidate" >"$repo/candidate.json"
( cd "$repo" && bash .claude/scripts/slice-series.sh build --only sliceA candidate.json >/dev/null 2>&1 )
sct_out="$(cd "$repo" && bash .claude/scripts/slice-ci-tracker.sh check candidate.json 2>&1)"
if printf '%s' "$sct_out" | grep -q '^CI sliceA stale'; then
  common_test_pass "866 (v): the CI tracker reports the pre-repair verdict stale after the re-cut moves commit"
else
  common_test_fail "866 (v)" "sct_out=${sct_out}"
fi
rm -rf "$repo"

# (vi) static: no bare `git push --force` (as distinct from `--force-with-lease`) appears in
# either slice-series.sh (already disallowed any `git push` at all, re-asserted here as part of
# this named static check) or commands/slice.md.
bare_force_hits="$(grep -nE -- '--force($|[^-])' "$SS" "$CMD" 2>/dev/null | grep -v -- '--force-with-lease' || true)"
if [ -z "$bare_force_hits" ]; then
  common_test_pass "866 (vi): static check: no bare git push --force (distinct from --force-with-lease) appears in slice-series.sh or commands/slice.md"
else
  common_test_fail "866 (vi): static check: found a bare --force occurrence" "$bare_force_hits"
fi

# (vii) static: STEP 4d (the dedicated repair arm) no longer exists -- the superset-by-
# deletion-only re-cut it used to drive is now admitted automatically by STEP 5's generic
# check-passes path (D9's closing-section note), and --force-with-lease still survives in
# STEP 6's rebuild-due handling.
if ! grep -q '^### STEP 4d:' "$CMD" \
  && grep -qF -- '--force-with-lease' "$CMD" \
  && grep -qF 'no dedicated arm is needed' "$CMD"; then
  common_test_pass "866 (vii): static check: STEP 4d is gone; the superset-by-deletion-only re-cut is admitted automatically by STEP 5, and --force-with-lease survives in STEP 6"
else
  common_test_fail "866 (vii): static check: STEP 4d still present, or the automatic-admission note / --force-with-lease is missing" ""
fi

# =====================================================================
# 880 -- commit-cut schema, mode branching, and check-time refusals: a slice naming a
# completion commit (`cut_commit`) in place of `paths` never participates in the per-path
# partition (ss_check_cut_commit_mode / ss_check_assignment_and_globs /
# ss_check_no_unclaimed_deletions), gets its own chained bar measurement (ss_check_bar), and is
# validated for ancestry/ordering/mixing before `check` ever reaches the partition at all. Only
# `check`-level behavior is exercised here -- `build` cannot yet materialize a commit-cut slice's
# own tree until the next phase lands the build primitive; see that phase's own fixtures for the
# built-tree assertions.
# =====================================================================

# make_repo_with_shared_commits -- a target/work-ref pair carrying TWO commits on the work
# branch, each touching shared/common.txt (a file no per-path partition can divide between two
# path-grain slices) alongside its own milestone-private file. Prints THREE space-separated
# tokens -- the repo path, then the two milestone commit shas -- rather than setting caller-side
# variables as a side effect: this function always runs inside a `$(...)` command substitution
# subshell, so a plain (non-`local`) assignment inside it is invisible to the caller once that
# subshell exits. Callers read all three with `read -r repo m1 m2 <<<"$(make_repo_with_shared_commits)"`.
make_repo_with_shared_commits() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  mkdir -p "$d/shared"
  echo s1 >"$d/shared/common.txt"
  git -C "$d" add README.md shared >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA"
  echo a1 >"$d/sliceA/a.txt"
  echo s2 >"$d/shared/common.txt"
  git -C "$d" add sliceA shared >/dev/null 2>&1
  git -C "$d" commit -q -m "milestone1 commit" >/dev/null 2>&1
  local m1_sha
  m1_sha="$(git -C "$d" rev-parse HEAD)"
  mkdir -p "$d/sliceB"
  echo b1 >"$d/sliceB/b.txt"
  echo s3 >"$d/shared/common.txt"
  git -C "$d" add sliceB shared >/dev/null 2>&1
  git -C "$d" commit -q -m "milestone2 commit" >/dev/null 2>&1
  local m2_sha
  m2_sha="$(git -C "$d" rev-parse HEAD)"
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s %s %s' "$d" "$m1_sha" "$m2_sha"
}

# commit_cut_doc <m1> <m2> -- a two-slice commit-cut document over make_repo_with_shared_commits'
# own fixture, each slice naming one milestone commit in place of `paths`.
commit_cut_doc() {
  local m1="$1" m2="$2"
  cat <<EOF
{
  "series_id": "s2",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "m1", "title": "M1", "cut_commit": "${m1}", "depends_on": [], "over_bar_reason": "", "state": "proposed"},
    {"id": "m2", "title": "M2", "cut_commit": "${m2}", "depends_on": [], "over_bar_reason": "", "state": "proposed"}
  ]
}
EOF
}

# (i) a two-milestone commit-cut document over a shared-file fixture passes check without
# reaching 23/24/25, with a chained per-slice bar measurement.
read -r repo M1_SHA M2_SHA <<<"$(make_repo_with_shared_commits)"
doc="$(commit_cut_doc "$M1_SHA" "$M2_SHA")"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^OK$' \
  && printf '%s' "$LAST_OUT" | grep -q '^assigned=0 unassigned=0 in_two_slices=0 not_landing=0$' \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE m1 files=2 lines=2 ' \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE m2 files=2 lines=2 '; then
  common_test_pass "880: a two-milestone commit-cut document over a shared-file fixture passes check without reaching 23/24/25, with a chained bar measurement"
else
  common_test_fail "880 (i)" "out=${LAST_OUT}"
fi
rm -rf "$repo"

# (ii) an off-history cut_commit is refused by its own named reason and exit code.
read -r repo M1_SHA M2_SHA <<<"$(make_repo_with_shared_commits)"
( cd "$repo" && git checkout -q --orphan off_hist_branch >/dev/null 2>&1 \
  && git rm -rf . >/dev/null 2>&1 && echo orphan >o.txt && git add o.txt >/dev/null 2>&1 \
  && git commit -q -m orphan >/dev/null 2>&1 )
off_history_sha="$(cd "$repo" && git rev-parse off_hist_branch)"
( cd "$repo" && git checkout -q "$BRANCH_TARGET" >/dev/null 2>&1 )
doc="$(commit_cut_doc "$off_history_sha" "$M2_SHA")"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "880 (ii): an off-history cut_commit is refused by its own name and code" 37 cut_commit_off_history
rm -rf "$repo"

# (iii) an out-of-order pair (document order disagrees with ancestry) is refused by its own
# named reason and exit code.
read -r repo M1_SHA M2_SHA <<<"$(make_repo_with_shared_commits)"
doc="$(commit_cut_doc "$M2_SHA" "$M1_SHA")"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "880 (iii): an out-of-order commit-cut pair is refused by its own name and code" 38 cut_commit_out_of_order
rm -rf "$repo"

# (iv) a mixed path-grain/commit-cut document is refused by its own named reason and exit code
# -- one slice declaring both fields.
read -r repo M1_SHA M2_SHA <<<"$(make_repo_with_shared_commits)"
doc="$(commit_cut_doc "$M1_SHA" "$M2_SHA" | jq '.slices[0].paths = ["sliceA/*"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "880 (iv): a slice declaring both cut_commit and paths is refused by its own name and code" 39 mixed_series_cut_commit
rm -rf "$repo"

# (v) a document mixing one cut_commit-bearing slice with one paths-bearing slice (as distinct
# from (iv)'s single-slice case) is also refused by the same named reason and code.
read -r repo M1_SHA M2_SHA <<<"$(make_repo_with_shared_commits)"
doc="$(commit_cut_doc "$M1_SHA" "$M2_SHA" | jq '.slices[1] = {"id": "pathgrain", "title": "P", "paths": ["sliceB/*"], "depends_on": [], "over_bar_reason": "", "state": "proposed"}')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "880 (v): a document mixing a cut_commit slice with a paths slice is refused by its own name and code" 39 mixed_series_cut_commit
rm -rf "$repo"

# (vi) a `cut_commit` change on a pushed slice refuses 29, on the same footing as `paths`.
read -r repo M1_SHA M2_SHA <<<"$(make_repo_with_shared_commits)"
durable="$(commit_cut_doc "$M1_SHA" "$M2_SHA" | jq '.slices[0].state = "pushed" | .slices[0].request_url = "https://forge.example/pr/880"')"
install_durable_doc "$repo" "$durable"
candidate="$(printf '%s' "$durable" | jq --arg m2 "$M2_SHA" '.slices[0].cut_commit = $m2')"
printf '%s' "$candidate" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
assert_refusal "880 (vi): a cut_commit change on a pushed slice refuses locked_slice_paths (29)" 29 locked_slice_paths
rm -rf "$repo"

# (vii) an unfinished-milestone disclosure line is printed, naming the member whose task is not
# yet terminal, when a cut_commit slice's id resolves to a roadmap_milestones entry.
read -r repo M1_SHA M2_SHA <<<"$(make_repo_with_shared_commits)"
mkdir -p "$repo/specs/archive"
cat >"$repo/specs/state.json" <<EOF
{
  "active_projects": [
    {"project_number": 501, "title": "member one", "status": "implementing"},
    {"project_number": 502, "title": "member two", "status": "completed"}
  ],
  "roadmap_milestones": [
    {"id": "m1", "title": "Milestone One", "aim": "x", "gate": "y", "batches": [{"task_ids": [501, 502]}]}
  ]
}
EOF
doc="$(commit_cut_doc "$M1_SHA" "$M2_SHA")"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -qF 'unfinished_milestone=m1 members_not_terminal=501'; then
  common_test_pass "880 (vii): an unfinished-milestone disclosure line names the not-yet-terminal member, and excludes the completed one"
else
  common_test_fail "880 (vii)" "out=${LAST_OUT}"
fi
rm -rf "$repo"

# (viii) a path-grain-only document's printed counts are byte-identical to the pre-phase
# output -- ss_check_cut_commit_mode and the SS_ANY_CUT_COMMIT guards are a true no-op for
# every document that declares no cut_commit field at all.
repo="$(make_repo)"
doc="$(base_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^diff_total=4$' \
  && printf '%s' "$LAST_OUT" | grep -q '^assigned=3 unassigned=0 in_two_slices=0 not_landing=1$' \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceA files=2 lines=2 ' \
  && printf '%s' "$LAST_OUT" | grep -q '^SLICE sliceB files=1 lines=1 '; then
  common_test_pass "880 (viii): a path-grain-only document's printed counts are unaffected by the commit-cut addition"
else
  common_test_fail "880 (viii)" "out=${LAST_OUT}"
fi
rm -rf "$repo"

# =====================================================================
# 880 -- the commit-cut tree primitive and build path: ss_cut_commit_tree beside
# ss_overlay_slice_tree, and ss_cmd_build's own positional chaining among cut_commit-bearing
# ids (SS_CUT_IDS, never depends_on-driven). `build --only <id>` cases reuse the same
# make_repo_with_shared_commits / commit_cut_doc fixtures Phase 2 introduced.
# =====================================================================

# (i) on the two-milestone shared-file fixture, build produces two slice commits whose trees
# each equal the named commit's tree less the not-landing set (there is none declared here, so
# each tree equals the named commit's own tree exactly), verified by tree object id against an
# independently-resolved expected tree -- never a path listing.
read -r repo M1_SHA M2_SHA <<<"$(make_repo_with_shared_commits)"
doc="$(commit_cut_doc "$M1_SHA" "$M2_SHA")"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
build_code="$LAST_CODE"
m1_commit="$(doc_field "$repo/candidate.json" m1 commit)"
m2_commit="$(doc_field "$repo/candidate.json" m2 commit)"
m1_tree="$(git -C "$repo" rev-parse "${m1_commit}^{tree}" 2>/dev/null)"
m2_tree="$(git -C "$repo" rev-parse "${m2_commit}^{tree}" 2>/dev/null)"
expected_m1_tree="$(git -C "$repo" rev-parse "${M1_SHA}^{tree}" 2>/dev/null)"
expected_m2_tree="$(git -C "$repo" rev-parse "${M2_SHA}^{tree}" 2>/dev/null)"
m2_parent="$(git -C "$repo" log --format=%P -1 "$m2_commit" 2>/dev/null)"
if [ "$build_code" -eq 0 ] \
  && [ -n "$m1_tree" ] && [ "$m1_tree" = "$expected_m1_tree" ] \
  && [ -n "$m2_tree" ] && [ "$m2_tree" = "$expected_m2_tree" ] \
  && [ "$m2_parent" = "$m1_commit" ] \
  && [ "$(doc_field "$repo/candidate.json" m2 base_slice)" = "m1" ]; then
  common_test_pass "880: build produces two commit-cut slice commits whose trees each equal the named commit's own tree, with m2 chained onto m1's built commit"
else
  common_test_fail "880 build (i)" "build_code=${build_code} m1_tree=${m1_tree} expected=${expected_m1_tree} m2_tree=${m2_tree} expected=${expected_m2_tree} m2_parent=${m2_parent} m1_commit=${m1_commit}"
fi

# (ii) a branch merged before the cut is an ancestor of the built slice commit -- follows from
# the cut tree (m1's built commit's parent is the target, which make_repo_with_shared_commits'
# own branch point already is an ancestor of), asserted directly rather than re-derived.
if git -C "$repo" merge-base --is-ancestor "$m1_commit" "$m2_commit" 2>/dev/null; then
  common_test_pass "880: m1's built commit is an ancestor of m2's built commit (the ordering the chain enforces)"
else
  common_test_fail "880 build (ii)" "m1_commit=${m1_commit} m2_commit=${m2_commit}"
fi

# (iii) merging the landed result back leaves specs/** intact -- the standing not_landing
# exclusion holds through the commit-cut primitive's own --force-remove arm, same as the
# overlay primitive. Add a specs/** path to the work ref, cut a milestone past it, and confirm
# it never lands.
read -r repo2 N1_SHA _N2_SHA <<<"$(make_repo_with_shared_commits)"
( cd "$repo2" && git checkout -q "$BRANCH_WORK" >/dev/null 2>&1 \
  && mkdir -p specs/999_scratch && echo note >specs/999_scratch/note.md \
  && git add specs >/dev/null 2>&1 \
  && git commit -q -m "task artifact (never lands)" >/dev/null 2>&1 )
N3_SHA="$(cd "$repo2" && git rev-parse HEAD)"
( cd "$repo2" && git checkout -q "$BRANCH_TARGET" >/dev/null 2>&1 )
doc2="$(commit_cut_doc "$N1_SHA" "$N3_SHA")"
printf '%s' "$doc2" >"$repo2/candidate.json"
run_ss "$repo2" build candidate.json
build2_code="$LAST_CODE"
n2_commit="$(doc_field "$repo2/candidate.json" m2 commit)"
if [ "$build2_code" -eq 0 ] && [ -n "$n2_commit" ] \
  && ! git -C "$repo2" ls-tree -r "$n2_commit" --name-only | grep -q '^specs/'; then
  common_test_pass "880: merging the landed result back leaves specs/** intact -- the standing not_landing exclusion holds through the commit-cut primitive"
else
  common_test_fail "880 build (iii)" "build2_code=${build2_code} n2_commit=${n2_commit} tree=$(git -C "$repo2" ls-tree -r "$n2_commit" --name-only 2>/dev/null)"
fi

# (iv) git status --porcelain in the fixture repository is unchanged across the build (HEAD,
# index, and working tree untouched), and the static no-push/no-forge-write assertions still
# pass (re-asserted at the top of this file and unaffected by this addition).
status_before="$(git -C "$repo" status --porcelain)"
run_ss "$repo" build candidate.json
status_after="$(git -C "$repo" status --porcelain)"
if [ "$status_before" = "$status_after" ]; then
  common_test_pass "880: git status --porcelain is unchanged across a commit-cut build (HEAD, index, working tree untouched)"
else
  common_test_fail "880 build (iv)" "before=[${status_before}] after=[${status_after}]"
fi

# (iv-b) status resolves a commit-cut slice's base positionally, as build chained it: the
# non-first slice of a freshly built chain is due no rebuild, and a predecessor recorded at
# another commit makes one due.
run_ss "$repo" status candidate.json
cut_fresh="$(status_field "$LAST_OUT" m2 rebuild_due)/$(status_field "$LAST_OUT" m2 base_slice)"
jq --arg c "$M1_SHA" '(.slices[] | select(.id == "m1") | .commit) = $c' "$repo/candidate.json" >"$repo/moved.json"
run_ss "$repo" status moved.json
if [ "$cut_fresh" = "no/m1" ] && [ "$(status_field "$LAST_OUT" m2 rebuild_due)" = "yes" ]; then
  common_test_pass "880: status reports no rebuild due on the non-first slice of a freshly built commit-cut chain, and one due once its predecessor's recorded commit moved"
else
  common_test_fail "880 build (iv-b)" "fresh=${cut_fresh} out=${LAST_OUT}"
fi
rm -rf "$repo" "$repo2"

# (v) build --only <id> materializes exactly one commit-cut slice, chaining onto the OTHER
# slice's already-recorded (not rebuilt-this-invocation) commit via the fallback read of its
# .commit field, and leaves that other slice's own recorded fields byte-identical.
read -r repo O1_SHA O2_SHA <<<"$(make_repo_with_shared_commits)"
doc="$(commit_cut_doc "$O1_SHA" "$O2_SHA")"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build --only m1 candidate.json
only1_code="$LAST_CODE"
m2_before_fields="$(jq -c '.slices[] | select(.id == "m2")' "$repo/candidate.json")"
m1_commit_only="$(doc_field "$repo/candidate.json" m1 commit)"
run_ss "$repo" build --only m2 candidate.json
only2_code="$LAST_CODE"
m2_base_slice_only="$(doc_field "$repo/candidate.json" m2 base_slice)"
m2_base_commit_only="$(doc_field "$repo/candidate.json" m2 base_commit)"
if [ "$only1_code" -eq 0 ] && [ "$only2_code" -eq 0 ] \
  && [ "$m2_base_slice_only" = "m1" ] && [ "$m2_base_commit_only" = "$m1_commit_only" ] \
  && printf '%s' "$m2_before_fields" | grep -q '"state":"proposed"'; then
  common_test_pass "880: build --only materializes exactly one commit-cut slice at a time, chaining the second onto the first's already-recorded commit via the fallback read"
else
  common_test_fail "880 build (v)" "only1_code=${only1_code} only2_code=${only2_code} m2_base_slice=${m2_base_slice_only} m2_base_commit=${m2_base_commit_only} m1_commit=${m1_commit_only} m2_before=${m2_before_fields}"
fi
rm -rf "$repo"

# =====================================================================
# Decision D4: commit-range division, built on top of the 880 cut_commit primitive, is now the
# DEFAULT drafting grain in STEP 4 -- never a special branch reached only when path-grain
# partitioning fails. Static assertions only -- this is prose documentation for
# the user-invoked command, not code this suite drives end to end.
# =====================================================================

step4_div_line="$(grep -n '^### STEP 4: ' "$CMD" | head -1 | cut -d: -f1 || true)"
step5_div_line="$(grep -n '^### STEP 5: ' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$step4_div_line" ] && [ -n "$step5_div_line" ]; then
  step4_div_body="$(sed -n "${step4_div_line},$((step5_div_line - 1))p" "$CMD")"
else
  step4_div_body=""
fi

if printf '%s\n' "$step4_div_body" | grep -qF 'Resolve the unit set' \
  && printf '%s\n' "$step4_div_body" | grep -qF 'commit-range division is the default grain' \
  && printf '%s\n' "$step4_div_body" | grep -qF 'mixed_series_cut_commit'; then
  common_test_pass "880/D4: STEP 4's unit-set walk sets cut_commit by default and still names the mixed_series_cut_commit refusal"
else
  common_test_fail "880/D4: commit-range default drafting static check" ""
fi

unfinished_block_line="$(grep -n 'unfinished_milestone=<id> members_not_terminal' "$CMD" | head -1 | cut -d: -f1 || true)"
approve_question_line="$(grep -n '"question": "Approve this division?"' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$unfinished_block_line" ] && [ -n "$approve_question_line" ] && [ "$unfinished_block_line" -lt "$approve_question_line" ] \
  && printf '%s\n' "$step4_div_body" | grep -qF 'a disclosure, never a refusal'; then
  common_test_pass "880/D4: the unfinished-milestone disclosure prints strictly above the approve question, as a disclosure never a refusal"
else
  common_test_fail "880/D4: unfinished-milestone disclosure static check" "unfinished_line=${unfinished_block_line} approve_line=${approve_question_line}"
fi

if grep -qF "boundary is that" "$CMD" \
  && grep -qF 'subtraction over `paths`' "$CMD"; then
  common_test_pass "880/D4: the proposal table's commit-cut row carries the boundary statement (named commit's tree, not a path declaration)"
else
  common_test_fail "880/D4: proposal-table boundary statement static check" ""
fi

# No literal branch or remote name in STEP 4's own body (the step uses only
# <target>/\${work_ref}/<id>/<commit> placeholders, consistent with the rest of the file).
cut_commit_section_literal_hits="$(printf '%s\n' "$step4_div_body" \
  | grep -nE "\b(${BRANCH_TARGET}|${BRANCH_WORK}|${REMOTE_NAME})\b" || true)"
if [ -z "$cut_commit_section_literal_hits" ]; then
  common_test_pass "880/D4: no literal branch or remote name appears in STEP 4's division body"
else
  common_test_fail "880/D4: literal name found in STEP 4's division body" "$cut_commit_section_literal_hits"
fi

# Re-asserted, SCOPED to STEP 4's own body (never the whole file: STEP 7 legitimately carries
# gh/glab forge-write invocations elsewhere in commands/slice.md, "the only place a forge call
# appears" by that step's own title) -- STEP 4's division text introduces no forge-write or
# bare-force invocation of its own.
cmd_forbidden_hits="$(printf '%s\n' "$step4_div_body" | grep -nE '\bgit[[:space:]]+push\b|\bgh[[:space:]]+(pr[[:space:]]+(create|close|edit|merge|review|comment)|api)\b|\bglab[[:space:]]+mr[[:space:]]+(create|close|edit|update|merge|approve)\b' || true)"
cmd_bare_force_hits="$(printf '%s\n' "$step4_div_body" | grep -nE -- '--force($|[^-])' | grep -v -- '--force-with-lease' || true)"
if [ -z "$cmd_forbidden_hits" ] && [ -z "$cmd_bare_force_hits" ]; then
  common_test_pass "880/D4: STEP 4's division text introduces no forge-write or bare-force invocation of its own"
else
  common_test_fail "880: forge-write/bare-force re-assertion" "forbidden=${cmd_forbidden_hits} bare_force=${cmd_bare_force_hits}"
fi

# =====================================================================
# reconcile: bring the slice and milestone layers up to date before anything reads them.
# =====================================================================

# install_reconcile_milestone_state <repo> [--second-member-open] -- seeds <repo>/specs/state.json
# with one roadmap_milestones entry (id "m1", matching make_reconcile_repo's own slice id) and a
# fresh <repo>/specs/archive/state.json (empty, present only so the archive-slurp path has a
# real, parseable file to open). Default: one declared member (501, status completed) -- the
# all-terminal case a landed slice's milestone should close on. --second-member-open adds a
# second declared member (502, status planned) -- the member union is no longer all-terminal
# even though m1's own slice content still matches the target, so the milestone must stay open.
install_reconcile_milestone_state() {
  local d="$1" second_open="${2:-}"
  mkdir -p "$d/specs" "$d/specs/archive"
  echo '{}' >"$d/specs/archive/state.json"
  if [ "$second_open" = "--second-member-open" ]; then
    cat >"$d/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 501, "title": "Reconcile fixture member, done", "status": "completed"},
    {"project_number": 502, "title": "Reconcile fixture member, still open", "status": "planned"}
  ],
  "roadmap_milestones": [
    {
      "id": "m1",
      "title": "Reconcile Fixture Milestone",
      "progress": {"status": "planned"},
      "review": {"state": "none"},
      "batches": [{"task_ids": [501, 502]}]
    }
  ]
}
EOF
  else
    cat >"$d/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 501, "title": "Reconcile fixture member, done", "status": "completed"}
  ],
  "roadmap_milestones": [
    {
      "id": "m1",
      "title": "Reconcile Fixture Milestone",
      "progress": {"status": "planned"},
      "review": {"state": "none"},
      "batches": [{"task_ids": [501]}]
    }
  ]
}
EOF
  fi
}

# make_reconcile_repo -- a sandbox shaped for the reconcile fixtures below: one slice "m1" (an
# id chosen to match install_reconcile_milestone_state's milestone id -- the milestone-grain
# model, one slice id equal to the milestone id it was cut from) built on $BRANCH_WORK, its
# content landed directly on $BRANCH_TARGET by a fresh, unrelated commit with byte-identical
# content -- the same squash-recognition pattern the existing "a slice merged by squash" case
# above already uses (no shared commit history, content only) -- and a durable series document
# at specs/.orchestration/slices/s1.json still recording slice "m1" as "open". Installs the
# reconcile scripts (install_reconcile_scripts) alongside the ordinary install_scripts copies,
# and leaves the sandbox checked out on $BRANCH_WORK: the realistic /slice posture, since
# `reconcile` keeps only a document whose resolved work_ref commit equals the CURRENT checkout,
# and the work branch is where /slice always runs from.
make_reconcile_repo() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  install_reconcile_scripts "$d"
  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceM"
  echo one >"$d/sliceM/f1.txt"
  git -C "$d" add sliceM >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  local featwork_commit
  featwork_commit="$(git -C "$d" rev-parse "$BRANCH_WORK")"
  git -C "$d" update-ref "refs/heads/slice/s1/m1" "$featwork_commit"

  git -C "$d" checkout -q "$BRANCH_TARGET"
  mkdir -p "$d/sliceM"
  echo one >"$d/sliceM/f1.txt"
  git -C "$d" add sliceM >/dev/null 2>&1
  git -C "$d" commit -q -m "squash land m1" >/dev/null 2>&1

  mkdir -p "$d/specs/.orchestration/slices"
  cat >"$d/specs/.orchestration/slices/s1.json" <<EOF
{
  "series_id": "s1",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "m1", "title": "Reconcile Fixture Milestone", "paths": ["sliceM/*"], "depends_on": [], "over_bar_reason": "", "state": "open", "ref": "refs/heads/slice/s1/m1"}
  ]
}
EOF

  git -C "$d" checkout -q "$BRANCH_WORK"
  printf '%s' "$d"
}

# -----------------------------------------------------------------------
# reconcile: a fixture series whose slice content is on the target is marked merged and its
# fully-terminal milestone closed by one invocation, with specs/ROADMAP.md regenerated and the
# milestone no longer rendered.
# -----------------------------------------------------------------------
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
run_ss "$repo" reconcile
reconcile_slice_line="$(printf '%s' "$LAST_OUT" | grep -F "SLICE s1 m1 marked merged" || true)"
reconcile_landed_line="$(printf '%s' "$LAST_OUT" | grep -F "MILESTONE m1 landed on " || true)"
reconcile_milestone_line="$(printf '%s' "$LAST_OUT" | grep -F "MILESTONE m1 closed" || true)"
reconcile_doc_state="$(jq -r '.slices[0].state' "$repo/specs/.orchestration/slices/s1.json" 2>/dev/null)"
reconcile_progress_status="$(jq -r '.roadmap_milestones[0].progress.status' "$repo/specs/state.json" 2>/dev/null)"
reconcile_review_state="$(jq -r '.roadmap_milestones[0].review.state // "none"' "$repo/specs/state.json" 2>/dev/null)"
reconcile_landed_count="$(jq -r '.roadmap_milestones[0].landed // [] | length' "$repo/specs/state.json" 2>/dev/null)"
# This repository declares no landing_lines (make_reconcile_repo/install_reconcile_milestone_state
# write no .claude-extensions.json), so reconcile's close conjunct is SKIPPED and the milestone
# closes exactly as before this mechanism existed -- the one difference being the landing is now
# recorded via landed[] rather than review = {"state": "merged", ...}, which reconcile no longer
# writes at all (its value stays in the enum only for a store already carrying it).
if [ "$LAST_CODE" -eq 0 ] && [ -n "$reconcile_slice_line" ] && [ -n "$reconcile_landed_line" ] \
  && [ -n "$reconcile_milestone_line" ] \
  && [ "$reconcile_doc_state" = "merged" ] && [ "$reconcile_progress_status" = "closed" ] \
  && [ "$reconcile_review_state" = "none" ] && [ "$reconcile_landed_count" = "1" ] \
  && [ -f "$repo/specs/ROADMAP.md" ] && ! grep -qF "Reconcile Fixture Milestone" "$repo/specs/ROADMAP.md"; then
  common_test_pass "reconcile: a squash-landed slice is marked merged and its fully-terminal milestone is closed (progress.status, landed[], no review write) by one invocation, with ROADMAP.md regenerated and the milestone no longer rendered"
else
  common_test_fail "reconcile: squash-land + close case" "exit=${LAST_CODE} out=${LAST_OUT} doc_state=${reconcile_doc_state} progress=${reconcile_progress_status} review=${reconcile_review_state} landed_count=${reconcile_landed_count}"
fi

# -----------------------------------------------------------------------
# reconcile: a second invocation reports nothing stale and leaves specs/state.json and
# specs/ROADMAP.md byte-identical -- no write, not merely no net change.
# -----------------------------------------------------------------------
state_before="$(cat "$repo/specs/state.json")"
roadmap_before="$(cat "$repo/specs/ROADMAP.md")"
doc_before="$(cat "$repo/specs/.orchestration/slices/s1.json")"
run_ss "$repo" reconcile
state_after="$(cat "$repo/specs/state.json")"
roadmap_after="$(cat "$repo/specs/ROADMAP.md")"
doc_after="$(cat "$repo/specs/.orchestration/slices/s1.json")"
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "RECONCILE nothing stale" ] \
  && [ "$state_before" = "$state_after" ] && [ "$roadmap_before" = "$roadmap_after" ] \
  && [ "$doc_before" = "$doc_after" ]; then
  common_test_pass "reconcile: a second invocation prints the nothing-stale line and leaves state.json, ROADMAP.md, and the series document byte-identical"
else
  common_test_fail "reconcile: second-invocation no-op case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# reconcile (931): a repository declaring TWO landing_lines. Landing on one declared line
# records landed[] and does NOT close the milestone (one of two declared lines still unlanded);
# specs/ROADMAP.md still shows it. Landing on the second line too closes it, and it leaves the
# rendered file.
# -----------------------------------------------------------------------
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
cat >"$repo/.claude-extensions.json" <<EOF
{"landing_lines": [
  {"id": "dev", "remote": "", "branch": "${BRANCH_TARGET}", "mode": "squash"},
  {"id": "release", "remote": "", "branch": "${BRANCH_TARGET}2", "mode": "pr"}
]}
EOF
run_ss "$repo" reconcile
rc_landed_line="$(printf '%s' "$LAST_OUT" | grep -F "MILESTONE m1 landed on dev" || true)"
rc_closed_line="$(printf '%s' "$LAST_OUT" | grep -F "MILESTONE m1 closed" || true)"
rc_status_one="$(jq -r '.roadmap_milestones[0].progress.status' "$repo/specs/state.json")"
rc_landed_one="$(jq -c '.roadmap_milestones[0].landed' "$repo/specs/state.json")"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$rc_landed_line" ] && [ -z "$rc_closed_line" ] \
  && [ "$rc_status_one" = "planned" ] \
  && [ "$rc_landed_one" = '[{"line":"dev","target":"/'"${BRANCH_TARGET}"'","series":"s1","at":"'"$(common_timestamp_date 2>/dev/null || date -u +%Y-%m-%d)"'"}]' ] \
  && [ -f "$repo/specs/ROADMAP.md" ] && grep -qF "Reconcile Fixture Milestone" "$repo/specs/ROADMAP.md"; then
  common_test_pass "reconcile (two declared lines): landing on dev records landed[] without closing, and ROADMAP.md still shows the milestone"
else
  common_test_fail "reconcile two-line landing-without-closing case" "exit=${LAST_CODE} out=${LAST_OUT} status=${rc_status_one} landed=${rc_landed_one}"
fi

# Build and land the SECOND declared line (release) against a second target branch, from the
# SAME work ref -- this is also DONE WHEN clause 1's own coexistence proof, reused here rather
# than re-derived, since a second series against a second target from the same work ref is
# exactly what this phase's own reconcile consumer needs to exercise.
git -C "$repo" branch "${BRANCH_TARGET}2" "$BRANCH_TARGET"
git -C "$repo" checkout -q "${BRANCH_TARGET}2"
mkdir -p "$repo/sliceM"
echo one >"$repo/sliceM/f1.txt"
git -C "$repo" add sliceM >/dev/null 2>&1
git -C "$repo" commit -q -m "squash land m1 on the second line" >/dev/null 2>&1
git -C "$repo" checkout -q "$BRANCH_WORK"
cat >"$repo/specs/.orchestration/slices/s2.json" <<EOF
{
  "series_id": "s2",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}2", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "m1", "title": "Reconcile Fixture Milestone", "paths": ["sliceM/*"], "depends_on": [], "over_bar_reason": "", "state": "open"}
  ]
}
EOF
run_ss "$repo" reconcile
rc_landed_line2="$(printf '%s' "$LAST_OUT" | grep -F "MILESTONE m1 landed on release" || true)"
rc_closed_line2="$(printf '%s' "$LAST_OUT" | grep -F "MILESTONE m1 closed" || true)"
rc_status_two="$(jq -r '.roadmap_milestones[0].progress.status' "$repo/specs/state.json")"
rc_landed_two_count="$(jq -r '.roadmap_milestones[0].landed | length' "$repo/specs/state.json")"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$rc_landed_line2" ] && [ -n "$rc_closed_line2" ] \
  && [ "$rc_status_two" = "closed" ] && [ "$rc_landed_two_count" = "2" ] \
  && [ -f "$repo/specs/ROADMAP.md" ] && ! grep -qF "Reconcile Fixture Milestone" "$repo/specs/ROADMAP.md"; then
  common_test_pass "reconcile (two declared lines): landing on the SECOND declared line closes the milestone and drops it from ROADMAP.md"
else
  common_test_fail "reconcile two-line close-after-both-land case" "exit=${LAST_CODE} out=${LAST_OUT} status=${rc_status_two} landed_count=${rc_landed_two_count}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# reconcile: a milestone with one open member stays open -- progress.status unchanged, render
# unchanged -- though its slice content-matches the target.
# -----------------------------------------------------------------------
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo" --second-member-open
run_ss "$repo" reconcile
reconcile_slice_line="$(printf '%s' "$LAST_OUT" | grep -F "SLICE s1 m1 marked merged" || true)"
reconcile_milestone_line="$(printf '%s' "$LAST_OUT" | grep -F "MILESTONE m1 closed" || true)"
reconcile_doc_state="$(jq -r '.slices[0].state' "$repo/specs/.orchestration/slices/s1.json" 2>/dev/null)"
reconcile_progress_status="$(jq -r '.roadmap_milestones[0].progress.status' "$repo/specs/state.json" 2>/dev/null)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$reconcile_slice_line" ] && [ -z "$reconcile_milestone_line" ] \
  && [ "$reconcile_doc_state" = "merged" ] && [ "$reconcile_progress_status" = "planned" ]; then
  common_test_pass "reconcile: a milestone with one open member stays open (progress.status unchanged) even though its slice content-matches the target"
else
  common_test_fail "reconcile: open-member-stays-open case" "exit=${LAST_CODE} out=${LAST_OUT} doc_state=${reconcile_doc_state} progress=${reconcile_progress_status}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# reconcile: a malformed or unresolvable series document is skipped without aborting the rest
# of the pass -- a well-formed, kept document in the same glob still reconciles normally.
# -----------------------------------------------------------------------
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
printf '{not valid json' >"$repo/specs/.orchestration/slices/malformed.json"
cat >"$repo/specs/.orchestration/slices/missing-keys.json" <<'EOF'
{"series_id": "s2"}
EOF
cat >"$repo/specs/.orchestration/slices/unresolvable.json" <<EOF
{
  "series_id": "s3",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}-does-not-exist", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1, "files": 1, "source": "default"},
  "not_landing": [],
  "slices": []
}
EOF
run_ss "$repo" reconcile
reconcile_slice_line="$(printf '%s' "$LAST_OUT" | grep -F "SLICE s1 m1 marked merged" || true)"
reconcile_milestone_line="$(printf '%s' "$LAST_OUT" | grep -F "MILESTONE m1 closed" || true)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$reconcile_slice_line" ] && [ -n "$reconcile_milestone_line" ]; then
  common_test_pass "reconcile: a malformed, a keys-missing, and an unresolvable series document are all skipped without aborting the pass, while the well-formed document in the same glob still reconciles"
else
  common_test_fail "reconcile: degrade-and-skip case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# reconcile: the PLAN layer (914, D1-D3). A plan document under the default plan_dir
# (.slice-plans, no slice_plan_dir declared) whose every slice carries state == "merged" is
# retired with reason=all_slices_merged, reported by its own tracked path.
# -----------------------------------------------------------------------
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
mkdir -p "$repo/.slice-plans"
cat >"$repo/.slice-plans/p1.json" <<EOF
{
  "series_id": "p1",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "x1", "title": "All-merged plan fixture", "paths": ["anywhere/*"], "depends_on": [], "over_bar_reason": "", "state": "merged"}
  ]
}
EOF
run_ss "$repo" reconcile
plan_retired_line="$(printf '%s' "$LAST_OUT" | grep -F "PLAN p1 retired reason=all_slices_merged path=.slice-plans/p1.json" || true)"
plan_retired_reason="$(jq -r '.retired.reason // ""' "$repo/.slice-plans/p1.json" 2>/dev/null)"
plan_retired_at="$(jq -r '.retired.at // ""' "$repo/.slice-plans/p1.json" 2>/dev/null)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$plan_retired_line" ] \
  && [ "$plan_retired_reason" = "all_slices_merged" ] && [ -n "$plan_retired_at" ]; then
  common_test_pass "reconcile: an all-merged plan document is retired with reason=all_slices_merged and reported by its tracked path"
else
  common_test_fail "reconcile: plan layer all_slices_merged case" "exit=${LAST_CODE} out=${LAST_OUT} reason=${plan_retired_reason} at=${plan_retired_at}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# reconcile: a plan document whose slice states are all "proposed" but whose declared paths
# match zero paths of the live target..work_ref difference (content already on the target) is
# retired with reason=content_landed -- D3's second, content-derived limb, reused from
# ss_slice_content_matches_target rather than a re-derived diff comparison.
# -----------------------------------------------------------------------
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
mkdir -p "$repo/.slice-plans"
cat >"$repo/.slice-plans/p2.json" <<EOF
{
  "series_id": "p2",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "x2", "title": "Content-landed plan fixture", "paths": ["sliceM/*"], "depends_on": [], "over_bar_reason": "", "state": "proposed"}
  ]
}
EOF
run_ss "$repo" reconcile
plan_retired_line="$(printf '%s' "$LAST_OUT" | grep -F "PLAN p2 retired reason=content_landed path=.slice-plans/p2.json" || true)"
plan_retired_reason="$(jq -r '.retired.reason // ""' "$repo/.slice-plans/p2.json" 2>/dev/null)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$plan_retired_line" ] && [ "$plan_retired_reason" = "content_landed" ]; then
  common_test_pass "reconcile: a plan with proposed-state slices whose declared paths are already byte-identical on the target is retired with reason=content_landed"
else
  common_test_fail "reconcile: plan layer content_landed case" "exit=${LAST_CODE} out=${LAST_OUT} reason=${plan_retired_reason}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# reconcile: a plan with one slice whose content has landed and one slice whose content has
# NOT (a path declared only on the work ref, absent from the target) is left untouched and
# unreported -- D3 requires EVERY slice to satisfy a limb, never just one.
# -----------------------------------------------------------------------
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
mkdir -p "$repo/sliceOnly"
echo unlanded >"$repo/sliceOnly/f1.txt"
git -C "$repo" add sliceOnly >/dev/null 2>&1
git -C "$repo" commit -q -m "unlanded content on work ref only" >/dev/null 2>&1
mkdir -p "$repo/.slice-plans"
cat >"$repo/.slice-plans/p3.json" <<EOF
{
  "series_id": "p3",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "x3a", "title": "Landed half", "paths": ["sliceM/*"], "depends_on": [], "over_bar_reason": "", "state": "proposed"},
    {"id": "x3b", "title": "Unlanded half", "paths": ["sliceOnly/*"], "depends_on": [], "over_bar_reason": "", "state": "proposed"}
  ]
}
EOF
plan_before="$(cat "$repo/.slice-plans/p3.json")"
run_ss "$repo" reconcile
plan_after="$(cat "$repo/.slice-plans/p3.json")"
plan_retired_line="$(printf '%s' "$LAST_OUT" | grep -F "PLAN p3 retired" || true)"
if [ "$LAST_CODE" -eq 0 ] && [ -z "$plan_retired_line" ] && [ "$plan_before" = "$plan_after" ]; then
  common_test_pass "reconcile: a plan with one unlanded slice is left untouched and unreported, since D3 requires every slice to satisfy a limb, never any"
else
  common_test_fail "reconcile: plan layer one-unlanded-slice case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# reconcile: an already-retired plan document is skipped -- no second PLAN report line, and the
# document is left byte-identical (no rewrite at all, not merely an unchanged `retired` value).
# -----------------------------------------------------------------------
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
mkdir -p "$repo/.slice-plans"
cat >"$repo/.slice-plans/p4.json" <<EOF
{
  "series_id": "p4",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "x4", "title": "Already-retired plan fixture", "paths": ["anywhere/*"], "depends_on": [], "over_bar_reason": "", "state": "merged"}
  ],
  "retired": {"at": "2020-01-01", "reason": "all_slices_merged"}
}
EOF
plan_before="$(cat "$repo/.slice-plans/p4.json")"
run_ss "$repo" reconcile
plan_after="$(cat "$repo/.slice-plans/p4.json")"
plan_retired_line="$(printf '%s' "$LAST_OUT" | grep -F "PLAN p4 retired" || true)"
if [ "$LAST_CODE" -eq 0 ] && [ -z "$plan_retired_line" ] && [ "$plan_before" = "$plan_after" ]; then
  common_test_pass "reconcile: an already-retired plan document is skipped without a second report line, left byte-identical"
else
  common_test_fail "reconcile: plan layer already-retired case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# reconcile: a malformed plan document is skipped silently without refusing -- the series layer's
# own SLICE/MILESTONE reconciliation still runs to completion in the same invocation.
# -----------------------------------------------------------------------
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
mkdir -p "$repo/.slice-plans"
printf '{not valid json' >"$repo/.slice-plans/malformed.json"
cat >"$repo/.slice-plans/missing-keys.json" <<'EOF'
{"series_id": "p5"}
EOF
run_ss "$repo" reconcile
reconcile_slice_line="$(printf '%s' "$LAST_OUT" | grep -F "SLICE s1 m1 marked merged" || true)"
reconcile_milestone_line="$(printf '%s' "$LAST_OUT" | grep -F "MILESTONE m1 closed" || true)"
plan_refusal_line="$(printf '%s' "$LAST_OUT" | grep -F "PLAN" || true)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$reconcile_slice_line" ] && [ -n "$reconcile_milestone_line" ] \
  && [ -z "$plan_refusal_line" ]; then
  common_test_pass "reconcile: a malformed and a keys-missing plan document are both skipped silently without refusing, while the series layer still reconciles normally"
else
  common_test_fail "reconcile: plan layer degrade-and-skip case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# landing-mode subcommand (910): get/set over the per-repo record at
# specs/.orchestration/slice-landing-mode.json.
# -----------------------------------------------------------------------
repo="$(make_repo)"
run_ss "$repo" landing-mode get
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "mode=pr source=default" ]; then
  common_test_pass "landing-mode get with no record file prints mode=pr source=default"
else
  common_test_fail "landing-mode get (no record)" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

run_ss "$repo" landing-mode set squash
run_ss "$repo" landing-mode get
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "mode=squash source=last-used" ]; then
  common_test_pass "landing-mode set squash then get prints mode=squash source=last-used"
else
  common_test_fail "landing-mode set then get" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

printf 'not json at all' >"$repo/specs/.orchestration/slice-landing-mode.json"
run_ss "$repo" landing-mode get
lm_malformed_ok=0
[ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "mode=pr source=default" ] && lm_malformed_ok=1

printf '{"mode": "rebase"}' >"$repo/specs/.orchestration/slice-landing-mode.json"
run_ss "$repo" landing-mode get
lm_unrecognised_ok=0
[ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "mode=pr source=default" ] && lm_unrecognised_ok=1

if [ "$lm_malformed_ok" -eq 1 ] && [ "$lm_unrecognised_ok" -eq 1 ]; then
  common_test_pass "landing-mode get against a malformed or unrecognised-mode record degrades to mode=pr source=default without refusing"
else
  common_test_fail "landing-mode get degrade cases" "malformed_ok=${lm_malformed_ok} unrecognised_ok=${lm_unrecognised_ok}"
fi

run_ss "$repo" landing-mode set bogus
assert_refusal "landing-mode set with an unrecognised value refuses exit 2 usage_error" 2 usage_error
rm -rf "$repo"

# -----------------------------------------------------------------------
# series-find (931): keys the series lookup on (work ref, target), not the work ref alone.
# Two series from the SAME work ref, built against TWO DIFFERENT targets in different modes,
# coexist -- neither build refuses the other -- and series-find resolves the right document and
# mode for each target.
# -----------------------------------------------------------------------
repo="$(make_repo)"
git -C "$repo" branch basework2 "$BRANCH_TARGET"

docA="$(base_doc)"
printf '%s' "$docA" >"$repo/candidateA.json"
run_ss "$repo" build candidateA.json
buildA_code="$LAST_CODE"

docB="$(base_doc | jq '.series_id = "s2" | .target.branch = "basework2" | .landing_mode = "squash"')"
printf '%s' "$docB" >"$repo/candidateB.json"
run_ss "$repo" build candidateB.json
buildB_code="$LAST_CODE"

if [ "$buildA_code" -eq 0 ] && [ "$buildB_code" -eq 0 ]; then
  common_test_pass "series-find: a pr series against target A and a squash series against target B both build from the same work ref, neither refusing the other"
else
  common_test_fail "series-find: cross-target coexistence build" "buildA=${buildA_code} buildB=${buildB_code} out=${LAST_OUT}"
fi

mkdir -p "$repo/specs/.orchestration/slices"
cp "$repo/candidateA.json" "$repo/specs/.orchestration/slices/s1.json"
cp "$repo/candidateB.json" "$repo/specs/.orchestration/slices/s2.json"

run_ss "$repo" series-find --work-ref "$BRANCH_WORK" --target "/${BRANCH_TARGET}"
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q "^series=s1 " \
  && printf '%s' "$LAST_OUT" | grep -q "path=specs/.orchestration/slices/s1.json" \
  && printf '%s' "$LAST_OUT" | grep -q "mode=pr" \
  && printf '%s' "$LAST_OUT" | grep -q "merged=0 of 2"; then
  common_test_pass "series-find (forward direction): --target A resolves series s1, mode=pr"
else
  common_test_fail "series-find forward direction" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

run_ss "$repo" series-find --work-ref "$BRANCH_WORK" --target "/basework2"
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q "^series=s2 " \
  && printf '%s' "$LAST_OUT" | grep -q "path=specs/.orchestration/slices/s2.json" \
  && printf '%s' "$LAST_OUT" | grep -q "mode=squash" \
  && printf '%s' "$LAST_OUT" | grep -q "merged=0 of 2"; then
  common_test_pass "series-find (second direction, same work ref): --target B resolves the OTHER document, series s2, mode=squash"
else
  common_test_fail "series-find second direction" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

run_ss "$repo" series-find --work-ref "$BRANCH_WORK" --target "/no-such-target"
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "series=none" ]; then
  common_test_pass "series-find: an unmatched target prints series=none and exits 0 rather than refusing"
else
  common_test_fail "series-find no-match case" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

run_ss "$repo" landing-mode set --work-ref "$BRANCH_WORK" --target "/${BRANCH_TARGET}" pr
run_ss "$repo" landing-mode get --work-ref "$BRANCH_WORK" --target "/${BRANCH_TARGET}"
lm_a_get="$LAST_OUT"
run_ss "$repo" landing-mode set --work-ref "$BRANCH_WORK" --target "/basework2" squash
run_ss "$repo" landing-mode get --work-ref "$BRANCH_WORK" --target "/basework2"
lm_b_get="$LAST_OUT"
if [ "$lm_a_get" = "mode=pr source=last-used" ] && [ "$lm_b_get" = "mode=squash source=last-used" ] \
  && [ "$lm_a_get" != "$lm_b_get" ]; then
  common_test_pass "landing-mode get/set --work-ref --target: two lines of the same record disagree, keyed independently on their own (work ref, target) pair"
else
  common_test_fail "keyed landing-mode disagreement" "a=[${lm_a_get}] b=[${lm_b_get}]"
fi

# The bare legacy form stays untouched by either keyed write above.
run_ss "$repo" landing-mode get
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "mode=pr source=default" ]; then
  common_test_pass "series-find/landing-mode fixture: the bare legacy landing-mode get is untouched by the keyed writes above (no record migration pass needed)"
else
  common_test_fail "legacy landing-mode untouched" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# check: OPTIONAL landing_mode schema validation (910) -- absent means pr and passes exactly as
# today; "pr"/"squash" both pass; anything else refuses document_invalid naming the bad value.
# Neither required-key list (ss_load_document's six-key check, reconcile's own four-key check)
# gains landing_mode -- this is the backward-compatibility case that would break if it did.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc)" # no landing_mode key at all
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^OK$'; then
  common_test_pass "check: a document with no landing_mode passes exactly as today"
else
  common_test_fail "check: no landing_mode" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc | jq '.landing_mode = "pr"')"
run_ss_stdin "$repo" "$doc" check
lm_pr_ok=0
[ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^OK$' && lm_pr_ok=1
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc | jq '.landing_mode = "squash"')"
run_ss_stdin "$repo" "$doc" check
lm_squash_ok=0
[ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^OK$' && lm_squash_ok=1
rm -rf "$repo"

if [ "$lm_pr_ok" -eq 1 ] && [ "$lm_squash_ok" -eq 1 ]; then
  common_test_pass "check: landing_mode \"pr\" and \"squash\" both pass"
else
  common_test_fail "check: landing_mode pr/squash" "pr_ok=${lm_pr_ok} squash_ok=${lm_squash_ok}"
fi

repo="$(make_repo)"
doc="$(base_doc | jq '.landing_mode = "rebase"')"
run_ss_stdin "$repo" "$doc" check
if [ "$LAST_CODE" -eq 10 ] \
  && printf '%s' "$LAST_OUT" | grep -q 'REFUSED: slice-series.sh: document_invalid:' \
  && printf '%s' "$LAST_OUT" | grep -q 'rebase'; then
  common_test_pass "check: an unrecognised landing_mode refuses exit 10 document_invalid, naming the bad value"
else
  common_test_fail "check: bad landing_mode" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# reconcile: landing_mode is inert to reconcile (910) -- a document with no landing_mode, and a
# document declaring "landing_mode": "squash", are both reconciled by the same content test,
# with no mode-specific branch.
# -----------------------------------------------------------------------
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
run_ss "$repo" reconcile
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -qF "SLICE s1 m1 marked merged"; then
  common_test_pass "reconcile: a series document with no landing_mode is still reconciled"
else
  common_test_fail "reconcile: no landing_mode" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
jq '.landing_mode = "squash"' "$repo/specs/.orchestration/slices/s1.json" >"$repo/specs/.orchestration/slices/s1.json.tmp"
mv "$repo/specs/.orchestration/slices/s1.json.tmp" "$repo/specs/.orchestration/slices/s1.json"
run_ss "$repo" reconcile
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -qF "SLICE s1 m1 marked merged"; then
  common_test_pass "reconcile: a \"landing_mode\": \"squash\" document is reconciled by the same content test, no mode-specific branch"
else
  common_test_fail "reconcile: squash landing_mode" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# build: BOTH landing modes chain -- the stack-mode no-stack gate is gone. A two-slice document
# with "landing_mode": "squash" where sliceB depends_on sliceA and sliceA is not merged now
# builds BOTH slices in one invocation, with sliceB's base_commit equal to sliceA's own built
# commit (slice k is one commit on slice k-1, the first on the target tip) -- the behaviour the
# gate used to suppress, which made a stack series land exactly one slice per invocation. The
# same document with landing_mode absent (the pr path) behaves identically, so the two modes no
# longer differ in how a tree is cut at all.
# -----------------------------------------------------------------------
repo="$(make_repo)"
# /slice runs from the WORK branch, never the target. make_repo's own final checkout is the
# target, which the stack-mode target advance refuses to move by name (42) -- its own row below
# asserts that refusal directly, so this row moves the checkout to the realistic posture first.
git -C "$repo" checkout -q "$BRANCH_WORK"
doc="$(base_doc | jq '.landing_mode = "squash"')" # sliceB depends_on sliceA, both proposed
printf '%s' "$doc" >"$repo/candidate.json"
snapshot_repo "$repo"
run_ss "$repo" build candidate.json
lm_sliceA_state="$(doc_field "$repo/candidate.json" sliceA state)"
lm_sliceB_state="$(doc_field "$repo/candidate.json" sliceB state)"
lm_sliceB_ref="$(doc_field "$repo/candidate.json" sliceB ref)"
lm_sliceA_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
lm_sliceB_base="$(doc_field "$repo/candidate.json" sliceB base_commit)"
lm_sliceB_base_slice="$(doc_field "$repo/candidate.json" sliceB base_slice)"
if [ "$LAST_CODE" -eq 0 ] \
  && ! printf '%s' "$LAST_OUT" | grep -qF 'SLICE sliceB waiting' \
  && [ "$lm_sliceA_state" = "built" ] \
  && [ "$lm_sliceB_state" = "built" ] \
  && [ "$lm_sliceB_ref" = "refs/heads/slice/s1/sliceB" ] \
  && [ -n "$lm_sliceA_commit" ] \
  && [ "$lm_sliceB_base" = "$lm_sliceA_commit" ] \
  && [ "$lm_sliceB_base_slice" = "sliceA" ]; then
  common_test_pass "build: stack mode builds every ready slice in one invocation, chaining sliceB on sliceA's own built commit"
else
  common_test_fail "build: stack-mode chaining" "exit=${LAST_CODE} sliceA_state=${lm_sliceA_state} sliceB_state=${lm_sliceB_state} sliceB_ref=${lm_sliceB_ref} sliceA_commit=${lm_sliceA_commit} sliceB_base=${lm_sliceB_base} sliceB_base_slice=${lm_sliceB_base_slice} out=${LAST_OUT}"
fi
assert_untouched "$repo" "stack-mode chaining build leaves HEAD, the shared index, and the working tree unchanged"
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc)" # same shape, landing_mode absent -- the pr path
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
lm_sliceB_state_pr="$(doc_field "$repo/candidate.json" sliceB state)"
lm_sliceB_base_pr="$(doc_field "$repo/candidate.json" sliceB base_commit)"
lm_sliceA_commit_pr="$(doc_field "$repo/candidate.json" sliceA commit)"
if [ "$LAST_CODE" -eq 0 ] && [ "$lm_sliceB_state_pr" = "built" ] \
  && [ -n "$lm_sliceA_commit_pr" ] && [ "$lm_sliceB_base_pr" = "$lm_sliceA_commit_pr" ]; then
  common_test_pass "build: the pr path chains identically -- the two landing modes no longer differ in how a tree is cut"
else
  common_test_fail "build: pr path unchanged" "exit=${LAST_CODE} sliceB_state=${lm_sliceB_state_pr} sliceB_base=${lm_sliceB_base_pr} sliceA_commit=${lm_sliceA_commit_pr} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# static check over commands/slice.md (910): the mutual-exclusion refusal text appears ahead of
# STEP 1; STEP 1's body contains the landing-mode get call and the printed landing line; the
# record write is the landing-mode set form; STEP 5's body contains the colon-bearing refspec
# shape and does NOT contain a closed `push <remote> <branch>` form inside its squash branch;
# and STEP 6's squash-mode landing-push bullet introduces no gh pr create/glab mr create/git
# push invocation -- reusing the existing STEP 1 wiring check's own forbidden-pattern regex
# (step1_forbidden_hits' pattern below) rather than writing a second one. The regex is applied
# after dropping every line containing "/please " first: a "/please git push ..." line is the
# sanctioned printed grant line the operator types, never an actual invocation, exactly as the
# pre-existing "/please push ..." lines elsewhere in this file already are -- the same
# distinction the STEP 1 check's own forbidden-pattern scan has never needed before, because no
# pre-910 printed line ever placed the word "git" immediately before "push".
# -----------------------------------------------------------------------
lm_mutex_line="$(grep -n 'Refused: --pr and$' "$CMD" | head -1 | cut -d: -f1 || true)"
lm_step1_line="$(grep -n '^### STEP 1:' "$CMD" | head -1 | cut -d: -f1 || true)"
lm_step2_line="$(grep -n '^### STEP 2:' "$CMD" | head -1 | cut -d: -f1 || true)"
lm_step5_line="$(grep -n '^### STEP 5:' "$CMD" | head -1 | cut -d: -f1 || true)"
lm_step6_line="$(grep -n '^### STEP 6:' "$CMD" | head -1 | cut -d: -f1 || true)"
lm_step7_line="$(grep -n '^### STEP 7:' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$lm_mutex_line" ] && [ -n "$lm_step1_line" ] && [ "$lm_mutex_line" -lt "$lm_step1_line" ]; then
  common_test_pass "static check: the mutual-exclusion refusal text appears ahead of STEP 1"
else
  common_test_fail "static check: mutual-exclusion refusal placement" "mutex_line=${lm_mutex_line} step1_line=${lm_step1_line}"
fi

lm_step3_line="$(grep -n '^### STEP 3:' "$CMD" | head -1 | cut -d: -f1 || true)"
# Decision D5: landing-mode resolution MOVES to STEP 2, once the landing line is known -- STEP 1
# only notes a named flag.
if [ -n "$lm_step2_line" ] && [ -n "$lm_step3_line" ]; then
  lm_step2_body="$(sed -n "${lm_step2_line},$((lm_step3_line - 1))p" "$CMD")"
  lm_get_hit="$(printf '%s\n' "$lm_step2_body" | grep -c 'slice-series.sh landing-mode get --work-ref' || true)"
  lm_set_hit="$(printf '%s\n' "$lm_step2_body" | grep -c 'slice-series.sh landing-mode set --work-ref' || true)"
  lm_printed_hit="$(printf '%s\n' "$lm_step2_body" | grep -cE '^landing[[:space:]]' || true)"
  if [ "$lm_get_hit" -ge 1 ] && [ "$lm_set_hit" -ge 1 ] && [ "$lm_printed_hit" -ge 1 ]; then
    common_test_pass "static check: STEP 2's body contains the keyed landing-mode get call, the keyed landing-mode set record write, and the printed landing line (D5: moved out of STEP 1)"
  else
    common_test_fail "static check: STEP 2 landing-mode wiring" "get_hit=${lm_get_hit} set_hit=${lm_set_hit} printed_hit=${lm_printed_hit}"
  fi
else
  common_test_fail "static check: STEP 2 landing-mode wiring" "could not locate STEP 2/STEP 3 headings in ${CMD}"
fi

if [ -n "$lm_step5_line" ] && [ -n "$lm_step6_line" ]; then
  lm_step5_body="$(sed -n "${lm_step5_line},$((lm_step6_line - 1))p" "$CMD")"
  # Isolate the "In --stack mode" fenced code block specifically (the actual PRINTED example),
  # never the surrounding prose that explains, in words, which grammar is used and why.
  #
  # The expectation here is the INVERSE of what it was before the stack mode existed. The
  # per-slice colon-bearing `src:dst` refspec needed the OPEN `git_command` grant class, because
  # the closed `/please push <remote> <branch>` grammar resolves `refs/heads/${REF}` from one
  # unsplit token and a colon-bearing token resolves to nothing. The stack mode pushes no slice
  # branch at all -- it pushes the TARGET, whose ref is an ordinary branch name with no colon --
  # so the closed grammar is now the correct form and the colon refspec must be absent.
  lm_stack_fence_start="$(printf '%s\n' "$lm_step5_body" | grep -n '\*\*In `--stack` mode\*\*' | head -1 | cut -d: -f1 || true)"
  if [ -n "$lm_stack_fence_start" ]; then
    lm_stack_fence_body="$(printf '%s\n' "$lm_step5_body" | tail -n "+${lm_stack_fence_start}" | sed -n '/^   ```$/,/^   ```$/p')"
  else
    lm_stack_fence_body=""
  fi
  lm_refspec_hit="$(printf '%s\n' "$lm_stack_fence_body" | grep -cF 'slice/<series_id>/a:<target-branch>' || true)"
  # Deliberate behavior change: STEP 5 no longer prints ANY push-grammar line for
  # --stack at all -- this build invocation's own UserPromptSubmit hook fires before this step
  # runs, so it cannot mint a grant bound to a commit this same invocation is only now
  # producing. It prints "cannot push yet" and names the exact next typed line instead; the
  # actual push moved to STEP 6 item 6 (checked below), performed by this command itself via a
  # fixed, undecorated invocation -- never operator free-typed, so the old decoration hazard no
  # longer applies there either.
  lm_cannot_push_hit="$(printf '%s\n' "$lm_stack_fence_body" | grep -cF 'cannot push yet' || true)"
  lm_then_stack_hit="$(printf '%s\n' "$lm_stack_fence_body" | grep -cF 'then: /slice --stack' || true)"
  lm_local_only_hit="$(printf '%s\n' "$lm_stack_fence_body" | grep -cF '(local only, not pushed)' || true)"
  if [ "$lm_refspec_hit" -eq 0 ] && [ "$lm_cannot_push_hit" -eq 1 ] && [ "$lm_then_stack_hit" -eq 1 ] \
    && [ "$lm_local_only_hit" -ge 1 ]; then
    common_test_pass "static check: STEP 5's --stack branch prints no push line at all (this build invocation cannot mint), no colon refspec, names the next typed /slice --stack line, and marks each slice local-only"
  else
    common_test_fail "static check: STEP 5 stack push line" "refspec_hit=${lm_refspec_hit} cannot_push_hit=${lm_cannot_push_hit} then_stack_hit=${lm_then_stack_hit} local_only_hit=${lm_local_only_hit}"
  fi
  # The undecorated-invocation hazard (Phase 1's belt-and-braces) protected an OPERATOR-TYPED
  # push line in STEP 5; that line no longer exists (above). The landing push itself moved to
  # STEP 6 item 6, performed by this command via a FIXED, undecorated git-push-granted.sh
  # invocation this command's own prose never varies -- assert that invocation's exact shape
  # and its non-fast-forward remedy instead, which is the same protective property restated at
  # its new location.
  lm_step6_push_hit="$(grep -cF 'bash .claude/scripts/git-push-granted.sh --remote <remote> --ref <target-branch>' "$CMD" || true)"
  lm_step6_mergeup_remedy_hit="$(grep -cF 'then name the remedy: run' "$CMD" || true)"
  if [ "$lm_step6_push_hit" -ge 1 ] && [ "$lm_step6_mergeup_remedy_hit" -ge 1 ]; then
    common_test_pass "static check: STEP 6's stack-mode landing push runs a fixed, undecorated git-push-granted.sh invocation and names the merge-up remedy on a non-fast-forward"
  else
    common_test_fail "static check: STEP 5 undecorated warning" "step6_push_hit=${lm_step6_push_hit} mergeup_remedy_hit=${lm_step6_mergeup_remedy_hit}"
  fi
else
  common_test_fail "static check: STEP 5 stack push line" "could not locate STEP 5/STEP 6 headings in ${CMD}"
fi

if [ -n "$lm_step6_line" ] && [ -n "$lm_step7_line" ]; then
  lm_step6_body="$(sed -n "${lm_step6_line},$((lm_step7_line - 1))p" "$CMD")"
  lm_squash_bullet_start="$(printf '%s\n' "$lm_step6_body" | grep -n 'The stack-mode landing push' | head -1 | cut -d: -f1 || true)"
  lm_squash_bullet_end="$(printf '%s\n' "$lm_step6_body" | grep -n 'The one open question' | head -1 | cut -d: -f1 || true)"
  if [ -n "$lm_squash_bullet_start" ] && [ -n "$lm_squash_bullet_end" ] && [ "$lm_squash_bullet_start" -lt "$lm_squash_bullet_end" ]; then
    lm_squash_bullet_body="$(printf '%s\n' "$lm_step6_body" | sed -n "${lm_squash_bullet_start},$((lm_squash_bullet_end - 1))p")"
    lm_squash_bullet_filtered="$(printf '%s\n' "$lm_squash_bullet_body" | grep -v '/please ')"
    # Native bash substring test, not a piped `grep`, on the "git-commit-scoped.sh" branch
    # specifically: a piped `grep` on a line that also names that script trips the
    # scoped-commit boundary lint's piped-invocation rule, even though no such string appears
    # in this bullet's text -- same precedent the STEP 1 wiring check above already documents.
    lm_step6_forbidden_hits="$(printf '%s\n' "$lm_squash_bullet_filtered" | grep -nE '\bgit[[:space:]]+push\b|\bgh[[:space:]]+(pr[[:space:]]+(create|close|edit|merge|review|comment)|api)\b|\bglab[[:space:]]+mr[[:space:]]+(create|close|edit|update|merge|approve)\b' || true)"
    lm_reviewer_text_hit="$(printf '%s\n' "$lm_squash_bullet_body" | grep -cF 'Pick Reviewer' || true)"
    if [ -z "$lm_step6_forbidden_hits" ] && [ "$lm_reviewer_text_hit" -eq 0 ]; then
      common_test_pass "static check: STEP 6's stack-mode landing-push bullet introduces no gh pr create/glab mr create/git push invocation and no reviewer-question text"
    else
      common_test_fail "static check: STEP 6 stack branch forbidden patterns" "forbidden=${lm_step6_forbidden_hits} reviewer_text_hit=${lm_reviewer_text_hit}"
    fi
  else
    common_test_fail "static check: STEP 6 stack branch forbidden patterns" "could not locate the stack-mode landing push bullet in STEP 6"
  fi
else
  common_test_fail "static check: STEP 6 stack branch forbidden patterns" "could not locate STEP 6/STEP 7 headings in ${CMD}"
fi

# The once-per-series merge-up bullet sits inside STEP 6, strictly ABOVE the stack-mode landing
# push bullet: every later cut depends on the absorption, so it must run first.
if [ -n "$lm_step6_line" ] && [ -n "$lm_step7_line" ]; then
  lm_mergeup_abs="$(grep -n -F 'The once-per-series merge-up' "$CMD" | head -1 | cut -d: -f1 || true)"
  lm_stackpush_abs="$(grep -n -F 'The stack-mode landing push' "$CMD" | head -1 | cut -d: -f1 || true)"
  if [ -n "$lm_mergeup_abs" ] && [ -n "$lm_stackpush_abs" ] \
    && [ "$lm_step6_line" -lt "$lm_mergeup_abs" ] && [ "$lm_mergeup_abs" -lt "$lm_stackpush_abs" ] \
    && [ "$lm_stackpush_abs" -lt "$lm_step7_line" ] \
    && grep -qF 'run `slice-series.sh merge-up' "$CMD" \
    && grep -qF 'specs/.orchestration/slices/<series_id>.json`' "$CMD"; then
    common_test_pass "static check: STEP 6's once-per-series merge-up bullet sits strictly above the stack-mode landing push bullet and names the merge-up invocation"
  else
    common_test_fail "static check: STEP 6 merge-up bullet placement" "step6=[${lm_step6_line}] mergeup=[${lm_mergeup_abs}] stackpush=[${lm_stackpush_abs}] step7=[${lm_step7_line}]"
  fi
fi

# STEP 5's --stack branch builds the WHOLE series (no --only selector) -- the one-slice-per-
# invocation shape this mode exists to replace.
if [ -n "$lm_step5_line" ] && [ -n "$lm_step6_line" ]; then
  lm_step5_body2="$(sed -n "${lm_step5_line},$((lm_step6_line - 1))p" "$CMD")"
  if printf '%s\n' "$lm_step5_body2" | grep -qiF 'build the WHOLE SERIES in this one invocation' \
    && printf '%s\n' "$lm_step5_body2" | grep -qF 'No `--only` selector'; then
    common_test_pass "static check: STEP 5's --stack branch builds the whole series in one invocation, with no --only selector"
  else
    common_test_fail "static check: STEP 5 whole-series build" "$lm_step5_body2"
  fi
fi

# -----------------------------------------------------------------------
# reconcile: static check over commands/slice.md STEP 1 -- the reconcile call is the first
# executable thing in the step, strictly ahead of the admission check's own
# batch-admission-lib.sh source line, its output is printed verbatim, the commit is gated on
# dirtiness over exactly the two tracked files, and the new text introduces no push/forge-write
# invocation of its own.
# -----------------------------------------------------------------------
step1_start_line="$(grep -n '^### STEP 1:' "$CMD" | head -1 | cut -d: -f1 || true)"
step2_start_line="$(grep -n '^### STEP 2:' "$CMD" | head -1 | cut -d: -f1 || true)"
# STEP 1's own body ends at the NEXT third-level heading, which is the configuration step's
# (a named section between STEP 1 and STEP 2), not at STEP 2's.
step1_end_line=""
[ -n "$step1_start_line" ] && step1_end_line="$(awk -v s="$step1_start_line" 'NR > s && /^### / {print NR; exit}' "$CMD")"
if [ -n "$step1_start_line" ] && [ -n "$step2_start_line" ] && [ -n "$step1_end_line" ] \
  && [ "$step1_end_line" -le "$step2_start_line" ]; then
  step1_body="$(sed -n "${step1_start_line},$((step1_end_line - 1))p" "$CMD")"
  reconcile_call_line="$(printf '%s\n' "$step1_body" | grep -n 'bash .claude/scripts/slice-series.sh reconcile' | head -1 | cut -d: -f1 || true)"
  admission_source_line="$(printf '%s\n' "$step1_body" | grep -n 'source .claude/scripts/lib/batch-admission-lib.sh' | head -1 | cut -d: -f1 || true)"
  # Native bash substring test, not a piped grep, on the "git-commit-scoped.sh" branch
  # specifically: a piped `grep` on a line that also names that script trips the
  # scoped-commit boundary lint's piped-invocation rule, even though this is a content
  # assertion over captured text, never an actual script invocation (same precedent as the
  # STEP 2.5 apply-arm static check above).
  commit_call_hit=0
  [[ "$step1_body" == *'git-commit-scoped.sh'* ]] && commit_call_hit=1
  commit_message_hit="$(printf '%s\n' "$step1_body" | grep -F '"slice: reconcile landed milestones"' || true)"
  dirty_guard_hit="$(printf '%s\n' "$step1_body" | grep -F 'git status --porcelain -- specs/state.json specs/ROADMAP.md' || true)"
  step1_forbidden_hits="$(printf '%s\n' "$step1_body" | grep -nE '\bgit[[:space:]]+push\b|\bgh[[:space:]]+(pr[[:space:]]+(create|close|edit|merge|review|comment)|api)\b|\bglab[[:space:]]+mr[[:space:]]+(create|close|edit|update|merge|approve)\b' || true)"
  if [ -n "$reconcile_call_line" ] && [ -n "$admission_source_line" ] \
    && [ "$reconcile_call_line" -lt "$admission_source_line" ] \
    && [ "$commit_call_hit" -eq 1 ] && [ -n "$commit_message_hit" ] && [ -n "$dirty_guard_hit" ] \
    && [ -z "$step1_forbidden_hits" ]; then
    common_test_pass "reconcile: commands/slice.md STEP 1 runs the reconcile call strictly before the admission check's own source line, gates its commit on dirtiness over exactly state.json/ROADMAP.md, and introduces no push/forge-write invocation"
  else
    common_test_fail "reconcile: STEP 1 wiring static check" "reconcile_line=${reconcile_call_line} admission_line=${admission_source_line} commit_hit=[${commit_call_hit}] message_hit=[${commit_message_hit}] dirty_hit=[${dirty_guard_hit}] forbidden=${step1_forbidden_hits}"
  fi
else
  common_test_fail "reconcile: STEP 1 wiring static check" "could not locate STEP 1/STEP 2 headings in ${CMD}"
fi

# =======================================================================
# PINNED WORK COMMIT: check/build resolve work_ref.commit (the commit fixed at approval)
# before work_ref.name (the moving tip), so a concurrent commit landing a brand-new path on
# the work ref cannot invalidate an already-approved series.
# =======================================================================

# land_concurrent_path <repo> -- commits a brand-new top-level path on $BRANCH_WORK that no
# slice of base_doc claims and no not_landing entry holds back, then returns the checkout to
# $BRANCH_TARGET. Against the moving tip this path trips path_unassigned (23); against the pin
# it is not in the difference at all.
land_concurrent_path() {
  local repo="$1"
  git -C "$repo" checkout -q "$BRANCH_WORK"
  mkdir -p "$repo/concurrent"
  echo new >"$repo/concurrent/landed.txt"
  git -C "$repo" add concurrent >/dev/null 2>&1
  git -C "$repo" commit -q -m "a concurrent task lands a new path" >/dev/null 2>&1
  git -C "$repo" checkout -q "$BRANCH_TARGET"
}

repo="$(make_repo)"
pin_commit="$(git -C "$repo" rev-parse "$BRANCH_WORK")"
doc="$(base_doc | jq --arg c "$pin_commit" '.work_ref.commit = $c')"
printf '%s' "$doc" >"$repo/candidate.json"
land_concurrent_path "$repo"
run_ss "$repo" check candidate.json
pin_work_line="$(printf '%s\n' "$LAST_OUT" | grep -oE "work_ref=[0-9a-f]+" | cut -d= -f2)"
if [ "$LAST_CODE" -eq 0 ] && [ "$pin_work_line" = "$pin_commit" ]; then
  common_test_pass "pin: check resolves work_ref.commit, so a concurrent commit landing a new path changes nothing"
else
  common_test_fail "pin: check against the pin" "exit=${LAST_CODE} work_ref=${pin_work_line} pin=${pin_commit} out=${LAST_OUT}"
fi
rm -rf "$repo"

# The control that proves the row above is not vacuous: the SAME document with no recorded
# work_ref.commit falls back to the moving tip and refuses path_unassigned (23) on exactly the
# concurrently-landed path.
repo="$(make_repo)"
doc="$(base_doc)" # work_ref.commit is "" -- tip resolution
printf '%s' "$doc" >"$repo/candidate.json"
land_concurrent_path "$repo"
run_ss "$repo" check candidate.json
if [ "$LAST_CODE" -eq 23 ] && printf '%s' "$LAST_OUT" | grep -qF "concurrent/landed.txt"; then
  common_test_pass "pin (control): with no recorded work_ref.commit the tip is resolved and the concurrently-landed path refuses 23"
else
  common_test_fail "pin control: tip resolution" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# build cuts from the pin too, not only check: the concurrently-landed path must not appear in
# any built slice's tree, and the build must not refuse.
repo="$(make_repo)"
pin_commit="$(git -C "$repo" rev-parse "$BRANCH_WORK")"
doc="$(base_doc | jq --arg c "$pin_commit" '.work_ref.commit = $c')"
printf '%s' "$doc" >"$repo/candidate.json"
land_concurrent_path "$repo"
run_ss "$repo" build candidate.json
pin_b_commit="$(doc_field "$repo/candidate.json" sliceB commit)"
pin_b_has_concurrent="$(git -C "$repo" ls-tree -r --name-only "${pin_b_commit:-HEAD}" 2>/dev/null | grep -cF "concurrent/landed.txt" || true)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$pin_b_commit" ] && [ "$pin_b_has_concurrent" -eq 0 ]; then
  common_test_pass "pin: build cuts from the pin, and the concurrently-landed path is in no built slice's tree"
else
  common_test_fail "pin: build against the pin" "exit=${LAST_CODE} sliceB_commit=${pin_b_commit} concurrent_in_tree=${pin_b_has_concurrent} out=${LAST_OUT}"
fi
rm -rf "$repo"

# status keeps the TIP resolution -- it reports current reality and must not silently answer
# about the approval snapshot. Probed through own_path_drift, which is computed against
# SS_WORK_COMMIT: build from the pin, then rewrite one of sliceA's OWN declared paths on the
# work ref. Resolving the tip, status must report own_path_drift=yes; resolving the pin it
# would report no, which is exactly the misreport this row exists to prevent.
repo="$(make_repo)"
pin_commit="$(git -C "$repo" rev-parse "$BRANCH_WORK")"
doc="$(base_doc | jq --arg c "$pin_commit" '.work_ref.commit = $c')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
pin_build_code="$LAST_CODE"
git -C "$repo" checkout -q "$BRANCH_WORK"
echo drifted >"$repo/sliceA/f1.txt"
git -C "$repo" add sliceA >/dev/null 2>&1
git -C "$repo" commit -q -m "a later commit rewrites one of sliceA's own declared paths" >/dev/null 2>&1
git -C "$repo" checkout -q "$BRANCH_TARGET"
tip_commit="$(git -C "$repo" rev-parse "$BRANCH_WORK")"
run_ss "$repo" status candidate.json
pin_drift="$(status_field "$LAST_OUT" sliceA own_path_drift)"
if [ "$pin_build_code" -eq 0 ] && [ "$LAST_CODE" -eq 0 ] && [ "$tip_commit" != "$pin_commit" ] \
  && [ "$pin_drift" = "yes" ]; then
  common_test_pass "pin: status still resolves the moving tip, not the pin (own_path_drift sees a later commit the pin does not)"
else
  common_test_fail "pin: status resolves the tip" "build_exit=${pin_build_code} exit=${LAST_CODE} pin=${pin_commit} tip=${tip_commit} drift=${pin_drift} out=${LAST_OUT}"
fi
rm -rf "$repo"

# =======================================================================
# RECONCILE: the identity guard and the ref-independent content test.
# =======================================================================

# A document recording only a PINNED work_ref.commit (no work_ref.name) is still reconciled
# after a commit lands on the work ref. The equality comparison this replaced read the landed
# commit as "a different series" and skipped it with a bare `continue` -- no report line, no
# write, and no command path able to advance the series afterwards.
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
rc_pin="$(git -C "$repo" rev-parse "$BRANCH_WORK")"
jq --arg c "$rc_pin" '.work_ref = {"name": "", "commit": $c}' \
  "$repo/specs/.orchestration/slices/s1.json" >"$repo/specs/.orchestration/slices/s1.json.tmp"
mv "$repo/specs/.orchestration/slices/s1.json.tmp" "$repo/specs/.orchestration/slices/s1.json"
echo later >"$repo/unrelated-later.txt"
git -C "$repo" add unrelated-later.txt >/dev/null 2>&1
git -C "$repo" commit -q -m "a commit lands on the work ref after approval" >/dev/null 2>&1
run_ss "$repo" reconcile
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -qF "SLICE s1 m1 marked merged"; then
  common_test_pass "reconcile: a pin-only document still REPORTS after a commit lands on the work ref, rather than skipping silently"
else
  common_test_fail "reconcile: moved-tip regression" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# The ref-independent content test: a slice whose local branch no longer exists, but whose
# declared content is on the target, is marked merged via the WORK REF. Before this, the test
# required a built commit to compare and such a series could never be advanced at all.
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
git -C "$repo" update-ref -d "refs/heads/slice/s1/m1"
rc_ref_gone="$(git -C "$repo" rev-parse -q --verify "refs/heads/slice/s1/m1" 2>/dev/null || true)"
run_ss "$repo" reconcile
rc_state="$(jq -r '.slices[0].state' "$repo/specs/.orchestration/slices/s1.json")"
if [ "$LAST_CODE" -eq 0 ] && [ -z "$rc_ref_gone" ] \
  && printf '%s' "$LAST_OUT" | grep -qF "SLICE s1 m1 marked merged via=content" \
  && [ "$rc_state" = "merged" ]; then
  common_test_pass "reconcile: a slice with no local ref whose content is on the target is marked merged via=content"
else
  common_test_fail "reconcile: ref-independent content test" "exit=${LAST_CODE} ref_gone=[${rc_ref_gone}] state=${rc_state} out=${LAST_OUT}"
fi
rm -rf "$repo"

# The pre-existing built-commit route is preserved, and distinguishable: with the local ref in
# place the report names via=ref, not via=content.
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
run_ss "$repo" reconcile
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -qF "SLICE s1 m1 marked merged via=ref"; then
  common_test_pass "reconcile: with the local ref present the built-commit route is used and reported as via=ref"
else
  common_test_fail "reconcile: built-commit route preserved" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# The identity guard still EXCLUDES a document belonging to another branch: the branch
# comparison must not have widened into "reconcile every document it can find".
repo="$(make_reconcile_repo)"
install_reconcile_milestone_state "$repo"
git -C "$repo" branch "someone-elses-work" >/dev/null 2>&1
jq '.work_ref.name = "someone-elses-work"' \
  "$repo/specs/.orchestration/slices/s1.json" >"$repo/specs/.orchestration/slices/s1.json.tmp"
mv "$repo/specs/.orchestration/slices/s1.json.tmp" "$repo/specs/.orchestration/slices/s1.json"
run_ss "$repo" reconcile
rc_other_state="$(jq -r '.slices[0].state' "$repo/specs/.orchestration/slices/s1.json")"
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "RECONCILE nothing stale" ] && [ "$rc_other_state" = "open" ]; then
  common_test_pass "reconcile: a document whose work_ref names ANOTHER branch is still excluded by the identity guard"
else
  common_test_fail "reconcile: other-branch exclusion" "exit=${LAST_CODE} state=${rc_other_state} out=${LAST_OUT}"
fi
rm -rf "$repo"

# =======================================================================
# GLOB SHAPE: a `dir/*` entry claiming a path nested deeper than one level is refused (40),
# because the check-time bash matcher claims it and build's git `:(glob)` pathspec drops it.
# =======================================================================

# make_nested_repo -- make_repo plus one path nested two levels under sliceA/ on the work ref.
make_nested_repo() {
  local d
  d="$(make_repo)"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/sliceA/nested"
  echo deep >"$d/sliceA/nested/deep.txt"
  git -C "$d" add sliceA >/dev/null 2>&1
  git -C "$d" commit -q -m "a nested path appears under sliceA/" >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

repo="$(make_nested_repo)"
run_ss_stdin "$repo" "$(base_doc)" check
if [ "$LAST_CODE" -eq 40 ] \
  && printf '%s' "$LAST_OUT" | grep -q 'REFUSED: slice-series.sh: glob_drops_nested_paths:' \
  && printf '%s' "$LAST_OUT" | grep -qF 'sliceA/nested/deep.txt' \
  && printf '%s' "$LAST_OUT" | grep -qF "Declare 'sliceA/'"; then
  common_test_pass "glob shape: a sliceA/* entry claiming a two-level-deep path refuses 40, naming the dropped path and the trailing-slash fix"
else
  common_test_fail "glob shape: dir/* divergence refusal" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# The trailing-slash form absorbs the nested path in BOTH matchers: check passes, and build
# actually carries the nested path into the slice's tree (the half a `dir/*` entry drops).
repo="$(make_nested_repo)"
doc="$(base_doc | jq '.slices[0].paths = ["sliceA/"]')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
gs_a_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
gs_has_nested="$(git -C "$repo" ls-tree -r --name-only "${gs_a_commit:-HEAD}" 2>/dev/null | grep -cF "sliceA/nested/deep.txt" || true)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$gs_a_commit" ] && [ "$gs_has_nested" -eq 1 ]; then
  common_test_pass "glob shape: the trailing-slash form passes check AND carries the nested path into the built tree"
else
  common_test_fail "glob shape: trailing-slash form" "exit=${LAST_CODE} sliceA_commit=${gs_a_commit} nested_in_tree=${gs_has_nested} out=${LAST_OUT}"
fi
rm -rf "$repo"

# `dir/**` is accepted unchanged -- the refusal is scoped to the `/*` shape alone.
repo="$(make_nested_repo)"
run_ss_stdin "$repo" "$(base_doc | jq '.slices[0].paths = ["sliceA/**"]')" check
if [ "$LAST_CODE" -eq 0 ]; then
  common_test_pass "glob shape: a sliceA/** entry is accepted unchanged"
else
  common_test_fail "glob shape: dir/** accepted" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# A `dir/*` entry whose match set is only one level deep is matched identically by both
# matchers and is refused by nothing -- the refusal is conditioned on ACTUAL divergence, never
# on the entry's shape alone.
repo="$(make_repo)"
run_ss_stdin "$repo" "$(base_doc)" check
if [ "$LAST_CODE" -eq 0 ]; then
  common_test_pass "glob shape: a one-level sliceA/* entry is not refused (the refusal is divergence-conditioned, not shape-conditioned)"
else
  common_test_fail "glob shape: one-level dir/* accepted" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# =======================================================================
# content_commit: a path-grain slice reads its declared paths' content from a NAMED EARLIER
# COMMIT, so finished work sitting under an in-progress task's later commits can be held back
# at path grain instead of withholding the whole file.
# =======================================================================

# make_content_commit_repo -- make_repo plus a LATER commit on the work ref that rewrites
# sliceA/f1.txt. Echoes two lines: the repo path, then the earlier commit (where f1.txt still
# reads "one").
make_content_commit_repo() {
  local d earlier
  d="$(make_repo)"
  git -C "$d" checkout -q "$BRANCH_WORK"
  earlier="$(git -C "$d" rev-parse HEAD)"
  echo two >"$d/sliceA/f1.txt"
  git -C "$d" add sliceA >/dev/null 2>&1
  git -C "$d" commit -q -m "an in-progress task's later commit rewrites f1.txt" >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s\n' "$d"
  printf '%s\n' "$earlier"
}

mapfile -t cc_fixture < <(make_content_commit_repo)
repo="${cc_fixture[0]}"
cc_earlier="${cc_fixture[1]}"
doc="$(base_doc | jq --arg c "$cc_earlier" '.slices[0].content_commit = $c')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
cc_a_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
cc_f1_content="$(git -C "$repo" show "${cc_a_commit:-HEAD}:sliceA/f1.txt" 2>/dev/null || true)"
cc_tip_content="$(git -C "$repo" show "${BRANCH_WORK}:sliceA/f1.txt" 2>/dev/null || true)"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$cc_a_commit" ] \
  && [ "$cc_f1_content" = "one" ] && [ "$cc_tip_content" = "two" ]; then
  common_test_pass "content_commit: the built slice carries the NAMED EARLIER commit's content, not the work tip's"
else
  common_test_fail "content_commit: earlier content" "exit=${LAST_CODE} sliceA_commit=${cc_a_commit} built_f1=[${cc_f1_content}] tip_f1=[${cc_tip_content}] out=${LAST_OUT}"
fi
rm -rf "$repo"

# The control: the SAME fixture with no content_commit builds the work tip's content, so the
# row above is attributable to the field and not to the fixture.
mapfile -t cc_fixture < <(make_content_commit_repo)
repo="${cc_fixture[0]}"
printf '%s' "$(base_doc)" >"$repo/candidate.json"
run_ss "$repo" build candidate.json
cc_a_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
cc_f1_content="$(git -C "$repo" show "${cc_a_commit:-HEAD}:sliceA/f1.txt" 2>/dev/null || true)"
if [ "$LAST_CODE" -eq 0 ] && [ "$cc_f1_content" = "two" ]; then
  common_test_pass "content_commit (control): with no content_commit the slice carries the work tip's content"
else
  common_test_fail "content_commit control" "exit=${LAST_CODE} built_f1=[${cc_f1_content}] out=${LAST_OUT}"
fi
rm -rf "$repo"

# content_commit composes with paths rather than replacing them: it is NOT refused as a mixed
# series the way cut_commit alongside a non-empty paths is (39).
mapfile -t cc_fixture < <(make_content_commit_repo)
repo="${cc_fixture[0]}"
cc_earlier="${cc_fixture[1]}"
run_ss_stdin "$repo" "$(base_doc | jq --arg c "$cc_earlier" '.slices[0].content_commit = $c')" check
if [ "$LAST_CODE" -eq 0 ]; then
  common_test_pass "content_commit: composes with a non-empty paths, never refused as mixed_series_cut_commit (39)"
else
  common_test_fail "content_commit: composes with paths" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# An unresolvable content_commit refuses 41.
repo="$(make_repo)"
run_ss_stdin "$repo" "$(base_doc | jq '.slices[0].content_commit = "0000000000000000000000000000000000000000"')" check
assert_refusal "content_commit: an unresolvable commit refuses 41 content_commit_off_history" 41 content_commit_off_history
rm -rf "$repo"

# A content_commit off the work ref's history refuses 41.
repo="$(make_repo)"
git -C "$repo" checkout -q -b sidebranch "$BRANCH_TARGET"
echo side >"$repo/side.txt"
git -C "$repo" add side.txt >/dev/null 2>&1
git -C "$repo" commit -q -m "a commit on a side branch" >/dev/null 2>&1
cc_side="$(git -C "$repo" rev-parse HEAD)"
git -C "$repo" checkout -q "$BRANCH_TARGET"
run_ss_stdin "$repo" "$(base_doc | jq --arg c "$cc_side" '.slices[0].content_commit = $c')" check
assert_refusal "content_commit: a commit off the work ref's history refuses 41 content_commit_off_history" 41 content_commit_off_history
rm -rf "$repo"

# =====================================================================
# Static assertions over commands/slice.md: ALL READY, NOT NEXT (carried forward into D4). One
# invocation evaluates every open milestone candidate -- now inside STEP 4's own unit-set walk,
# never STEP 1's admission check (D4 moved milestone/task maturity resolution out of STEP 1
# entirely; see the admission-relocation checks earlier in this file) -- and drafts every ready
# one as a commit-cut slice; a refusing candidate is reported with its clause and refuses
# nothing. STEP 6 can still build a declared-but-unbuilt slice over the whole series.
# =====================================================================

ar_step4_line="$(grep -n '^### STEP 4: ' "$CMD" | head -1 | cut -d: -f1 || true)"
ar_step5_line="$(grep -n '^### STEP 5: ' "$CMD" | head -1 | cut -d: -f1 || true)"
ar_step6_line="$(grep -n '^### STEP 6:' "$CMD" | head -1 | cut -d: -f1 || true)"
ar_step7_line="$(grep -n '^### STEP 7:' "$CMD" | head -1 | cut -d: -f1 || true)"

# 1/2/4. STEP 4's own unit-set walk (D4) evaluates EVERY non-closed, ready-or-not milestone in
#    roadmap_milestones array order (the plural resolution), and a non-ready entry is reported
#    with its clause and refuses nothing -- carried forward from the pre-D4 "all ready, not
#    next" fix, generalized from milestone-only to the unit concept D4 introduces.
if [ -n "$ar_step4_line" ] && [ -n "$ar_step5_line" ]; then
  ar_step4_body="$(sed -n "${ar_step4_line},$((ar_step5_line - 1))p" "$CMD")"
  if printf '%s\n' "$ar_step4_body" | grep -qF 'Milestone units' \
    && printf '%s\n' "$ar_step4_body" | grep -qF 'is not `closed`' \
    && printf '%s\n' "$ar_step4_body" | grep -qF 'returns `ready`' \
    && printf '%s\n' "$ar_step4_body" | grep -qF 'it refuses nothing'; then
    common_test_pass "all-ready/D4: STEP 4's unit-set walk evaluates every non-closed milestone in array order, and a non-ready entry refuses nothing"
  else
    common_test_fail "all-ready/D4: STEP 4 unit-set resolution" "$ar_step4_body"
  fi
else
  common_test_fail "all-ready/D4: could not bound STEP 4 against STEP 5" "step4=[${ar_step4_line}] step5=[${ar_step5_line}]"
fi

# 2. STEP 6 carries a build arm for a declared-but-unbuilt proposed slice, placed strictly above
#    the pre-existing rebuild-due bullet (which presupposes an already-built commit).
ar_unbuilt_line="$(grep -n -F '**A declared-but-unbuilt slice**' "$CMD" | head -1 | cut -d: -f1 || true)"
ar_rebuild_line="$(grep -n -F '**A rebuild due**' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$ar_unbuilt_line" ] && [ -n "$ar_rebuild_line" ] && [ -n "$ar_step6_line" ] && [ -n "$ar_step7_line" ] \
  && [ "$ar_step6_line" -lt "$ar_unbuilt_line" ] && [ "$ar_unbuilt_line" -lt "$ar_rebuild_line" ] \
  && [ "$ar_rebuild_line" -lt "$ar_step7_line" ]; then
  common_test_pass "all-ready: STEP 6's declared-but-unbuilt build arm sits inside STEP 6, strictly above the rebuild-due bullet"
else
  common_test_fail "all-ready: STEP 6 unbuilt build arm placement" "step6=[${ar_step6_line}] unbuilt=[${ar_unbuilt_line}] rebuild=[${ar_rebuild_line}] step7=[${ar_step7_line}]"
fi

# 3. That arm builds the WHOLE series rather than one slice at a time -- a chain's later slices
#    take their parent from the predecessor's commit built in the same invocation, which
#    `build --only <id>` cannot supply.
if [ -n "$ar_unbuilt_line" ]; then
  ar_unbuilt_body="$(sed -n "${ar_unbuilt_line},$((ar_unbuilt_line + 16))p" "$CMD")"
  ar_unbuilt_body_flat="$(printf '%s\n' "$ar_unbuilt_body" | tr '\n' ' ' | tr -s ' ')"
  if printf '%s' "$ar_unbuilt_body_flat" | grep -qF 'over the whole series' \
    && printf '%s' "$ar_unbuilt_body_flat" | grep -qF 'not `build --only <id>` per slice'; then
    common_test_pass "all-ready: the declared-but-unbuilt arm builds the whole series, never one slice at a time"
  else
    common_test_fail "all-ready: unbuilt arm build scope" "$ar_unbuilt_body"
  fi
fi

# 8. Behavioural backstop for the drafter's own glob choice: a trailing-slash entry and a
#    dir/** entry both validate against a nested-path fixture, while the dir/* form the drafter
#    must never emit refuses. (The library-level proof that a READY milestone behind a refusing
#    one is now reachable lives in test-milestone-maturity-lib.sh's plural-resolver group.)
repo="$(make_nested_repo)"
run_ss_stdin "$repo" "$(base_doc | jq '.slices[0].paths = ["sliceA/"]')" check
ar_slash_code="$LAST_CODE"
run_ss_stdin "$repo" "$(base_doc | jq '.slices[0].paths = ["sliceA/**"]')" check
ar_dstar_code="$LAST_CODE"
run_ss_stdin "$repo" "$(base_doc)" check
ar_star_code="$LAST_CODE"
rm -rf "$repo"
if [ "$ar_slash_code" -eq 0 ] && [ "$ar_dstar_code" -eq 0 ] && [ "$ar_star_code" -eq 40 ]; then
  common_test_pass "all-ready: against a nested-path fixture the two forms the drafter may emit validate and the one it must never emit refuses 40"
else
  common_test_fail "all-ready: drafter glob forms" "slash=${ar_slash_code} dstar=${ar_dstar_code} star=${ar_star_code}"
fi

# =======================================================================
# STACK MODE: the local target is fast-forwarded onto the last built slice, no slice branch is
# pushed, and the command prints ONE target line for the whole series.
# =======================================================================

# make_stack_repo -- make_repo with the checkout moved to the WORK branch (the posture /slice
# actually runs from) and a stack-mode candidate document already written. Echoes the repo path.
make_stack_repo() {
  local d
  d="$(make_repo)"
  git -C "$d" checkout -q "$BRANCH_WORK"
  base_doc | jq '.landing_mode = "squash"' >"$d/candidate.json"
  printf '%s' "$d"
}

repo="$(make_stack_repo)"
st_target_before="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
run_ss "$repo" build candidate.json
st_sliceB_commit="$(doc_field "$repo/candidate.json" sliceB commit)"
st_target_after="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
st_line="$(printf '%s\n' "$LAST_OUT" | grep -c "^TARGET ${BRANCH_TARGET} advanced " || true)"
rm -rf "$repo"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$st_sliceB_commit" ] \
  && [ "$st_target_after" = "$st_sliceB_commit" ] \
  && [ "$st_target_before" != "$st_target_after" ] \
  && [ "${st_line:-0}" -eq 1 ]; then
  common_test_pass "stack mode: the local target is fast-forwarded onto the LAST built slice, reported by exactly one TARGET line"
else
  common_test_fail "stack mode: target advance" "exit=${LAST_CODE} before=${st_target_before} after=${st_target_after} sliceB=${st_sliceB_commit} target_lines=${st_line} out=${LAST_OUT}"
fi

# No slice branch is pushed and no remote is contacted: the script contains no push invocation at
# all (the suite's own static assertion above pins that over the whole file), and the fixture has
# no remote configured, so a push attempt would have failed loudly rather than silently.
repo="$(make_stack_repo)"
run_ss "$repo" build candidate.json
st_remotes="$(git -C "$repo" remote | wc -l | tr -d ' ')"
st_remote_refs="$(git -C "$repo" for-each-ref --format='%(refname)' refs/remotes/ | wc -l | tr -d ' ')"
rm -rf "$repo"
if [ "$LAST_CODE" -eq 0 ] && [ "$st_remotes" -eq 0 ] && [ "$st_remote_refs" -eq 0 ]; then
  common_test_pass "stack mode: the build advances the target and creates no remote-tracking ref -- nothing was pushed"
else
  common_test_fail "stack mode: no push" "exit=${LAST_CODE} remotes=${st_remotes} remote_refs=${st_remote_refs} out=${LAST_OUT}"
fi

# The worktree guard: with the target branch CHECKED OUT, the advance refuses by name rather
# than moving a ref under it. The slices themselves are still built -- the refusal is on the
# advance, which runs after the loop.
repo="$(make_repo)" # make_repo's own final checkout is the target branch
base_doc | jq '.landing_mode = "squash"' >"$repo/candidate.json"
wg_target_before="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
run_ss "$repo" build candidate.json
wg_target_after="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
rm -rf "$repo"
if [ "$LAST_CODE" -eq 42 ] \
  && printf '%s' "$LAST_OUT" | grep -q 'REFUSED: slice-series.sh: target_checked_out_in_worktree:' \
  && printf '%s' "$LAST_OUT" | grep -qF "refs/heads/${BRANCH_TARGET}" \
  && [ "$wg_target_before" = "$wg_target_after" ]; then
  common_test_pass "stack mode: the target advance refuses 42 BY NAME when the target branch is checked out, and moves the ref no further"
else
  common_test_fail "stack mode: worktree guard" "exit=${LAST_CODE} before=${wg_target_before} after=${wg_target_after} out=${LAST_OUT}"
fi

# The fast-forward guard. The resolved target is the REMOTE-TRACKING ref (ss_resolve_target_commit
# prefers refs/remotes/<remote>/<branch>), so the ancestry check passes against it while the
# LOCAL branch of the same name has moved somewhere else entirely -- the real-world shape of a
# local target left behind by an earlier landing. The advance is refused (43), never forced.
repo="$(make_repo)"
git -C "$repo" checkout -q "$BRANCH_WORK"
base_doc | jq --arg r "$REMOTE_NAME" '.landing_mode = "squash" | .target.remote = $r' >"$repo/candidate.json"
git -C "$repo" update-ref "refs/remotes/${REMOTE_NAME}/${BRANCH_TARGET}" "$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
git -C "$repo" update-ref "refs/heads/${BRANCH_TARGET}" \
  "$(GIT_AUTHOR_NAME=T GIT_AUTHOR_EMAIL=t@e.com GIT_COMMITTER_NAME=T GIT_COMMITTER_EMAIL=t@e.com \
     git -C "$repo" commit-tree "$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}^{tree}")" \
       -p "$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")" -m "the local target diverges")"
ff_target_before="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
run_ss "$repo" build candidate.json
ff_target_after="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
rm -rf "$repo"
if [ "$LAST_CODE" -eq 43 ] \
  && printf '%s' "$LAST_OUT" | grep -q 'REFUSED: slice-series.sh: target_advance_not_fast_forward:' \
  && [ "$ff_target_before" = "$ff_target_after" ]; then
  common_test_pass "stack mode: a non-fast-forward target advance refuses 43 and the local target is left where it was"
else
  common_test_fail "stack mode: fast-forward guard" "exit=${LAST_CODE} before=${ff_target_before} after=${ff_target_after} out=${LAST_OUT}"
fi

# `build --only <id>` never advances the target: it materializes one slice and must not imply
# the whole chain has landed.
repo="$(make_stack_repo)"
only_target_before="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
run_ss "$repo" build --only sliceA candidate.json
only_target_after="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
only_a_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
rm -rf "$repo"
if [ "$LAST_CODE" -eq 0 ] && [ -n "$only_a_commit" ] \
  && [ "$only_target_before" = "$only_target_after" ] \
  && ! printf '%s' "$LAST_OUT" | grep -q '^TARGET '; then
  common_test_pass "stack mode: build --only <id> builds its one slice and leaves the target exactly where it was"
else
  common_test_fail "stack mode: --only does not advance" "exit=${LAST_CODE} before=${only_target_before} after=${only_target_after} sliceA=${only_a_commit} out=${LAST_OUT}"
fi

# `pr` mode never advances the target either: the advance is the stack mode's own mechanism.
repo="$(make_repo)"
git -C "$repo" checkout -q "$BRANCH_WORK"
base_doc >"$repo/candidate.json" # landing_mode absent -- pr
pr_target_before="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
run_ss "$repo" build candidate.json
pr_target_after="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
rm -rf "$repo"
if [ "$LAST_CODE" -eq 0 ] && [ "$pr_target_before" = "$pr_target_after" ] \
  && ! printf '%s' "$LAST_OUT" | grep -q '^TARGET '; then
  common_test_pass "stack mode: pr mode leaves the target untouched -- the advance belongs to the stack mode alone"
else
  common_test_fail "stack mode: pr mode does not advance" "exit=${LAST_CODE} before=${pr_target_before} after=${pr_target_after} out=${LAST_OUT}"
fi

# A `landing_mode` of "stack" -- the FLAG's own spelling -- loads rather than refusing 10, and a
# document carrying the stored "squash" value keeps working. The two are the same mode.
repo="$(make_repo)"
run_ss_stdin "$repo" "$(base_doc | jq '.landing_mode = "stack"')" check
lm_stack_code="$LAST_CODE"
run_ss_stdin "$repo" "$(base_doc | jq '.landing_mode = "squash"')" check
lm_squash_code="$LAST_CODE"
run_ss_stdin "$repo" "$(base_doc | jq '.landing_mode = "rebase"')" check
lm_bad_code="$LAST_CODE"
rm -rf "$repo"
if [ "$lm_stack_code" -eq 0 ] && [ "$lm_squash_code" -eq 0 ] && [ "$lm_bad_code" -eq 10 ]; then
  common_test_pass "stack mode: landing_mode accepts both the flag spelling 'stack' and the stored value 'squash', and still refuses an unrecognised value (10)"
else
  common_test_fail "stack mode: landing_mode vocabulary" "stack=${lm_stack_code} squash=${lm_squash_code} bad=${lm_bad_code}"
fi

# `landing-mode set stack` stores the CANONICAL value, so a record written by the new flag is
# readable by anything still comparing against "squash".
repo="$(make_repo)"
run_ss "$repo" landing-mode set stack
lm_set_code="$LAST_CODE"
lm_recorded="$(jq -r '.mode' "$repo/specs/.orchestration/slice-landing-mode.json" 2>/dev/null || true)"
run_ss "$repo" landing-mode get
lm_get_out="$LAST_OUT"
rm -rf "$repo"
if [ "$lm_set_code" -eq 0 ] && [ "$lm_recorded" = "squash" ] && [ "$lm_get_out" = "mode=squash source=last-used" ]; then
  common_test_pass "stack mode: 'landing-mode set stack' stores the canonical \"squash\" value and reads back as mode=squash"
else
  common_test_fail "stack mode: landing-mode set stack" "exit=${lm_set_code} recorded=${lm_recorded} get=[${lm_get_out}]"
fi

# =======================================================================
# MERGE-UP: one tree-preserving merge of the target into the work ref, per series.
# =======================================================================

# Before any slice has landed the target is already an ancestor of the work ref, so merge-up is
# a reported no-op that moves nothing.
repo="$(make_stack_repo)"
mu_work_before="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_WORK}")"
run_ss "$repo" merge-up candidate.json
mu_work_after="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_WORK}")"
rm -rf "$repo"
if [ "$LAST_CODE" -eq 0 ] && [ "$mu_work_before" = "$mu_work_after" ] \
  && printf '%s' "$LAST_OUT" | grep -q '^MERGE-UP not needed: '; then
  common_test_pass "merge-up: a target already an ancestor of the work ref is a reported no-op that moves no ref"
else
  common_test_fail "merge-up: no-op case" "exit=${LAST_CODE} before=${mu_work_before} after=${mu_work_after} out=${LAST_OUT}"
fi

# The real case: a stack landing puts a NEW commit on the target that is a content subset of the
# work ref and NOT in its ancestry, so `check` refuses 22 for every later cut. One merge-up makes
# the target an ancestor again, KEEPS THE WORK REF'S TREE, and records two parents -- after which
# `check` passes again. This is the whole per-landing hand merge, replaced by one command step.
repo="$(make_stack_repo)"
run_ss "$repo" build candidate.json # advances the local target onto sliceB
mu_build_code="$LAST_CODE"
# The remote-equivalent landing: a fresh commit on the target carrying the same content, with no
# shared history -- the same squash-recognition shape make_reconcile_repo already uses.
mu_landed="$(GIT_AUTHOR_NAME=T GIT_AUTHOR_EMAIL=t@e.com GIT_COMMITTER_NAME=T GIT_COMMITTER_EMAIL=t@e.com \
  git -C "$repo" commit-tree "$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}^{tree}")" -m "the target absorbs the series")"
git -C "$repo" update-ref "refs/heads/${BRANCH_TARGET}" "$mu_landed"
# Point the document at the local target branch so `check`/`merge-up` resolve the landed commit.
run_ss "$repo" check candidate.json
mu_check_before="$LAST_CODE"
mu_work_tree_before="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_WORK}^{tree}")"
mu_work_tip_before="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_WORK}")"
run_ss "$repo" merge-up candidate.json
mu_code="$LAST_CODE"
mu_work_tip_after="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_WORK}")"
mu_work_tree_after="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_WORK}^{tree}")"
mu_parents="$(git -C "$repo" rev-list --parents -n1 "refs/heads/${BRANCH_WORK}" | wc -w | tr -d ' ')"
mu_is_ancestor=1
git -C "$repo" merge-base --is-ancestor "refs/heads/${BRANCH_TARGET}" "refs/heads/${BRANCH_WORK}" 2>/dev/null || mu_is_ancestor=0
rm -rf "$repo"
if [ "$mu_build_code" -eq 0 ] && [ "$mu_check_before" -eq 22 ] && [ "$mu_code" -eq 0 ] \
  && [ "$mu_work_tree_before" = "$mu_work_tree_after" ] \
  && [ "$mu_work_tip_before" != "$mu_work_tip_after" ] \
  && [ "$mu_parents" -eq 3 ] \
  && [ "$mu_is_ancestor" -eq 1 ]; then
  common_test_pass "merge-up: a landed target that refused 22 becomes an ancestor again through ONE two-parent, tree-preserving merge commit"
else
  common_test_fail "merge-up: real case" "build=${mu_build_code} check_before=${mu_check_before} merge_up=${mu_code} tree_before=${mu_work_tree_before} tree_after=${mu_work_tree_after} tip_before=${mu_work_tip_before} tip_after=${mu_work_tip_after} parent_tokens=${mu_parents} is_ancestor=${mu_is_ancestor} out=${LAST_OUT}"
fi

# merge-up refuses a document recording no work_ref.name: there is no ref to move.
repo="$(make_stack_repo)"
mu_pin="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_WORK}")"
jq --arg c "$mu_pin" '.work_ref = {"name": "", "commit": $c}' "$repo/candidate.json" >"$repo/candidate2.json"
run_ss "$repo" merge-up candidate2.json
assert_refusal "merge-up: a document recording no work_ref.name refuses 21 work_ref_unresolvable" 21 work_ref_unresolvable
rm -rf "$repo"

# =====================================================================================
# done_ids: two full-authored-membership reads inside slice-series.sh (PR-body member titles
# and the milestone-close candidate predicate) must read task_ids UNION done_ids, never
# task_ids alone -- a milestone "ready to cut" has, by construction, every member already
# pruned into done_ids by state-write.sh, so a task_ids-only read would empty itself for
# exactly the milestones these two jq expressions exist to act on. Exercised directly against
# the fixed jq expression (extracted verbatim from slice-series.sh) rather than through the
# full git/merge/close workflow those two call sites sit inside, which a unit-scale fixture
# cannot cheaply reach.
# =====================================================================================

# member_titles-shaped expression: a milestone whose only batch is wholly pruned still yields
# every declared member, in task_ids-then-done_ids order.
STATE_DONEIDS_TITLES='{
  "active_projects": [{"project_number": 80, "title": "Still open"}],
  "roadmap_milestones": [
    {"id": "MDONE", "batches": [{"task_ids": [80], "done_ids": [81]}]}
  ]
}'
ARCHIVE_DONEIDS='{"completed_projects": [{"project_number": 81, "title": "Already done"}]}'
titles_doneids="$(echo "$STATE_DONEIDS_TITLES" | jq -j --arg id "MDONE" --slurpfile arch <(echo "$ARCHIVE_DONEIDS") '
  ($arch[0] // {}) as $a
  | [ ($a.archived_projects // [])[], ($a.completed_projects // [])[], ($a.abandoned_projects // [])[] ] as $archived
  | (.active_projects // []) as $ap
  | ( (.roadmap_milestones // []) | map(select((.id | tostring) == $id)) | .[0] ) as $m
  | ( [ ($m.batches // [])[] | ((.task_ids // []) + (.done_ids // []))[] ] ) as $mids
  | ( reduce $mids[] as $mid ([]; if any(.[]; . == $mid) then . else . + [$mid] end) ) as $ordered
  | $ordered[] as $mid
  | first( ($ap[] | select(.project_number == $mid) | .title),
           ($archived[] | select(.project_number == $mid) | .title) )
  | . + "\u0000"
' | tr '\0' '|')"
if [ "$titles_doneids" = "Still open|Already done|" ]; then
  common_test_pass "done_ids: PR-body member-titles reads task_ids union done_ids, in declared order"
else
  common_test_fail "done_ids: expected 'Still open|Already done|'" "$titles_doneids"
fi

# close-candidate expression: a milestone whose only member is already in done_ids (task_ids
# empty) is still found as a close candidate once that member is done. Sources
# MILESTONE_MATURITY_JQ_DEFS directly from the source-store lib (never the deploy tree, whose
# freshness this ad hoc expression test does not depend on).
# shellcheck source=../../core/scripts/lib/milestone-maturity-lib.sh disable=SC1091
source "$EXT_ROOT/core/scripts/lib/milestone-maturity-lib.sh"
STATE_DONEIDS_CLOSE='{
  "active_projects": [{"project_number": 82, "status": "completed"}],
  "roadmap_milestones": [
    {"id": "MDONE2", "progress": {"status": "active"}, "batches": [{"task_ids": [], "done_ids": [82]}]}
  ]
}'
close_doneids="$(echo "$STATE_DONEIDS_CLOSE" | jq -c --argjson ids '["MDONE2"]' --slurpfile arch <(echo '{}') "${MILESTONE_MATURITY_JQ_DEFS}"'
  def terminal: ["completed","abandoned","expanded"];
  ($arch[0] // {}) as $a
  | (.active_projects // []) as $ap
  | milestone_maturity_done_open($a; $ap; terminal) as $mm
  | [ (.roadmap_milestones // [])[]
      | select((.progress.status // "") != "closed")
      | select((.id | tostring) as $mid | $ids | index($mid) != null)
      | . as $m
      | ([($m.batches // [])[] | ((.task_ids // []) + (.done_ids // []))[]] | unique) as $members
      | select(($members | length) > 0)
      | select(($members - $mm.done) | length == 0)
      | (.id | tostring)
    ]
')"
if [ "$close_doneids" = '["MDONE2"]' ]; then
  common_test_pass "done_ids: close-candidate predicate reads task_ids union done_ids and still finds a wholly-pruned milestone"
else
  common_test_fail "done_ids: expected [\"MDONE2\"]" "$close_doneids"
fi

# =====================================================================
# `narrow` -- turns a skeleton whose slices carry un-narrowed unions into a candidate `check`
# accepts. One fixture repository carries every shape the rules name; each case below asserts on
# `narrow`'s own output and, where stated, on `check` of the document it emitted.
#
# The difference this fixture produces (target -> work), 15 paths in the --name-only set:
#   A  keep/k1.txt, keep/deep/k2.txt      one slice's directory entry, wholly owned
#   A  dirA/x.txt, dirA/sub/y.txt         a directory entry against another slice's exact entry
#   A  empty/z.txt                        a directory entry against a later slice's exact entry
#   A  odd/[id]/p.txt, odd/plain.txt      a path containing a wildcard character
#   M  shared/a.txt, shared/b.txt         two slices naming the same exact path
#   A  solo/only.txt                      one slice's exact entry, also named by a pending claim
#   D  gone/removed.txt                   a pure deletion
#   R  old/name.txt -> fresh/renamed.txt  a rename whose halves share no substring
#   A  specs/state.json                   under the standing hold-back
#   A  later/pending.txt                  named only by a pending claim
#   A  stray/unowned.txt                  named by nobody
# =====================================================================
make_repo_narrow() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  mkdir -p "$d/gone" "$d/old" "$d/shared"
  echo base >"$d/README.md"
  echo doomed >"$d/gone/removed.txt"
  printf 'line one\nline two\nline three\nline four\n' >"$d/old/name.txt"
  echo base >"$d/shared/a.txt"
  echo base >"$d/shared/b.txt"
  git -C "$d" add -- README.md gone/removed.txt old/name.txt shared/a.txt shared/b.txt >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" checkout -q "$BRANCH_WORK"
  mkdir -p "$d/keep/deep" "$d/dirA/sub" "$d/empty" "$d/odd/[id]" "$d/solo" "$d/fresh" \
    "$d/specs" "$d/later" "$d/stray"
  echo one >"$d/keep/k1.txt"
  echo one >"$d/keep/deep/k2.txt"
  echo one >"$d/dirA/x.txt"
  echo one >"$d/dirA/sub/y.txt"
  echo one >"$d/empty/z.txt"
  echo one >"$d/odd/[id]/p.txt"
  echo one >"$d/odd/plain.txt"
  echo changed >"$d/shared/a.txt"
  echo changed >"$d/shared/b.txt"
  echo one >"$d/solo/only.txt"
  echo '{}' >"$d/specs/state.json"
  echo one >"$d/later/pending.txt"
  echo one >"$d/stray/unowned.txt"
  git -C "$d" rm -q -- gone/removed.txt >/dev/null 2>&1
  git -C "$d" mv old/name.txt fresh/renamed.txt
  git -C "$d" add -- keep/k1.txt keep/deep/k2.txt dirA/x.txt dirA/sub/y.txt empty/z.txt \
    'odd/[id]/p.txt' odd/plain.txt shared/a.txt shared/b.txt solo/only.txt specs/state.json \
    later/pending.txt stray/unowned.txt >/dev/null 2>&1
  git -C "$d" commit -q -m work >/dev/null 2>&1
  git -C "$d" checkout -q "$BRANCH_TARGET"
  printf '%s' "$d"
}

# narrow_skeleton -- three slices in series order (E, A, B) carrying un-narrowed unions, plus
# one pending claim. E's only entry is a directory a later slice names exactly, so resolution
# empties it.
narrow_skeleton() {
  cat <<EOF
{
  "series_id": "n1",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "not_landing": [],
  "slices": [
    {"id": "E", "title": "E", "paths": ["empty/"], "depends_on": [], "over_bar_reason": "", "state": "proposed"},
    {"id": "A", "title": "A", "paths": ["keep/", "dirA/", "empty/z.txt", "odd/", "shared/a.txt", "shared/b.txt", "solo/only.txt", "gone/removed.txt", "fresh/renamed.txt", "specs/state.json", "nowhere/missing.txt"], "depends_on": ["E"], "over_bar_reason": "", "state": "proposed"},
    {"id": "B", "title": "B", "paths": ["dirA/sub/y.txt", "odd/plain.txt", "shared/a.txt", "shared/", "specs/state.json"], "depends_on": [], "over_bar_reason": "", "state": "proposed"}
  ],
  "pending_claims": [
    {"id": "P", "paths": ["later/pending.txt", "solo/only.txt", "dirA/x.txt"]}
  ]
}
EOF
}

# run_narrow <repo> <skeleton-json> -- sets NARROW_OUT (stdout only) and NARROW_CODE.
run_narrow() {
  local repo="$1" doc="$2"
  NARROW_OUT="$(cd "$repo" && printf '%s' "$doc" | bash .claude/scripts/slice-series.sh narrow - 2>/dev/null)"
  NARROW_CODE=$?
}

# narrow_paths <id> -- the emitted document's paths for one slice, compact JSON.
narrow_paths() {
  printf '%s' "$NARROW_OUT" | jq -c --arg id "$1" '.document.slices[] | select(.id == $id) | .paths'
}

repo="$(make_repo_narrow)"
narrow_before="$(git -C "$repo" status --porcelain; git -C "$repo" rev-parse HEAD; git -C "$repo" for-each-ref)"
run_narrow "$repo" "$(narrow_skeleton)"
narrow_after="$(git -C "$repo" status --porcelain; git -C "$repo" rev-parse HEAD; git -C "$repo" for-each-ref)"
if [ "$NARROW_CODE" -eq 0 ] \
  && printf '%s' "$NARROW_OUT" | jq -e 'has("document") and has("report") and (.document | has("pending_claims") | not)' >/dev/null 2>&1 \
  && [ "$narrow_before" = "$narrow_after" ]; then
  common_test_pass "narrow: emits one {document, report} object, drops pending_claims from the document, and writes nothing"
else
  common_test_fail "narrow: output shape / writes-nothing" "exit=${NARROW_CODE} out=${NARROW_OUT}"
fi

# Case 1: a directory entry its slice wholly owns is kept verbatim; an exact entry with no
# difference hit is dropped.
a_paths="$(narrow_paths A)"
if printf '%s' "$a_paths" | jq -e 'index("keep/") != null and index("nowhere/missing.txt") == null' >/dev/null 2>&1; then
  common_test_pass "narrow case 1: a wholly owned directory entry is kept verbatim and an entry with no difference hit is dropped"
else
  common_test_fail "narrow case 1" "A.paths=${a_paths}"
fi

# Case 2: an entry under the standing hold-back is dropped from every slice, and the path is
# not folded into not_landing either (the standing set already covers it).
if printf '%s' "$NARROW_OUT" | jq -e '
    ([.document.slices[].paths[]] | index("specs/state.json")) == null
    and (.document.not_landing | index("specs/state.json")) == null
    and .report.counts.standing == 1' >/dev/null 2>&1; then
  common_test_pass "narrow case 2: a specs/ entry is dropped from every slice and left to the standing hold-back"
else
  common_test_fail "narrow case 2" "$(printf '%s' "$NARROW_OUT" | jq -c '.document | {slices: [.slices[] | {id, paths}], not_landing}')"
fi

# Case 3: a union naming only a rename's NEW half yields the OLD half in old_path_claims.
if printf '%s' "$NARROW_OUT" | jq -e '
    (.document.slices[] | select(.id == "A") | .old_path_claims) == ["old/name.txt"]
    and (.document.slices[] | select(.id == "B") | .old_path_claims) == []' >/dev/null 2>&1; then
  common_test_pass "narrow case 3: the slice owning a rename's new half receives the old half in old_path_claims"
else
  common_test_fail "narrow case 3" "$(printf '%s' "$NARROW_OUT" | jq -c '[.document.slices[] | {id, old_path_claims}]')"
fi

# Case 4: a pure deletion stays in paths, never in old_path_claims.
if printf '%s' "$a_paths" | jq -e 'index("gone/removed.txt") != null' >/dev/null 2>&1; then
  common_test_pass "narrow case 4: a declared pure deletion stays in the owning slice's paths"
else
  common_test_fail "narrow case 4" "A.paths=${a_paths}"
fi

# Case 5: two slices naming the same exact path -- the earlier slice in document order owns it.
b_paths="$(narrow_paths B)"
if printf '%s' "$a_paths" | jq -e 'index("shared/a.txt") != null and index("shared/b.txt") != null' >/dev/null 2>&1 \
  && printf '%s' "$b_paths" | jq -e 'index("shared/a.txt") == null and index("shared/") == null' >/dev/null 2>&1 \
  && printf '%s' "$NARROW_OUT" | jq -e '.report.shared | any(.path == "shared/a.txt" and .owner == "A" and .others == ["B"])' >/dev/null 2>&1; then
  common_test_pass "narrow case 5: exact against exact goes to the earlier slice, and the path is reported shared"
else
  common_test_fail "narrow case 5" "A.paths=${a_paths} B.paths=${b_paths} shared=$(printf '%s' "$NARROW_OUT" | jq -c '.report.shared')"
fi

# Case 6: an exact entry beats a directory entry even when the directory's slice comes first,
# and the directory entry is replaced by the individual paths its slice still owns.
if printf '%s' "$b_paths" | jq -e 'index("dirA/sub/y.txt") != null' >/dev/null 2>&1 \
  && printf '%s' "$a_paths" | jq -e 'index("dirA/") == null and index("dirA/x.txt") != null and index("dirA/sub/y.txt") == null' >/dev/null 2>&1; then
  common_test_pass "narrow case 6: exact against directory goes to the exact claim and the directory entry is expanded"
else
  common_test_fail "narrow case 6" "A.paths=${a_paths} B.paths=${b_paths}"
fi

# Case 6b: an expanded path containing a wildcard character is emitted escaped, so it names
# only itself. Only the opening bracket needs the escape: a closing bracket with no live opening
# one is an ordinary character to both matchers.
if printf '%s' "$a_paths" | jq -e 'index("odd/\\[id]/p.txt") != null and index("odd/") == null' >/dev/null 2>&1; then
  common_test_pass "narrow case 6b: an expanded path containing a wildcard character is emitted glob-escaped"
else
  common_test_fail "narrow case 6b" "A.paths=${a_paths}"
fi

# Cases 7 and 8: a pending claim never takes a path from an included slice -- neither against
# an included directory claim (dirA/x.txt) nor against an included exact claim (solo/only.txt).
# Both are disclosed as pending_overlap. A path named ONLY by a pending claim is folded and
# reported pending.
if printf '%s' "$a_paths" | jq -e 'index("dirA/x.txt") != null and index("solo/only.txt") != null' >/dev/null 2>&1 \
  && printf '%s' "$NARROW_OUT" | jq -e '
      (.report.pending_overlap | map(.path)) == ["dirA/x.txt", "solo/only.txt"]
      and (.report.pending_overlap | all(.owner == "A" and .claimants == ["P"]))
      and .report.pending == [{"path": "later/pending.txt", "claimants": ["P"]}]
      and (.document.not_landing | index("later/pending.txt")) != null' >/dev/null 2>&1; then
  common_test_pass "narrow cases 7-8: a pending claim never takes a path from an included slice, and a pending-only path is folded and reported pending"
else
  common_test_fail "narrow cases 7-8" "A.paths=${a_paths} report=$(printf '%s' "$NARROW_OUT" | jq -c '.report | {pending_overlap, pending}')"
fi

# Case 10: a slice emptied by resolution is omitted, reported, and removed from depends_on.
if printf '%s' "$NARROW_OUT" | jq -e '
    ([.document.slices[].id]) == ["A", "B"]
    and .report.omitted_slices == ["E"]
    and (.document.slices[] | select(.id == "A") | .depends_on) == []' >/dev/null 2>&1; then
  common_test_pass "narrow case 10: a slice emptied by resolution is omitted, reported, and dropped from depends_on"
else
  common_test_fail "narrow case 10" "$(printf '%s' "$NARROW_OUT" | jq -c '{ids: [.document.slices[] | {id, depends_on}], omitted: .report.omitted_slices}')"
fi

# Case 11a: an unowned modified/added path is folded and reported defect.
if printf '%s' "$NARROW_OUT" | jq -e '
    .report.defect == ["stray/unowned.txt"]
    and (.document.not_landing | index("stray/unowned.txt")) != null
    and .report.unclaimed_deletions == []' >/dev/null 2>&1; then
  common_test_pass "narrow case 11a: an unowned added path is folded into not_landing and reported defect"
else
  common_test_fail "narrow case 11a" "$(printf '%s' "$NARROW_OUT" | jq -c '{nl: .document.not_landing, defect: .report.defect, u: .report.unclaimed_deletions}')"
fi

# The emitted document passes check, with the counts the fixture's own table predicts:
# 12 owned, 3 not landing (two folded, one standing).
emitted="$(printf '%s' "$NARROW_OUT" | jq -c '.document')"
run_ss_stdin "$repo" "$emitted" check
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^OK$' \
  && printf '%s' "$LAST_OUT" | grep -q '^assigned=12 unassigned=0 in_two_slices=0 not_landing=3$'; then
  common_test_pass "narrow: check accepts the emitted document (covers cases 3, 4, 5 and 6b at check time), assigned=12 unassigned=0 in_two_slices=0"
else
  common_test_fail "narrow: check of the emitted document" "expected exit 0 with assigned=12 unassigned=0 in_two_slices=0 not_landing=3, got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# Negative control for the case above: the SAME skeleton, un-narrowed, is refused by check --
# so the pass above is narrow's doing, not the fixture's.
run_ss_stdin "$repo" "$(narrow_skeleton | jq -c 'del(.pending_claims)')" check
if [ "$LAST_CODE" -ne 0 ]; then
  common_test_pass "narrow: the un-narrowed skeleton itself is refused by check (exit ${LAST_CODE}), so the passing check above is narrow's own effect"
else
  common_test_fail "narrow: un-narrowed negative control" "expected a refusal, got exit 0: ${LAST_OUT}"
fi

# Case 12: narrow on its own emitted document reproduces that document.
first_doc="$(printf '%s' "$NARROW_OUT" | jq -S '.document')"
run_narrow "$repo" "$emitted"
second_doc="$(printf '%s' "$NARROW_OUT" | jq -S '.document')"
if [ "$NARROW_CODE" -eq 0 ] && [ -n "$first_doc" ] && [ "$first_doc" = "$second_doc" ]; then
  common_test_pass "narrow case 12: running narrow on its own emitted document reproduces that document"
else
  common_test_fail "narrow case 12" "exit=${NARROW_CODE} first=${first_doc} second=${second_doc}"
fi

# Case 11b: an unowned D path is left unclaimed and reported, and check still refuses it by
# name (36). Same repository, the deletion's declaration removed from the skeleton.
run_narrow "$repo" "$(narrow_skeleton | jq -c '.slices[1].paths -= ["gone/removed.txt"]')"
emitted="$(printf '%s' "$NARROW_OUT" | jq -c '.document')"
run_ss_stdin "$repo" "$emitted" check
if printf '%s' "$NARROW_OUT" | jq -e '
    .report.unclaimed_deletions == [{"path": "gone/removed.txt", "status": "D"}]
    and (.document.not_landing | index("gone/removed.txt")) == null' >/dev/null 2>&1 \
  && [ "$LAST_CODE" -eq 36 ] \
  && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-series.sh: unclaimed_deletion_or_rename:.*gone/removed.txt"; then
  common_test_pass "narrow case 11b: an unowned deletion is reported unclaimed, never folded, and check still refuses it with exit 36"
else
  common_test_fail "narrow case 11b" "report=$(printf '%s' "$NARROW_OUT" | jq -c '.report.unclaimed_deletions') check exit=${LAST_CODE}: ${LAST_OUT}"
fi

# Case 11c: a rename whose NEW half nobody owns -- the new half is folded as defect and the old
# half is reported unclaimed with status R.
run_narrow "$repo" "$(narrow_skeleton | jq -c '.slices[1].paths -= ["fresh/renamed.txt"]')"
if printf '%s' "$NARROW_OUT" | jq -e '
    .report.unclaimed_deletions == [{"path": "old/name.txt", "status": "R"}]
    and (.report.defect | index("fresh/renamed.txt")) != null
    and (.document.slices[] | select(.id == "A") | .old_path_claims) == []' >/dev/null 2>&1; then
  common_test_pass "narrow case 11c: a rename nobody owns folds its new half and reports its old half unclaimed"
else
  common_test_fail "narrow case 11c" "$(printf '%s' "$NARROW_OUT" | jq -c '.report | {unclaimed_deletions, defect}')"
fi

# One-level `dir/*` shape: wholly owned, but it reaches a path nested below its own directory,
# which check refuses (40) because build's matcher would drop it. narrow replaces the entry with
# the individual paths, and check accepts the result.
run_narrow "$repo" "$(narrow_skeleton | jq -c '.slices[1].paths |= map(if . == "keep/" then "keep/*" else . end)')"
emitted="$(printf '%s' "$NARROW_OUT" | jq -c '.document')"
run_ss_stdin "$repo" "$emitted" check
if printf '%s' "$NARROW_OUT" | jq -e '
    (.document.slices[] | select(.id == "A") | .paths) as $p
    | ($p | index("keep/*")) == null and ($p | index("keep/k1.txt")) != null and ($p | index("keep/deep/k2.txt")) != null' >/dev/null 2>&1 \
  && [ "$LAST_CODE" -eq 0 ]; then
  common_test_pass "narrow: a one-level dir/* entry reaching a nested path is replaced by the individual paths, and check accepts it (no exit 40)"
else
  common_test_fail "narrow: one-level dir/* expansion" "A.paths=$(narrow_paths A) check exit=${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# Usage and refusal surface: no document argument is a usage error; a cut_commit-bearing slice
# is refused by name, since it has no paths to narrow.
repo="$(make_repo)"
run_ss "$repo" narrow
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "narrow with no document argument exits 2 (usage)"
else
  common_test_fail "narrow with no document argument" "expected exit 2, got ${LAST_CODE}: ${LAST_OUT}"
fi
work_tip="$(git -C "$repo" rev-parse "$BRANCH_WORK")"
run_ss_stdin "$repo" "$(base_doc | jq -c --arg c "$work_tip" '.slices = [{"id": "c1", "title": "c1", "cut_commit": $c, "depends_on": [], "state": "proposed"}]')" narrow
assert_refusal "narrow refuses a cut_commit-bearing slice with document_invalid, exit 10" 10 document_invalid
rm -rf "$repo"

# =======================================================================
# PROMOTED SERIES: a document declaring `source` takes its slices from another line's own
# commits. `promote` proposes them, `check` validates them against the source pin, and `build`
# ADOPTS them -- a ref at each existing commit, no commit object written. A document declaring
# no `source` is checked and built exactly as it is everywhere above (Fixture A); Fixture B is a
# source line three commits ahead of the target.
# =======================================================================

BRANCH_LINE="linework"

# commit_object_count <repo> -- every commit object in the repository's object database,
# reachable or not. A build that writes a commit raises it; an adoption cannot.
commit_object_count() {
  git -C "$1" cat-file --batch-all-objects --batch-check 2>/dev/null | awk '$2 == "commit"' | wc -l | tr -d ' '
}

# make_promote_repo -- $BRANCH_TARGET at a base commit; $BRANCH_LINE (the SOURCE line) three
# single-parent commits ahead of it, each touching its own file and one shared file, the second
# also a specs/ path; $BRANCH_WORK one unrelated commit ahead of the base, and checked out --
# the posture /slice runs from, on a branch that is neither the target nor the source. Installs
# the reconcile scripts too. Prints the repo path and the three line shas, space-separated (see
# make_repo_with_shared_commits for why a function run in `$(...)` prints rather than assigns).
make_promote_repo() {
  local d
  d="$(mktemp -d -p "$WORKDIR")"
  git init -q -b "$BRANCH_TARGET" "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  install_reconcile_scripts "$d"
  echo base >"$d/README.md"
  echo s0 >"$d/shared.txt"
  git -C "$d" add README.md shared.txt >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  git -C "$d" branch "$BRANCH_WORK"
  git -C "$d" branch "$BRANCH_LINE"
  git -C "$d" checkout -q "$BRANCH_LINE"
  local i shas=""
  for i in 1 2 3; do
    mkdir -p "$d/line${i}"
    echo "content ${i}" >"$d/line${i}/f.txt"
    echo "s${i}" >"$d/shared.txt"
    git -C "$d" add "line${i}/f.txt" shared.txt >/dev/null 2>&1
    if [ "$i" -eq 2 ]; then
      mkdir -p "$d/specs"
      echo note >"$d/specs/line-note.md"
      git -C "$d" add specs/line-note.md >/dev/null 2>&1
    fi
    git -C "$d" commit -q -m "Line commit ${i} subject" >/dev/null 2>&1
    shas="${shas} $(git -C "$d" rev-parse HEAD)"
  done
  git -C "$d" checkout -q "$BRANCH_WORK"
  echo work >"$d/work-only.txt"
  git -C "$d" add work-only.txt >/dev/null 2>&1
  git -C "$d" commit -q -m "work ref commit" >/dev/null 2>&1
  printf '%s%s' "$d" "$shas"
}

# promote_skeleton -- the skeleton `promote` takes: the keys `check` requires, a `source` naming
# the line, and no slices.
promote_skeleton() {
  cat <<EOF
{
  "series_id": "p1",
  "target": {"remote": "", "branch": "${BRANCH_TARGET}", "commit": ""},
  "source": {"line": "dev", "remote": "", "branch": "${BRANCH_LINE}"},
  "work_ref": {"name": "${BRANCH_WORK}", "commit": ""},
  "bar": {"lines": 1500, "files": 30, "source": "default"},
  "landing_mode": "pr",
  "not_landing": [],
  "slices": []
}
EOF
}

# promoted_doc <repo> -- runs `promote` over promote_skeleton and writes its `document` to
# <repo>/promoted.json; the raw output stays in LAST_OUT.
promoted_doc() {
  local repo="$1"
  promote_skeleton >"$repo/skeleton.json"
  LAST_OUT="$(cd "$repo" && bash .claude/scripts/slice-series.sh promote skeleton.json 2>/dev/null)"
  LAST_CODE=$?
  printf '%s' "$LAST_OUT" | jq '.document' >"$repo/promoted.json" 2>/dev/null
}

# land_by_merge_commit <repo> <commit> -- lands <commit> on the target the way a forge's "create
# a merge commit" does: a two-parent commit on the target whose tree is <commit>'s own. Pure
# plumbing, so the checkout is never touched.
land_by_merge_commit() {
  local repo="$1" commit="$2" tip new
  tip="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
  new="$(git -C "$repo" commit-tree "$(git -C "$repo" rev-parse "${commit}^{tree}")" -p "$tip" -p "$commit" -m "Merge a promoted slice")"
  git -C "$repo" update-ref "refs/heads/${BRANCH_TARGET}" "$new" "$tip"
}

# --- Fixture A: no `source` declared; both modes cut from the work ref as everywhere above ---
read -r repo FA1_SHA FA2_SHA <<<"$(make_repo_with_shared_commits)"
commit_cut_doc "$FA1_SHA" "$FA2_SHA" | jq '.landing_mode = "pr"' >"$repo/candidate.json"
run_ss "$repo" check candidate.json
fa_check_code="$LAST_CODE"
fa_check_out="$LAST_OUT"
fa_before="$(commit_object_count "$repo")"
run_ss "$repo" build candidate.json
fa_after="$(commit_object_count "$repo")"
fa_m1="$(doc_field "$repo/candidate.json" m1 commit)"
fa_m2="$(doc_field "$repo/candidate.json" m2 commit)"
if [ "$fa_check_code" -eq 0 ] && [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$fa_check_out" | grep -q '^target=[0-9a-f]* work_ref=[0-9a-f]*$' \
  && ! printf '%s' "$fa_check_out" | grep -q '^target_only=' \
  && [ "$((fa_after - fa_before))" -eq 2 ] \
  && [ -n "$fa_m1" ] && [ "$fa_m1" != "$FA1_SHA" ] && [ -n "$fa_m2" ] && [ "$fa_m2" != "$FA2_SHA" ] \
  && [ "$(printf '%s\n' "$LAST_OUT" | grep -c '^SLICE m[12] built ')" -eq 2 ] \
  && ! printf '%s' "$LAST_OUT" | grep -q ' adopted '; then
  common_test_pass "Fixture A: a pr document declaring no source checks and builds from the work ref, one NEW commit object per slice"
else
  common_test_fail "Fixture A: pr document, no source" "check=${fa_check_code} build=${LAST_CODE} objects=${fa_before}->${fa_after} m1=${fa_m1} m2=${fa_m2} out=${LAST_OUT}"
fi
rm -rf "$repo"

read -r repo FA1_SHA FA2_SHA <<<"$(make_repo_with_shared_commits)"
git -C "$repo" checkout -q "$BRANCH_WORK"
commit_cut_doc "$FA1_SHA" "$FA2_SHA" | jq '.landing_mode = "squash"' >"$repo/candidate.json"
run_ss "$repo" check candidate.json
fa_check_code="$LAST_CODE"
fa_before="$(commit_object_count "$repo")"
run_ss "$repo" build candidate.json
fa_after="$(commit_object_count "$repo")"
fa_m2="$(doc_field "$repo/candidate.json" m2 commit)"
if [ "$fa_check_code" -eq 0 ] && [ "$LAST_CODE" -eq 0 ] \
  && [ "$((fa_after - fa_before))" -eq 2 ] \
  && [ "$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")" = "$fa_m2" ] \
  && [ "$fa_m2" != "$FA2_SHA" ] \
  && printf '%s' "$LAST_OUT" | grep -q "^TARGET ${BRANCH_TARGET} advanced "; then
  common_test_pass "Fixture A: a stack document declaring no source builds one NEW commit object per slice and advances the same target"
else
  common_test_fail "Fixture A: stack document, no source" "check=${fa_check_code} build=${LAST_CODE} objects=${fa_before}->${fa_after} m2=${fa_m2} out=${LAST_OUT}"
fi
rm -rf "$repo"

# --- Fixture B: `promote` proposes the source line's own commits, in order ---
read -r repo PL1 PL2 PL3 <<<"$(make_promote_repo)"
promoted_doc "$repo"
pb_expected="$(git -C "$repo" rev-list --first-parent --reverse "${BRANCH_TARGET}..${BRANCH_LINE}" | tr '\n' ' ')"
pb_got="$(jq -r '.slices[].cut_commit' "$repo/promoted.json" | tr '\n' ' ')"
if [ "$LAST_CODE" -eq 0 ] && [ "$pb_got" = "$pb_expected" ] && [ "$pb_got" = "${PL1} ${PL2} ${PL3} " ] \
  && [ "$(jq -r '.slices | length' "$repo/promoted.json")" = "3" ] \
  && [ "$(jq -r '.source.commit' "$repo/promoted.json")" = "$PL3" ] \
  && [ "$(jq -c '[.slices[].title]' "$repo/promoted.json")" = '["Line commit 1 subject","Line commit 2 subject","Line commit 3 subject"]' ] \
  && [ "$(jq -c '[.slices[].id]' "$repo/promoted.json")" = "[\"c${PL1:0:7}\",\"c${PL2:0:7}\",\"c${PL3:0:7}\"]" ] \
  && [ "$(jq -c '[.slices[].state] | unique' "$repo/promoted.json")" = '["proposed"]' ] \
  && [ "$(printf '%s' "$LAST_OUT" | jq -c '.report.counts')" = '{"commits":3,"target_only":0,"promoted_merges":0,"other":0}' ] \
  && [ "$(printf '%s' "$LAST_OUT" | jq -c '[.report.slices[] | [.id_source, .files, .lines]]')" = '[["commit",2,2],["commit",3,3],["commit",2,2]]' ]; then
  common_test_pass "Fixture B: promote emits N slices whose cut_commit values are the source line's own shas in order, titled by subject, with per-commit sizes"
else
  common_test_fail "Fixture B: promote proposal" "exit=${LAST_CODE} got=[${pb_got}] expected=[${pb_expected}] out=${LAST_OUT}"
fi

# `check` accepts the emitted document, validating against the SOURCE pin, and discloses the
# target-only split with zeros shown as zeros. A promoted slice is measured whole: the second
# commit's specs/ path counts (3 files), where a cut slice would have held it back.
run_ss "$repo" check promoted.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^OK$' \
  && printf '%s' "$LAST_OUT" | grep -q "^target=[0-9a-f]* source=${PL3}\$" \
  && printf '%s' "$LAST_OUT" | grep -q '^target_only=0 promoted_merges=0 other=0 ' \
  && printf '%s' "$LAST_OUT" | grep -q "^SLICE c${PL1:0:7} files=2 lines=2 " \
  && printf '%s' "$LAST_OUT" | grep -q "^SLICE c${PL2:0:7} files=3 lines=3 " \
  && printf '%s' "$LAST_OUT" | grep -q "^SLICE c${PL3:0:7} files=2 lines=2 "; then
  common_test_pass "Fixture B: check accepts the promoted document against the source pin, discloses target_only as zeros, and measures each commit whole"
else
  common_test_fail "Fixture B: check" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

# `build` ADOPTS: N refs, each at the source line's own sha, and not one commit object written.
pb_before="$(commit_object_count "$repo")"
pb_head_before="$(git -C "$repo" rev-parse HEAD)"
run_ss "$repo" build promoted.json
pb_after="$(commit_object_count "$repo")"
pb_refs="$(for c in "$PL1" "$PL2" "$PL3"; do git -C "$repo" rev-parse -q --verify "refs/heads/slice/p1/c${c:0:7}"; done | tr '\n' ' ')"
if [ "$LAST_CODE" -eq 0 ] && [ "$pb_refs" = "${PL1} ${PL2} ${PL3} " ] \
  && [ "$pb_before" = "$pb_after" ] \
  && [ "$(printf '%s\n' "$LAST_OUT" | grep -c '^SLICE c[0-9a-f]* adopted ')" -eq 3 ] \
  && ! printf '%s' "$LAST_OUT" | grep -q ' built commit=' \
  && [ "$(jq -c '[.slices[] | .commit == .cut_commit] | all' "$repo/promoted.json")" = "true" ] \
  && [ "$(jq -c '[.slices[].state] | unique' "$repo/promoted.json")" = '["built"]' ] \
  && [ "$(jq -c '[.slices[].base_slice]' "$repo/promoted.json")" = "[\"\",\"c${PL1:0:7}\",\"c${PL2:0:7}\"]" ] \
  && [ "$(jq -r '.slices[1].base_commit' "$repo/promoted.json")" = "$PL1" ] \
  && [ "$(git -C "$repo" rev-parse HEAD)" = "$pb_head_before" ] \
  && [ "$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")" = "$(git -C "$repo" rev-parse "${PL1}^")" ]; then
  common_test_pass "Fixture B: build creates N refs at the source line's own commits and writes no commit object"
else
  common_test_fail "Fixture B: build adopts" "exit=${LAST_CODE} refs=[${pb_refs}] objects=${pb_before}->${pb_after} out=${LAST_OUT} doc=$(cat "$repo/promoted.json")"
fi

# A second build is a reported no-op: same refs, same object count.
run_ss "$repo" build promoted.json
pb_again="$(commit_object_count "$repo")"
pb_refs_again="$(for c in "$PL1" "$PL2" "$PL3"; do git -C "$repo" rev-parse -q --verify "refs/heads/slice/p1/c${c:0:7}"; done | tr '\n' ' ')"
if [ "$LAST_CODE" -eq 0 ] && [ "$pb_again" = "$pb_after" ] && [ "$pb_refs_again" = "$pb_refs" ] \
  && [ "$(printf '%s\n' "$LAST_OUT" | grep -c 'adopted .*(ref already at that commit; no-op)$')" -eq 3 ]; then
  common_test_pass "Fixture B: a second build is a reported no-op"
else
  common_test_fail "Fixture B: second build" "exit=${LAST_CODE} objects=${pb_after}->${pb_again} out=${LAST_OUT}"
fi

# The pin: a commit landing on the source line after approval belongs to the next series.
# `check` still validates against the recorded source.commit; `promote` reads the live line.
( cd "$repo" && git checkout -q "$BRANCH_LINE" && echo later >later.txt && git add later.txt >/dev/null 2>&1 \
  && git commit -q -m "Line commit 4 subject" >/dev/null 2>&1 && git checkout -q "$BRANCH_WORK" )
run_ss "$repo" check promoted.json
pin_check_code="$LAST_CODE"
pin_check_out="$LAST_OUT"
LAST_OUT="$(cd "$repo" && bash .claude/scripts/slice-series.sh promote skeleton.json 2>/dev/null)"
if [ "$pin_check_code" -eq 0 ] && printf '%s' "$pin_check_out" | grep -q "^target=[0-9a-f]* source=${PL3}\$" \
  && [ "$(printf '%s' "$LAST_OUT" | jq -r '.report.counts.commits')" = "4" ]; then
  common_test_pass "promoted: check validates against the pinned source.commit while promote reads the live line"
else
  common_test_fail "promoted: source pin" "check=${pin_check_code} out=${pin_check_out} promote=${LAST_OUT}"
fi
rm -rf "$repo"

# Ids, first match: a durable series document slice recording this commit; the ONE milestone
# titled by the subject; then c<7 hex> -- which is also where a repeated id falls.
read -r repo PL1 PL2 PL3 <<<"$(make_promote_repo)"
mkdir -p "$repo/specs/.orchestration/slices"
cat >"$repo/specs/.orchestration/slices/earlier.json" <<EOF
{"series_id": "earlier", "target": {"remote": "", "branch": "${BRANCH_LINE}", "commit": ""},
 "work_ref": {"name": "${BRANCH_WORK}", "commit": ""}, "slices": [
   {"id": "W1", "title": "t", "commit": "${PL1}", "state": "merged"},
   {"id": "W1", "title": "t", "commit": "${PL3}", "state": "merged"}]}
EOF
cat >"$repo/specs/state.json" <<'EOF'
{"active_projects": [], "roadmap_milestones": [
  {"id": "ms2", "title": "Line commit 2 subject", "progress": {"status": "closed"}}]}
EOF
promoted_doc "$repo"
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(jq -c '[.slices[].id]' "$repo/promoted.json")" = "[\"W1\",\"ms2\",\"c${PL3:0:7}\"]" ] \
  && [ "$(printf '%s' "$LAST_OUT" | jq -c '[.report.slices[].id_source]')" = '["series","milestone","commit"]' ]; then
  common_test_pass "promote: an id comes from a durable series document, then the one milestone titled by the subject, then the commit; a repeated id falls to the commit"
else
  common_test_fail "promote: id provenance" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# Nothing to promote, and the usage and skeleton refusals.
read -r repo PL1 PL2 PL3 <<<"$(make_promote_repo)"
promote_skeleton | jq --arg b "$BRANCH_TARGET" '.source.branch = $b' >"$repo/skeleton.json"
run_ss "$repo" promote skeleton.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^nothing to promote'; then
  common_test_pass "promote: a source holding no commit the target lacks prints 'nothing to promote', exit 0"
else
  common_test_fail "promote: nothing to promote" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
run_ss "$repo" promote
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "promote with no document argument exits 2 (usage)"
else
  common_test_fail "promote with no document argument" "expected exit 2, got ${LAST_CODE}: ${LAST_OUT}"
fi
run_ss_stdin "$repo" "$(promote_skeleton | jq -c 'del(.source)')" promote
assert_refusal "promote refuses a skeleton declaring no source with document_invalid, exit 10" 10 document_invalid
run_ss_stdin "$repo" "$(promote_skeleton | jq -c --arg c "$PL1" '.slices = [{"id": "x", "title": "x", "cut_commit": $c, "state": "proposed"}]')" promote
assert_refusal "promote refuses a skeleton already carrying slices with document_invalid, exit 10" 10 document_invalid
run_ss_stdin "$repo" "$(promote_skeleton | jq -c '.source.branch = "no-such-line"')" promote
assert_refusal "promote refuses an unresolvable source by its own name and code" 45 source_unresolvable

# --- Refusals: 44 once per rule, 45, and the two that carry over from any commit-cut series ---
promoted_doc "$repo"
pr_doc="$(cat "$repo/promoted.json")"
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.landing_mode = "squash"')" check
assert_refusal "promoted 44: landing_mode other than pr" 44 promoted_series_shape
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.not_landing = ["line1/*"]')" check
assert_refusal "promoted 44: a non-empty not_landing" 44 promoted_series_shape
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.slices = []')" check
assert_refusal "promoted 44: no slice declared" 44 promoted_series_shape
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.slices = [{"id": "x", "title": "x", "state": "proposed"}]')" check
assert_refusal "promoted 44: a slice declaring no cut_commit" 44 promoted_series_shape
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.slices = [{"id": "x", "title": "x", "paths": ["line1/*"], "state": "proposed"}]')" check
assert_refusal "promoted 44: a slice declaring paths" 44 promoted_series_shape
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.slices[0].old_path_claims = ["README.md"]')" check
assert_refusal "promoted 44: a slice declaring old_path_claims" 44 promoted_series_shape
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c --arg c "$PL1" '.slices[1].content_commit = $c')" check
assert_refusal "promoted 44: a slice declaring content_commit" 44 promoted_series_shape
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.source = {"line": "dev", "remote": "", "branch": "no-such-line", "commit": ""}')" check
assert_refusal "promoted 45: a source that resolves to no commit, in check" 45 source_unresolvable
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.source = {"line": "dev", "remote": "", "branch": "no-such-line", "commit": ""}')" build
assert_refusal "promoted 45: a source that resolves to no commit, in build" 45 source_unresolvable
pr_work_tip="$(git -C "$repo" rev-parse "$BRANCH_WORK")"
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c --arg c "$pr_work_tip" '.slices = [{"id": "x", "title": "x", "cut_commit": $c, "state": "proposed"}]')" check
assert_refusal "promoted 37: a cut_commit off the source pin's history keeps its own name and code" 37 cut_commit_off_history
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.slices = [.slices[1], .slices[0]]')" check
assert_refusal "promoted 38: an out-of-order pair keeps its own name and code" 38 cut_commit_out_of_order
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.slices = []')" narrow
assert_refusal "narrow refuses a promoted document with document_invalid, exit 10" 10 document_invalid

# Folding and dropping need no mechanism of their own: any ordered subsequence of the chain is a
# valid promoted series. Naming only the second commit folds the first into it (4 files: both
# line files, the shared file once, the specs note -- measured from where the pair left the
# target), and omitting the third drops the tail.
run_ss_stdin "$repo" "$(printf '%s' "$pr_doc" | jq -c '.slices = [.slices[1]]')" check
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "^SLICE c${PL2:0:7} files=4 lines=4 "; then
  common_test_pass "promoted: one slice naming the second commit folds the first into it and drops the tail"
else
  common_test_fail "promoted: fold and drop" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# First-parent membership (44): a commit reachable from the source only through a merge's SECOND
# parent is an ancestor of the pin, so 37 passes it, but it was never a tip of the source line.
read -r repo PL1 PL2 PL3 <<<"$(make_promote_repo)"
side="$(git -C "$repo" commit-tree "$(git -C "$repo" rev-parse "${PL3}^{tree}")" -p "$PL1" -m "side commit")"
merged_line="$(git -C "$repo" commit-tree "$(git -C "$repo" rev-parse "${PL3}^{tree}")" -p "$PL3" -p "$side" -m "merge side into the line")"
git -C "$repo" update-ref "refs/heads/${BRANCH_LINE}" "$merged_line" "$PL3"
promote_skeleton | jq --arg s "$side" --arg m "$merged_line" \
  '.source.commit = $m | .slices = [{"id": "x", "title": "x", "cut_commit": $s, "state": "proposed"}]' >"$repo/offchain.json"
run_ss "$repo" check offchain.json
assert_refusal "promoted 44: a cut_commit reachable only through a merge's second parent is not on the first-parent chain" 44 promoted_series_shape
# ... and promote itself never proposes it: the walk is first-parent.
promoted_doc "$repo"
if [ "$(jq -c '[.slices[].cut_commit]' "$repo/promoted.json")" = "[\"${PL1}\",\"${PL2}\",\"${PL3}\",\"${merged_line}\"]" ]; then
  common_test_pass "promote: the walk is first-parent; a commit merged into the source line is carried by its merge, not proposed on its own"
else
  common_test_fail "promote: first-parent walk" "got=$(jq -c '[.slices[].cut_commit]' "$repo/promoted.json")"
fi
rm -rf "$repo"

# After a merge-commit landing the target holds a commit the source line does not, so it is no
# longer an ancestor of the source. That is the healthy state of a promoted series: `check`
# accepts it (neither 22 nor the target arm of 37 runs) and discloses the one target-only commit
# as a promoted merge. The SAME document without `source` is refused 22, as any cut series is.
read -r repo PL1 PL2 PL3 <<<"$(make_promote_repo)"
promoted_doc "$repo"
land_by_merge_commit "$repo" "$PL1"
run_ss "$repo" check promoted.json
ml_code="$LAST_CODE"
ml_out="$LAST_OUT"
run_ss_stdin "$repo" "$(jq -c --arg w "$BRANCH_LINE" 'del(.source) | .work_ref.name = $w' "$repo/promoted.json")" check
if [ "$ml_code" -eq 0 ] && printf '%s' "$ml_out" | grep -q '^target_only=1 promoted_merges=1 other=0 ' \
  && ! git -C "$repo" merge-base --is-ancestor "$BRANCH_TARGET" "$BRANCH_LINE" \
  && [ "$LAST_CODE" -eq 22 ]; then
  common_test_pass "promoted: check accepts the document after a merge-commit landing has left the target outside the source's ancestry, where a cut series refuses 22"
else
  common_test_fail "promoted: check after a merge-commit landing" "promoted=${ml_code} out=${ml_out} cut=${LAST_CODE}"
fi
# A commit made on the target directly is not a content-free merge of a source commit: `other`.
direct="$(git -C "$repo" commit-tree "$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}^{tree}")" -p "$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")" -m "committed on the target directly")"
git -C "$repo" update-ref "refs/heads/${BRANCH_TARGET}" "$direct"
run_ss "$repo" build promoted.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^target_only=2 promoted_merges=1 other=1 '; then
  common_test_pass "promoted: build prints the same disclosure, counting a commit made on the target directly under other"
else
  common_test_fail "promoted: target_only other" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# =======================================================================
# PROMOTED SERIES, after landing: `status` and `reconcile` judge a promoted slice by ANCESTRY.
# A merge commit or a fast-forward keeps the slice's commit in the target's history and it is
# merged; a squash lands the content under another commit, which is named and written nowhere.
# =======================================================================

# install_promote_state <repo> -- declares two landing lines (the source line `dev` and the
# request line `release`, which names it as source) and seeds three milestones: ms1 and ms2
# titled by the first two line commits' subjects, so `promote` gives those slices the milestone
# ids; ms1 OPEN and ms2 already CLOSED, each carrying a landed[] entry for `dev` only. ms3 is
# open and matches no commit.
install_promote_state() {
  local d="$1"
  cat >"$d/.claude-extensions.json" <<EOF
{"landing_lines": [
  {"id": "dev", "remote": "", "branch": "${BRANCH_LINE}", "mode": "stack"},
  {"id": "release", "remote": "", "branch": "${BRANCH_TARGET}", "mode": "pr", "source": "dev"}]}
EOF
  mkdir -p "$d/specs/archive" "$d/specs/.orchestration/slices"
  echo '{"archived_projects": [{"project_number": 503}, {"project_number": 504, "title": null, "project_name": "promote_fixture_member_four"}]}' >"$d/specs/archive/state.json"
  cat >"$d/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 501, "title": "Promote fixture member one", "status": "completed"},
    {"project_number": 502, "title": "Promote fixture member two", "status": "completed"}
  ],
  "roadmap_milestones": [
    {"id": "ms1", "title": "Line commit 1 subject", "aim": "Aim one.", "gate": "Gate one.",
     "progress": {"status": "planned"}, "review": {"state": "none"},
     "batches": [{"task_ids": [501, 503]}],
     "landed": [{"line": "dev", "target": "/linework", "series": "work-to-dev", "at": "2026-01-01"}]},
    {"id": "ms2", "title": "Line commit 2 subject", "aim": "Aim two.", "gate": "Gate two.",
     "progress": {"status": "closed"}, "review": {"state": "none"},
     "batches": [{"task_ids": [502, 504]}],
     "landed": [{"line": "dev", "target": "/linework", "series": "work-to-dev", "at": "2026-01-01"}]},
    {"id": "ms3", "title": "A milestone no line commit is titled by", "aim": "Aim three.", "gate": "Gate three.",
     "progress": {"status": "planned"}, "review": {"state": "none"},
     "batches": [{"task_ids": [501]}]}
  ]
}
EOF
}

# make_promoted_series -- make_promote_repo with install_promote_state applied and the promoted
# series p1 proposed, written to its durable path and built. Prints the repo path and the three
# line shas. Slice ids are ms1, ms2 and c<7 hex of the third commit>.
PROMOTED_DOC="specs/.orchestration/slices/p1.json"
make_promoted_series() {
  local d s1 s2 s3
  read -r d s1 s2 s3 <<<"$(make_promote_repo)"
  install_promote_state "$d"
  promoted_doc "$d" >/dev/null 2>&1
  cp "$d/promoted.json" "$d/${PROMOTED_DOC}"
  ( cd "$d" && bash .claude/scripts/slice-series.sh build "$PROMOTED_DOC" >/dev/null 2>&1 )
  printf '%s %s %s %s' "$d" "$s1" "$s2" "$s3"
}

# status_line <id> -- the one STATUS line for <id> out of LAST_OUT.
status_line() {
  printf '%s\n' "$LAST_OUT" | grep "^STATUS $1 " || true
}

# --- Before anything lands: nothing merged, and no rebuild or drift can be due ---
read -r repo PL1 PL2 PL3 <<<"$(make_promoted_series)"
P3_ID="c${PL3:0:7}"
run_ss "$repo" status "$PROMOTED_DOC"
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(jq -c '[.slices[].id]' "$repo/${PROMOTED_DOC}")" = "[\"ms1\",\"ms2\",\"${P3_ID}\"]" ] \
  && [ "$(printf '%s\n' "$LAST_OUT" | grep -c ' merged=no rebuild_due=no own_path_drift=no .* landed=no$')" -eq 3 ]; then
  common_test_pass "promoted status: before any landing every slice reports merged=no rebuild_due=no own_path_drift=no landed=no"
else
  common_test_fail "promoted status: before landing" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

# --- Merge-commit landing of the first slice: an OPEN milestone ---
land_by_merge_commit "$repo" "$PL1"
run_ss "$repo" status "$PROMOTED_DOC"
if status_line ms1 | grep -q ' merged=yes rebuild_due=no own_path_drift=no .* landed=ancestry$' \
  && status_line ms2 | grep -q ' merged=no .* landed=no$' \
  && status_line "$P3_ID" | grep -q ' merged=no .* landed=no$'; then
  common_test_pass "promoted status: after a merge-commit landing the landed slice reports merged=yes landed=ancestry and the rest landed=no"
else
  common_test_fail "promoted status: merge-commit landing" "out=${LAST_OUT}"
fi
run_ss "$repo" reconcile
if [ "$LAST_CODE" -eq 0 ] \
  && printf '%s\n' "$LAST_OUT" | grep -qx 'SLICE p1 ms1 marked merged via=ancestry' \
  && printf '%s\n' "$LAST_OUT" | grep -qx 'MILESTONE ms1 landed on release' \
  && printf '%s\n' "$LAST_OUT" | grep -qx 'MILESTONE ms1 closed' \
  && [ "$(jq -r '.slices[0].state' "$repo/${PROMOTED_DOC}")" = "merged" ] \
  && [ "$(jq -c '.roadmap_milestones[0].landed | map(.line)' "$repo/specs/state.json")" = '["dev","release"]' ] \
  && [ "$(jq -c '.roadmap_milestones[0].landed[1] | [.target, .series]' "$repo/specs/state.json")" = "[\"/${BRANCH_TARGET}\",\"p1\"]" ] \
  && [ "$(jq -r '.roadmap_milestones[0].progress.status' "$repo/specs/state.json")" = "closed" ]; then
  common_test_pass "promoted reconcile: a merge-commit landing marks the slice merged by ancestry, writes the request line's landed[] entry for an OPEN milestone, and closes it once every declared line is covered"
else
  common_test_fail "promoted reconcile: merge-commit landing, open milestone" "exit=${LAST_CODE} out=${LAST_OUT} state=$(jq -c '.roadmap_milestones[0]' "$repo/specs/state.json")"
fi

# Idempotence: a second reconcile prints the one nothing-stale line and writes nothing.
idem_state="$(cksum <"$repo/specs/state.json")"
idem_doc="$(cksum <"$repo/${PROMOTED_DOC}")"
run_ss "$repo" reconcile
if [ "$LAST_OUT" = "RECONCILE nothing stale" ] \
  && [ "$(cksum <"$repo/specs/state.json")" = "$idem_state" ] \
  && [ "$(cksum <"$repo/${PROMOTED_DOC}")" = "$idem_doc" ]; then
  common_test_pass "promoted reconcile: a second invocation after the landing write prints RECONCILE nothing stale and writes nothing"
else
  common_test_fail "promoted reconcile: idempotence after an open-milestone landing" "out=${LAST_OUT}"
fi

# --- Merge-commit landing of the second slice: a milestone that is ALREADY closed ---
land_by_merge_commit "$repo" "$PL2"
run_ss "$repo" reconcile
if printf '%s\n' "$LAST_OUT" | grep -qx 'SLICE p1 ms2 marked merged via=ancestry' \
  && printf '%s\n' "$LAST_OUT" | grep -qx 'MILESTONE ms2 landed on release' \
  && ! printf '%s\n' "$LAST_OUT" | grep -q 'MILESTONE ms2 closed' \
  && [ "$(jq -c '.roadmap_milestones[1].landed | map(.line)' "$repo/specs/state.json")" = '["dev","release"]' ] \
  && [ "$(jq -r '.roadmap_milestones[1].progress.status' "$repo/specs/state.json")" = "closed" ]; then
  common_test_pass "promoted reconcile: an already-CLOSED milestone gets the request line's missing landed[] entry, and no second close"
else
  common_test_fail "promoted reconcile: merge-commit landing, closed milestone" "out=${LAST_OUT} state=$(jq -c '.roadmap_milestones[1]' "$repo/specs/state.json")"
fi
idem_state="$(cksum <"$repo/specs/state.json")"
run_ss "$repo" reconcile
if [ "$LAST_OUT" = "RECONCILE nothing stale" ] && [ "$(cksum <"$repo/specs/state.json")" = "$idem_state" ]; then
  common_test_pass "promoted reconcile: a second invocation after the closed-milestone landed[] write prints RECONCILE nothing stale and writes nothing"
else
  common_test_fail "promoted reconcile: idempotence after a closed-milestone landing" "out=${LAST_OUT}"
fi
rm -rf "$repo"

# --- Fast-forward landing: the same verdicts ---
read -r repo PL1 PL2 PL3 <<<"$(make_promoted_series)"
git -C "$repo" update-ref "refs/heads/${BRANCH_TARGET}" "$PL2"
run_ss "$repo" status "$PROMOTED_DOC"
ff_status_ok=0
if status_line ms1 | grep -q ' merged=yes .* landed=ancestry$' \
  && status_line ms2 | grep -q ' merged=yes .* landed=ancestry$' \
  && status_line "c${PL3:0:7}" | grep -q ' merged=no .* landed=no$'; then
  ff_status_ok=1
fi
run_ss "$repo" reconcile
if [ "$ff_status_ok" -eq 1 ] \
  && printf '%s\n' "$LAST_OUT" | grep -qx 'SLICE p1 ms1 marked merged via=ancestry' \
  && printf '%s\n' "$LAST_OUT" | grep -qx 'SLICE p1 ms2 marked merged via=ancestry' \
  && printf '%s\n' "$LAST_OUT" | grep -qx 'MILESTONE ms1 landed on release' \
  && printf '%s\n' "$LAST_OUT" | grep -qx 'MILESTONE ms2 landed on release' \
  && [ "$(jq -c '[.slices[].state]' "$repo/${PROMOTED_DOC}")" = '["merged","merged","built"]' ]; then
  common_test_pass "promoted: a fast-forward landing gives the same verdicts as a merge commit -- merged=yes landed=ancestry, marked via=ancestry, landed[] written"
else
  common_test_fail "promoted: fast-forward landing" "status_ok=${ff_status_ok} out=${LAST_OUT}"
fi
rm -rf "$repo"

# --- Squash landing of the FIRST slice ---
# A squashed target's tree equals the slice's own, so a change set taken from the live target
# would be empty and there would be nothing to compare. The change set is taken from the
# slice's base on the source chain instead, which is what lets the squash be named.
read -r repo PL1 PL2 PL3 <<<"$(make_promoted_series)"
sq_tip="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
sq1="$(git -C "$repo" commit-tree "$(git -C "$repo" rev-parse "${PL1}^{tree}")" -p "$sq_tip" -m "squash of the first slice")"
git -C "$repo" update-ref "refs/heads/${BRANCH_TARGET}" "$sq1" "$sq_tip"
sq_state="$(cksum <"$repo/specs/state.json")"
sq_doc="$(cksum <"$repo/${PROMOTED_DOC}")"
run_ss "$repo" status "$PROMOTED_DOC"
sq_status_ok=0
if status_line ms1 | grep -q ' merged=no rebuild_due=no own_path_drift=no .* landed=content$' \
  && status_line ms2 | grep -q ' merged=no .* landed=no$' \
  && [ -z "$(git -C "$repo" diff --name-only "$sq1" "$PL1")" ] \
  && ! git -C "$repo" merge-base --is-ancestor "$PL1" "$sq1"; then
  sq_status_ok=1
fi
run_ss "$repo" reconcile
if [ "$sq_status_ok" -eq 1 ] \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "SLICE p1 ms1 content on ${BRANCH_TARGET}, commit not in its ancestry (squash or rebase merge)" \
  && ! printf '%s' "$LAST_OUT" | grep -q 'marked merged' \
  && ! printf '%s' "$LAST_OUT" | grep -q '^MILESTONE ' \
  && [ "$(cksum <"$repo/specs/state.json")" = "$sq_state" ] \
  && [ "$(cksum <"$repo/${PROMOTED_DOC}")" = "$sq_doc" ]; then
  common_test_pass "promoted: a squash landing of the FIRST slice reports merged=no landed=content, prints the named line, and writes neither the document nor state.json"
else
  common_test_fail "promoted: squash landing, first slice" "status_ok=${sq_status_ok} out=${LAST_OUT}"
fi
# The squash is re-proposed by the next promote: the lines never reconverged.
LAST_OUT="$(cd "$repo" && bash .claude/scripts/slice-series.sh promote skeleton.json 2>/dev/null)"
if [ "$(printf '%s' "$LAST_OUT" | jq -c '.report.counts')" = '{"commits":3,"target_only":1,"promoted_merges":0,"other":1}' ]; then
  common_test_pass "promoted: after a squash the next promote proposes the same commits again and counts the squash under other"
else
  common_test_fail "promoted: promote after a squash" "out=${LAST_OUT}"
fi
rm -rf "$repo"

# --- Squash landing of a LATER slice, and its remedy ---
read -r repo PL1 PL2 PL3 <<<"$(make_promoted_series)"
P3_ID="c${PL3:0:7}"
land_by_merge_commit "$repo" "$PL1"
run_ss "$repo" reconcile
sq_tip="$(git -C "$repo" rev-parse "refs/heads/${BRANCH_TARGET}")"
sq2="$(git -C "$repo" commit-tree "$(git -C "$repo" rev-parse "${PL2}^{tree}")" -p "$sq_tip" -m "squash of the second slice")"
git -C "$repo" update-ref "refs/heads/${BRANCH_TARGET}" "$sq2" "$sq_tip"
sq_state="$(cksum <"$repo/specs/state.json")"
sq_doc="$(cksum <"$repo/${PROMOTED_DOC}")"
run_ss "$repo" status "$PROMOTED_DOC"
sq_status_ok=0
if status_line ms1 | grep -q ' merged=yes .* landed=ancestry$' \
  && status_line ms2 | grep -q ' merged=no rebuild_due=no own_path_drift=no .* landed=content$' \
  && status_line "$P3_ID" | grep -q ' merged=no .* landed=no$'; then
  sq_status_ok=1
fi
run_ss "$repo" reconcile
if [ "$sq_status_ok" -eq 1 ] \
  && [ "$LAST_OUT" = "SLICE p1 ms2 content on ${BRANCH_TARGET}, commit not in its ancestry (squash or rebase merge)" ] \
  && [ "$(cksum <"$repo/specs/state.json")" = "$sq_state" ] \
  && [ "$(cksum <"$repo/${PROMOTED_DOC}")" = "$sq_doc" ]; then
  common_test_pass "promoted: a squash landing of a LATER slice reports merged=no landed=content, prints only the named line, and writes neither the document nor state.json"
else
  common_test_fail "promoted: squash landing, later slice" "status_ok=${sq_status_ok} out=${LAST_OUT}"
fi
# The remedy: merging any later slice with a merge commit puts the earlier commit back in the
# target's ancestry, after which both mark merged.
land_by_merge_commit "$repo" "$PL3"
run_ss "$repo" reconcile
if printf '%s\n' "$LAST_OUT" | grep -qx 'SLICE p1 ms2 marked merged via=ancestry' \
  && printf '%s\n' "$LAST_OUT" | grep -qx "SLICE p1 ${P3_ID} marked merged via=ancestry" \
  && ! printf '%s' "$LAST_OUT" | grep -q 'content on' \
  && [ "$(jq -c '[.slices[].state] | unique' "$repo/${PROMOTED_DOC}")" = '["merged"]' ]; then
  common_test_pass "promoted: merging a later slice with a merge commit puts a squashed earlier commit back in ancestry, and both mark merged"
else
  common_test_fail "promoted: the squash remedy" "out=${LAST_OUT}"
fi
rm -rf "$repo"

# --- The request body ---
# A promoted body states what its head is and how it must be merged, in place of the "no
# per-slice check ran" line, in both shapes: the milestone-derived body and the stub a slice
# with no milestone gets. A member with no title is omitted rather than rendered as a bare dash
# (ms1 lists member 503, whose archived entry carries no title).
read -r repo PL1 PL2 PL3 <<<"$(make_promoted_series)"
pb_ms="$repo/specs/.orchestration/slices/p1/ms1.md"
pb_stub="$repo/specs/.orchestration/slices/p1/c${PL3:0:7}.md"
pb_head="This request's head is ${PL1}, a commit already on ${BRANCH_LINE}; nothing was rebuilt for it."
pb_merge="Merge with a merge commit. A squash or rebase merge lands this content but not this commit."
if grep -qxF "$pb_head" "$pb_ms" && grep -qxF "$pb_merge" "$pb_ms" \
  && ! grep -q 'No per-slice check ran' "$pb_ms" \
  && grep -qxF '# Line commit 1 subject' "$pb_ms" \
  && grep -qxF "This request's head is ${PL3}, a commit already on ${BRANCH_LINE}; nothing was rebuilt for it." "$pb_stub" \
  && grep -qxF "$pb_merge" "$pb_stub" && grep -qxF "Slice: c${PL3:0:7}" "$pb_stub"; then
  common_test_pass "promoted body: both the milestone-derived body and the stub carry the head line and the merge-method line, and not the no-per-slice-check line"
else
  common_test_fail "promoted body: the two promoted lines" "ms=$(cat "$pb_ms" 2>/dev/null) stub=$(cat "$pb_stub" 2>/dev/null)"
fi
if grep -qxF -- '- Promote fixture member one' "$pb_ms" \
  && [ "$(grep -c '^- ' "$pb_ms")" -eq 1 ] && ! grep -qE '^-[[:space:]]*$' "$pb_ms"; then
  common_test_pass "body: a member whose title is empty is omitted, never rendered as a bare dash"
else
  common_test_fail "body: empty-title member" "ms=$(cat "$pb_ms" 2>/dev/null)"
fi
if grep -qxF -- '- promote_fixture_member_four' "$repo/specs/.orchestration/slices/p1/ms2.md"; then
  common_test_pass "body: a member whose title is null is named by its project_name"
else
  common_test_fail "body: null-title member" "ms2=$(cat "$repo/specs/.orchestration/slices/p1/ms2.md" 2>/dev/null)"
fi
rm -rf "$repo"

# A cut series' body is what it is everywhere above: the no-per-slice-check line, and neither
# promoted line. And its STATUS lines carry no `landed=` field.
repo="$(make_repo)"
install_milestone_fixture "$repo"
milestone_doc >"$repo/candidate.json"
run_ss "$repo" build candidate.json
cut_body="$repo/specs/.orchestration/slices/s1/bodytest.md"
run_ss "$repo" status candidate.json
if grep -qxF 'No per-slice check ran: this request'"'"'s commit was not built or tested in isolation.' "$cut_body" \
  && ! grep -q 'Merge with a merge commit' "$cut_body" && ! grep -q "This request's head is" "$cut_body" \
  && [ "$(grep -c '^- ' "$cut_body")" -eq 2 ] \
  && printf '%s' "$LAST_OUT" | grep -q '^STATUS bodytest ' && ! printf '%s' "$LAST_OUT" | grep -q 'landed='; then
  common_test_pass "cut series: the request body and the STATUS line are unchanged by the promoted arms (no promoted line, no landed= field)"
else
  common_test_fail "cut series: body and status unchanged" "body=$(cat "$cut_body" 2>/dev/null) status=${LAST_OUT}"
fi
rm -rf "$repo"

# =======================================================================
# CONFIG: `config get | candidates | set` -- where each landing mode draws from and lands, read
# from and written to the repository's own `landing_lines` declaration.
# =======================================================================

BRANCH_CFG_LINE="cfgline"
BRANCH_CFG_REL="cfgrel"
BRANCH_CFG_OLD="cfgold"

# make_config_repo -- make_repo plus three further local branches to configure lines onto, and
# a declaration file naming the checked-out branch as the integration branch and declaring no
# `landing_lines`. The file's other keys are laid out irregularly on purpose: a compact object,
# an expanded array, mixed indentation, a key order a sorting printer would change, and an
# escaped non-ASCII character a re-encoding printer would rewrite.
make_config_repo() {
  local d
  d="$(make_repo)"
  git -C "$d" branch "$BRANCH_CFG_LINE" "$BRANCH_TARGET"
  git -C "$d" branch "$BRANCH_CFG_REL" "$BRANCH_TARGET"
  git -C "$d" branch "$BRANCH_CFG_OLD" "$BRANCH_TARGET"
  cat >"$d/.claude-extensions.json" <<EOF
{
    "zeta": {"b":1,"a":[1,2]},
  "extensions": [
    "x",
      "y"
  ],
  "alpha": "caf\u00e9 \/ slash",
    "integration_branch": "${BRANCH_TARGET}"
}
EOF
  printf '%s' "$d"
}

# cfg_reader <repo> -- runs the declaration reader the way every consumer does. Sets CFG_LINES
# (its stdout) and CFG_WARN (its stderr; empty means no entry was dropped).
cfg_reader() {
  local repo="$1"
  CFG_LINES="$(bash -c 'source "$1" && batch_admission_landing_lines "$2"' _ \
    "$LIBDIR/batch-admission-lib.sh" "$repo" 2>"$WORKDIR/cfg-reader.err")"
  CFG_WARN="$(cat "$WORKDIR/cfg-reader.err" 2>/dev/null || true)"
}

# cfg_outside_member_unchanged <original> <result> -- 0 when <result> is <original> with one
# contiguous span inserted at the `"landing_lines"` key, so deleting that span restores the
# original bytes exactly.
cfg_outside_member_unchanged() {
  local orig="$1" res="$2" at extra
  at="$(grep -b -o '"landing_lines"' "$res" | head -n1 | cut -d: -f1)"
  [ -n "$at" ] || return 1
  extra="$(($(wc -c <"$res") - $(wc -c <"$orig")))"
  [ "$extra" -gt 0 ] || return 1
  {
    head -c "$at" "$res"
    tail -c "+$((at + extra + 1))" "$res"
  } | cmp -s - "$orig"
}

# --- get over a repository declaring nothing, and over one with no declaration file ----------
repo="$(make_config_repo)"
run_ss "$repo" config get
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$LAST_OUT" = "CONFIG mode=stack state=undeclared
CONFIG mode=pr state=undeclared" ]; then
  common_test_pass "config get: a repository declaring nothing prints state=undeclared for both modes, stack first"
else
  common_test_fail "config get (nothing declared)" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -f "$repo/.claude-extensions.json"
run_ss "$repo" config get --mode pr
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "CONFIG mode=pr state=undeclared" ]; then
  common_test_pass "config get --mode pr: with no declaration file at all, prints the one line for that mode and exits 0"
else
  common_test_fail "config get --mode (no file)" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
run_ss "$repo" config get --mode bogus
assert_refusal "config get --mode with an unrecognised mode refuses exit 2 usage_error" 2 usage_error
run_ss "$repo" config
assert_refusal "config with no action refuses exit 2 usage_error" 2 usage_error
run_ss "$repo" config set
assert_refusal "config set with no answer refuses exit 2 usage_error" 2 usage_error
run_ss "$repo" config set --stack-target noslash
assert_refusal "config set --stack-target with no <remote>/<branch> shape refuses exit 2 usage_error" 2 usage_error
rm -rf "$repo"

# --- round trip, one target for both modes ---------------------------------------------------
repo="$(make_config_repo)"
cp "$repo/.claude-extensions.json" "$WORKDIR/cfg-orig.json"
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}" --pr-target "/${BRANCH_CFG_LINE}" --pr-source work-ref
cfg_set_out="$LAST_OUT"
cfg_set_code="$LAST_CODE"
cfg_reader "$repo"
if [ "$cfg_set_code" -eq 0 ] \
  && printf '%s\n' "$cfg_set_out" | head -n1 | grep -qxF "CONFIG written path=.claude-extensions.json" \
  && [ -z "$CFG_WARN" ] \
  && [ "$(printf '%s' "$CFG_LINES" | jq -c 'map({id, remote, branch, modes})')" = '[{"id":"/'"$BRANCH_CFG_LINE"'","remote":"","branch":"'"$BRANCH_CFG_LINE"'","modes":["squash","pr"]}]' ] \
  && [ "$(jq -c '.landing_lines' "$repo/.claude-extensions.json")" = '[{"id":"/'"$BRANCH_CFG_LINE"'","remote":"","branch":"'"$BRANCH_CFG_LINE"'","mode":["stack","pr"]}]' ]; then
  common_test_pass "config set, one target for both modes: writes ONE entry listing both modes with the literal <remote>/<branch> id, and the reader echoes it with no dropped-entry warning"
else
  common_test_fail "config set (one target, both modes)" "exit=${cfg_set_code} out=${cfg_set_out} lines=${CFG_LINES} warn=${CFG_WARN}"
fi

cfg_want_get="CONFIG mode=stack state=declared target=/${BRANCH_CFG_LINE} line=/${BRANCH_CFG_LINE} source=${BRANCH_TARGET}
CONFIG mode=pr state=declared target=/${BRANCH_CFG_LINE} line=/${BRANCH_CFG_LINE} source=work-ref"
run_ss "$repo" config get
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "$cfg_want_get" ] \
  && [ "$(printf '%s\n' "$cfg_set_out" | tail -n +2)" = "$cfg_want_get" ]; then
  common_test_pass "config get: prints the written pairs back, and set printed the same two lines after its CONFIG written line"
else
  common_test_fail "config get after set (one target)" "exit=${LAST_CODE} out=${LAST_OUT} set_out=${cfg_set_out}"
fi

if cfg_outside_member_unchanged "$WORKDIR/cfg-orig.json" "$repo/.claude-extensions.json"; then
  common_test_pass "config set, insert into an irregular layout: deleting the inserted member restores the original bytes exactly"
else
  common_test_fail "config set insert byte identity (irregular layout)" "$(cat "$repo/.claude-extensions.json")"
fi

cp "$repo/.claude-extensions.json" "$WORKDIR/cfg-after-first.json"
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}" --pr-target "/${BRANCH_CFG_LINE}" --pr-source work-ref
if [ "$LAST_CODE" -eq 0 ] && [ "$(printf '%s\n' "$LAST_OUT" | head -n1)" = "CONFIG unchanged" ] \
  && cmp -s "$WORKDIR/cfg-after-first.json" "$repo/.claude-extensions.json"; then
  common_test_pass "config set: a second identical set prints CONFIG unchanged and leaves the file byte-identical"
else
  common_test_fail "config set idempotence (one target)" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

# --- round trip, a stack line feeding a pr line, written OVER the declaration above ----------
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}" --pr-target "/${BRANCH_CFG_REL}" --pr-source stack
cfg_set_code="$LAST_CODE"
cfg_set_out="$LAST_OUT"
cfg_reader "$repo"
if [ "$cfg_set_code" -eq 0 ] && [ -z "$CFG_WARN" ] \
  && [ "$(jq -c '.landing_lines' "$repo/.claude-extensions.json")" = '[{"id":"/'"$BRANCH_CFG_LINE"'","remote":"","branch":"'"$BRANCH_CFG_LINE"'","mode":"stack"},{"id":"/'"$BRANCH_CFG_REL"'","remote":"","branch":"'"$BRANCH_CFG_REL"'","mode":"pr","source":"/'"$BRANCH_CFG_LINE"'"}]' ] \
  && [ "$(printf '%s' "$CFG_LINES" | jq -c 'map(.modes)')" = '[["squash"],["pr"]]' ]; then
  common_test_pass "config set, a stack line feeding a pr line: writes two entries, the pr entry naming the stack line's id as its source, accepted by the reader with no warning"
else
  common_test_fail "config set (stack line feeding a pr line)" "exit=${cfg_set_code} out=${cfg_set_out} file=$(cat "$repo/.claude-extensions.json") warn=${CFG_WARN}"
fi

if cfg_outside_member_unchanged "$WORKDIR/cfg-orig.json" "$repo/.claude-extensions.json"; then
  common_test_pass "config set, replace over an irregular layout: after a second set with different answers every byte outside the member is still the original's"
else
  common_test_fail "config set replace byte identity (irregular layout)" "$(cat "$repo/.claude-extensions.json")"
fi

cfg_want_stack="CONFIG mode=stack state=declared target=/${BRANCH_CFG_LINE} line=/${BRANCH_CFG_LINE} source=${BRANCH_TARGET}"
cfg_want_pr="CONFIG mode=pr state=declared target=/${BRANCH_CFG_REL} line=/${BRANCH_CFG_REL} source=line:/${BRANCH_CFG_LINE}"
run_ss "$repo" config get --mode stack
cfg_get_stack="$LAST_OUT"
run_ss "$repo" config get --mode pr
if [ "$cfg_get_stack" = "$cfg_want_stack" ] && [ "$LAST_OUT" = "$cfg_want_pr" ]; then
  common_test_pass "config get --mode: each mode resolves its target and its source from the declaration alone, one line each -- nothing is left to ask"
else
  common_test_fail "config get --mode after set" "stack=[${cfg_get_stack}] pr=[${LAST_OUT}]"
fi

cp "$repo/.claude-extensions.json" "$WORKDIR/cfg-after-second.json"
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}" --pr-target "/${BRANCH_CFG_REL}" --pr-source stack
if [ "$LAST_CODE" -eq 0 ] && [ "$(printf '%s\n' "$LAST_OUT" | head -n1)" = "CONFIG unchanged" ] \
  && cmp -s "$WORKDIR/cfg-after-second.json" "$repo/.claude-extensions.json"; then
  common_test_pass "config set: a second identical set over the two-line declaration prints CONFIG unchanged and leaves the file byte-identical"
else
  common_test_fail "config set idempotence (two lines)" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

# The pr source follows the stack line when only the stack answer moves, and is dropped with it.
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_OLD}"
cfg_follow="$(jq -c '.landing_lines | map({id, mode, source})' "$repo/.claude-extensions.json")"
run_ss "$repo" config set --stack-target none
cfg_dropped="$(jq -c '.landing_lines' "$repo/.claude-extensions.json")"
if [ "$cfg_follow" = '[{"id":"/'"$BRANCH_CFG_REL"'","mode":"pr","source":"/'"$BRANCH_CFG_OLD"'"},{"id":"/'"$BRANCH_CFG_OLD"'","mode":"stack","source":null}]' ] \
  && [ "$cfg_dropped" = '[{"id":"/'"$BRANCH_CFG_REL"'","remote":"","branch":"'"$BRANCH_CFG_REL"'","mode":"pr"}]' ] \
  && printf '%s' "$LAST_OUT" | grep -qxF "CONFIG mode=stack state=undeclared"; then
  common_test_pass "config set: an omitted --pr-source follows the stack line to its new id, and 'none' drops the stack line and the source that named it"
else
  common_test_fail "config set source-follows-stack" "follow=${cfg_follow} dropped=${cfg_dropped} out=${LAST_OUT}"
fi
rm -rf "$repo"

# --- byte identity over a one-line compact file ----------------------------------------------
repo="$(make_config_repo)"
printf '{"integration_branch":"%s","extensions":{"a":1}}' "$BRANCH_TARGET" >"$repo/.claude-extensions.json"
cp "$repo/.claude-extensions.json" "$WORKDIR/cfg-orig.json"
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}" --pr-target "/${BRANCH_CFG_REL}" --pr-source stack
cfg_reader "$repo"
if [ "$LAST_CODE" -eq 0 ] && [ -z "$CFG_WARN" ] && [ "$(wc -l <"$repo/.claude-extensions.json")" -eq 0 ] \
  && cfg_outside_member_unchanged "$WORKDIR/cfg-orig.json" "$repo/.claude-extensions.json"; then
  common_test_pass "config set, insert into a one-line compact file: the member is inserted on that one line and deleting it restores the original bytes"
else
  common_test_fail "config set insert byte identity (compact file)" "exit=${LAST_CODE} file=$(cat "$repo/.claude-extensions.json")"
fi
run_ss "$repo" config set --pr-target "/${BRANCH_CFG_OLD}"
if [ "$LAST_CODE" -eq 0 ] && cfg_outside_member_unchanged "$WORKDIR/cfg-orig.json" "$repo/.claude-extensions.json" \
  && [ "$(jq -c '.landing_lines | map({branch, mode, source})' "$repo/.claude-extensions.json")" = '[{"branch":"'"$BRANCH_CFG_LINE"'","mode":"stack","source":null},{"branch":"'"$BRANCH_CFG_OLD"'","mode":"pr","source":"/'"$BRANCH_CFG_LINE"'"}]' ]; then
  common_test_pass "config set, replace in a compact file: every byte outside the member is unchanged, and the pr source travels with the pr mode to the new target"
else
  common_test_fail "config set replace byte identity (compact file)" "exit=${LAST_CODE} file=$(cat "$repo/.claude-extensions.json")"
fi
rm -rf "$repo"

# --- a hand-authored entry survives a set that keeps its branch ------------------------------
repo="$(make_config_repo)"
cat >"$repo/.claude-extensions.json" <<EOF
{
  "landing_lines": [
    {"id": "dev", "remote": "", "branch": "${BRANCH_CFG_LINE}", "mode": "squash", "note": "hand written"}
  ],
  "other": true
}
EOF
cp "$repo/.claude-extensions.json" "$WORKDIR/cfg-orig.json"
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}"
cfg_keep_out="$(printf '%s\n' "$LAST_OUT" | head -n1)"
cmp -s "$WORKDIR/cfg-orig.json" "$repo/.claude-extensions.json"
cfg_keep_same=$?
run_ss "$repo" config set --pr-target "/${BRANCH_CFG_REL}" --pr-source stack
cfg_reader "$repo"
if [ "$cfg_keep_out" = "CONFIG unchanged" ] && [ "$cfg_keep_same" -eq 0 ] && [ "$LAST_CODE" -eq 0 ] && [ -z "$CFG_WARN" ] \
  && [ "$(jq -c '.landing_lines[0]' "$repo/.claude-extensions.json")" = '{"id":"dev","remote":"","branch":"'"$BRANCH_CFG_LINE"'","mode":"squash","note":"hand written"}' ] \
  && [ "$(jq -c '.landing_lines[1]' "$repo/.claude-extensions.json")" = '{"id":"/'"$BRANCH_CFG_REL"'","remote":"","branch":"'"$BRANCH_CFG_REL"'","mode":"pr","source":"dev"}' ] \
  && [ "$(jq -c '.other' "$repo/.claude-extensions.json")" = "true" ] \
  && [ "$(head -n1 "$repo/.claude-extensions.json")" = "{" ] && [ "$(tail -n2 "$repo/.claude-extensions.json")" = '  "other": true
}' ] \
  && ! grep -q '"modes"' "$repo/.claude-extensions.json"; then
  common_test_pass "config set: a hand-authored entry keeps its own id, its extra key and its mode spelling; the new pr line names that id as its source; the reader's derived modes key is never written back"
else
  common_test_fail "config set keeps a hand-authored entry" "keep_out=${cfg_keep_out} same=${cfg_keep_same} exit=${LAST_CODE} file=$(cat "$repo/.claude-extensions.json") warn=${CFG_WARN}"
fi
rm -rf "$repo"

# --- refusals: each by name, each writing nothing --------------------------------------------
repo="$(make_config_repo)"
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}" --pr-target "/${BRANCH_CFG_REL}" --pr-source stack
cp "$repo/.claude-extensions.json" "$WORKDIR/cfg-before.json"

run_ss "$repo" config set --stack-target "/${BRANCH_TARGET}"
cfg_r46_ok=0
[ "$LAST_CODE" -eq 46 ] && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-series.sh: stack_target_is_integration_branch:" \
  && cmp -s "$WORKDIR/cfg-before.json" "$repo/.claude-extensions.json" && cfg_r46_ok=1
if [ "$cfg_r46_ok" -eq 1 ]; then
  common_test_pass "config set: a --stack target equal to the declared integration branch refuses 46 stack_target_is_integration_branch and leaves the file byte-identical"
else
  common_test_fail "config set refusal 46" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

run_ss "$repo" config set --pr-target "/${BRANCH_CFG_LINE}"
cfg_r47a="$LAST_CODE"
cfg_r47a_out="$LAST_OUT"
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_REL}" --pr-target "/${BRANCH_CFG_REL}" --pr-source stack
if [ "$cfg_r47a" -eq 47 ] && printf '%s' "$cfg_r47a_out" | grep -q "REFUSED: slice-series.sh: pr_target_is_its_source:" \
  && [ "$LAST_CODE" -eq 47 ] && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-series.sh: pr_target_is_its_source:" \
  && cmp -s "$WORKDIR/cfg-before.json" "$repo/.claude-extensions.json"; then
  common_test_pass "config set: a --pr target equal to its source refuses 47 pr_target_is_its_source -- moved onto the stack line, or answered that way outright -- and leaves the file byte-identical"
else
  common_test_fail "config set refusal 47" "a=${cfg_r47a} [${cfg_r47a_out}] b=${LAST_CODE} [${LAST_OUT}]"
fi

run_ss "$repo" config set --stack-target none --pr-source stack
cfg_u1="$LAST_CODE"
if [ "$cfg_u1" -eq 2 ] && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-series.sh: usage_error:" \
  && cmp -s "$WORKDIR/cfg-before.json" "$repo/.claude-extensions.json"; then
  common_test_pass "config set: --pr-source stack with no stack line declared or answered refuses exit 2 usage_error and writes nothing"
else
  common_test_fail "config set --pr-source stack with no stack line" "exit=${cfg_u1} out=${LAST_OUT}"
fi

printf '[1, 2]\n' >"$repo/.claude-extensions.json"
run_ss "$repo" config set --pr-target "/${BRANCH_CFG_REL}"
cfg_r48_shape="$LAST_CODE"
cfg_r48_shape_file="$(cat "$repo/.claude-extensions.json")"
rm -f "$repo/.claude-extensions.json"
run_ss "$repo" config set --pr-target "/${BRANCH_CFG_REL}"
if [ "$cfg_r48_shape" -eq 48 ] && [ "$cfg_r48_shape_file" = "[1, 2]" ] \
  && [ "$LAST_CODE" -eq 48 ] && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-series.sh: declaration_unwritable:" \
  && [ ! -e "$repo/.claude-extensions.json" ] \
  && [ -z "$(find "$repo" -maxdepth 1 -name '.claude-extensions.json.*' -print)" ]; then
  common_test_pass "config set: a missing declaration file, or one that is not a JSON object, refuses 48 declaration_unwritable; no file is created and no temporary file is left behind"
else
  common_test_fail "config set refusal 48" "shape=${cfg_r48_shape} missing=${LAST_CODE} out=${LAST_OUT}"
fi

# A result the reader would drop an entry from is refused, never written: here a hand-authored
# entry that is already malformed rides along into the new array.
cat >"$repo/.claude-extensions.json" <<EOF
{"landing_lines": [{"id": "", "remote": "", "branch": "${BRANCH_CFG_OLD}", "mode": "pr"}]}
EOF
cp "$repo/.claude-extensions.json" "$WORKDIR/cfg-before.json"
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}"
if [ "$LAST_CODE" -eq 48 ] && printf '%s' "$LAST_OUT" | grep -q "the declaration reader would not accept the result" \
  && cmp -s "$WORKDIR/cfg-before.json" "$repo/.claude-extensions.json" \
  && [ -z "$(find "$repo" -maxdepth 1 -name '.claude-extensions.json.*' -print)" ]; then
  common_test_pass "config set: a result the declaration reader would drop an entry from refuses 48 and leaves the file byte-identical"
else
  common_test_fail "config set refusal 48 (reader check)" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

cat >"$repo/.claude-extensions.json" <<EOF
{"landing_lines": [
  {"id": "one", "remote": "", "branch": "${BRANCH_CFG_LINE}", "mode": "pr"},
  {"id": "two", "remote": "", "branch": "${BRANCH_CFG_REL}", "mode": ["stack", "pr"]}
]}
EOF
run_ss "$repo" config get
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "CONFIG mode=stack state=declared target=/${BRANCH_CFG_REL} line=two source=undeclared
CONFIG mode=pr state=ambiguous lines=one,two" ]; then
  common_test_pass "config get: two lines listing one mode print state=ambiguous naming both ids, and an undeclared integration branch reads source=undeclared"
else
  common_test_fail "config get ambiguous" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# --- candidates: marks from a forge answer the script is handed, never one it fetches --------
repo="$(make_config_repo)"
git -C "$repo" branch "slice/s1/a" "$BRANCH_TARGET"
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}" --pr-target "/${BRANCH_CFG_REL}" --pr-source stack

cat >"$repo/facts-github.json" <<EOF
{"data": {"repository": {"viewerPermission": "WRITE", "refs": {"nodes": [
  {"name": "${BRANCH_CFG_LINE}", "refUpdateRule": null},
  {"name": "${BRANCH_CFG_REL}", "refUpdateRule": {"viewerCanPush": true, "requiredApprovingReviewCount": 1, "requiredStatusCheckContexts": []}},
  {"name": "${BRANCH_CFG_OLD}", "refUpdateRule": {"viewerCanPush": true, "requiredApprovingReviewCount": null, "requiredStatusCheckContexts": []}},
  {"name": "${BRANCH_TARGET}", "refUpdateRule": null}
]}}}}
EOF
run_ss "$repo" config candidates --remote "" --forge github --facts facts-github.json
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(printf '%s\n' "$LAST_OUT" | head -n1)" = "FORGE github permission=write" ] \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_CFG_LINE} protection=none stack=ok serves=stack" \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_CFG_REL} protection=protected stack=no:no-direct-push serves=pr" \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_CFG_OLD} protection=protected stack=ok serves=-" \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_TARGET} protection=none stack=no:integration-branch serves=-" \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_WORK} protection=unknown stack=ok serves=-" \
  && ! printf '%s\n' "$LAST_OUT" | grep -q "^BRANCH slice/"; then
  common_test_pass "config candidates, github answer: an open branch, a protected one the operator cannot push to directly, a protected one they can, the integration branch, a branch the answer does not mention (unknown, selectable) -- and no slice/* branch"
else
  common_test_fail "config candidates (github)" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

jq '.data.repository.viewerPermission = "READ"' "$repo/facts-github.json" >"$repo/facts-read.json"
run_ss "$repo" config candidates --remote "" --facts facts-read.json
if [ "$(printf '%s\n' "$LAST_OUT" | head -n1)" = "FORGE github permission=read" ] \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_CFG_LINE} protection=none stack=no:no-push-permission serves=stack" \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_TARGET} protection=none stack=no:integration-branch serves=-"; then
  common_test_pass "config candidates, github answer with read permission: no branch is a --stack target (no-push-permission), the forge detected from the answer's own shape"
else
  common_test_fail "config candidates (github, read permission)" "out=${LAST_OUT}"
fi

cat >"$repo/facts-gitlab.json" <<EOF
{"project": {"permissions": {"project_access": {"access_level": 30}, "group_access": null}},
 "branches": [
  {"name": "${BRANCH_CFG_LINE}", "protected": false, "can_push": true},
  {"name": "${BRANCH_CFG_REL}", "protected": true, "can_push": false},
  {"name": "${BRANCH_TARGET}", "protected": true, "can_push": true}
]}
EOF
run_ss "$repo" config candidates --remote "" --forge gitlab --facts - <"$repo/facts-gitlab.json"
if [ "$LAST_CODE" -eq 0 ] \
  && [ "$(printf '%s\n' "$LAST_OUT" | head -n1)" = "FORGE gitlab permission=developer" ] \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_CFG_LINE} protection=none stack=ok serves=stack" \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_CFG_REL} protection=protected stack=no:no-direct-push serves=pr" \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_TARGET} protection=protected stack=no:integration-branch serves=-" \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_CFG_OLD} protection=unknown stack=ok serves=-"; then
  common_test_pass "config candidates, gitlab answer on stdin: the same marks from the project's access level and each branch's protected/can_push"
else
  common_test_fail "config candidates (gitlab)" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

# The unreachable forge: no facts, empty facts, facts that do not parse, an error body, and an
# answer of the wrong forge's shape. Each prints the ONE line and leaves every branch but the
# integration branch selectable.
: >"$repo/facts-empty.json"
printf 'gh: could not resolve host\n' >"$repo/facts-garbage.json"
printf '{"message": "Bad credentials", "status": "401"}\n' >"$repo/facts-error.json"
cfg_unreach_ok=1
cfg_unreach_detail=""
for cfg_facts in "" "--facts facts-empty.json" "--facts facts-garbage.json" "--facts facts-error.json" "--facts no-such-file.json" "--forge gitlab --facts facts-github.json"; do
  # shellcheck disable=SC2086
  run_ss "$repo" config candidates --remote "" $cfg_facts
  if [ "$LAST_CODE" -ne 0 ] \
    || [ "$(printf '%s\n' "$LAST_OUT" | grep -c '^FORGE ')" -ne 1 ] \
    || [ "$(printf '%s\n' "$LAST_OUT" | head -n1)" != "FORGE unreachable: permission and protection are unknown; every branch is selectable" ] \
    || [ "$(printf '%s\n' "$LAST_OUT" | grep -c '^BRANCH .* protection=unknown stack=ok ')" -ne 4 ] \
    || ! printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_TARGET} protection=unknown stack=no:integration-branch serves=-"; then
    cfg_unreach_ok=0
    cfg_unreach_detail="${cfg_unreach_detail} [${cfg_facts}] exit=${LAST_CODE} out=${LAST_OUT}"
  fi
done
if [ "$cfg_unreach_ok" -eq 1 ]; then
  common_test_pass "config candidates, unreachable forge: no facts, empty facts, unparsable facts, an error body, a missing facts file and a wrong-shape answer each print exactly one FORGE unreachable line and leave every branch but the integration branch selectable"
else
  common_test_fail "config candidates (unreachable forge)" "$cfg_unreach_detail"
fi

# A named remote lists that remote's tracking branches only -- never its HEAD pointer.
git -C "$repo" update-ref "refs/remotes/rem/${BRANCH_CFG_LINE}" "$BRANCH_TARGET"
git -C "$repo" update-ref "refs/remotes/rem/slice/s1/a" "$BRANCH_TARGET"
git -C "$repo" symbolic-ref "refs/remotes/rem/HEAD" "refs/remotes/rem/${BRANCH_CFG_LINE}"
run_ss "$repo" config candidates --remote rem
if [ "$LAST_CODE" -eq 0 ] && [ "$(printf '%s\n' "$LAST_OUT" | grep -c '^BRANCH ')" -eq 1 ] \
  && printf '%s\n' "$LAST_OUT" | grep -qxF "BRANCH ${BRANCH_CFG_LINE} protection=unknown stack=ok serves=-"; then
  common_test_pass "config candidates --remote <name>: lists that remote's tracking branches only -- not its HEAD pointer, not slice/*, and serves= is keyed on the remote too"
else
  common_test_fail "config candidates (named remote)" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
run_ss "$repo" config candidates
cfg_cand_usage="$LAST_CODE"
run_ss "$repo" config candidates --remote "" --forge bitbucket
if [ "$cfg_cand_usage" -eq 2 ] && [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "config candidates: a missing --remote and an unrecognised --forge each exit 2"
else
  common_test_fail "config candidates usage" "no_remote=${cfg_cand_usage} bad_forge=${LAST_CODE}"
fi
rm -rf "$repo"

# --- precedence: a declared line outranks a last-used record for the same line ---------------
repo="$(make_config_repo)"
run_ss "$repo" landing-mode set --work-ref "$BRANCH_WORK" --target "/${BRANCH_CFG_LINE}" pr
run_ss "$repo" landing-mode set --work-ref "$BRANCH_WORK" --target "/${BRANCH_CFG_OLD}" squash
run_ss "$repo" landing-mode get --work-ref "$BRANCH_WORK" --target "/${BRANCH_CFG_LINE}"
cfg_lm_before="$LAST_OUT"
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}"
run_ss "$repo" landing-mode get --work-ref "$BRANCH_WORK" --target "/${BRANCH_CFG_LINE}"
cfg_lm_declared="$LAST_OUT"
run_ss "$repo" landing-mode get --work-ref "$BRANCH_WORK" --target "/${BRANCH_CFG_OLD}"
cfg_lm_other="$LAST_OUT"
run_ss "$repo" landing-mode get
if [ "$cfg_lm_before" = "mode=pr source=last-used" ] \
  && [ "$cfg_lm_declared" = "mode=squash source=declared" ] \
  && [ "$cfg_lm_other" = "mode=squash source=last-used" ] \
  && [ "$LAST_OUT" = "mode=pr source=default" ] \
  && [ "$(jq -r --arg k "${BRANCH_WORK}|/${BRANCH_CFG_LINE}" '.lines[$k]' "$repo/specs/.orchestration/slice-landing-mode.json")" = "pr" ]; then
  common_test_pass "landing-mode get, keyed: a declared stack-only line resolves mode=squash source=declared over a last-used record saying pr for the same line; an undeclared line still resolves its own record; the record itself and the bare form are untouched"
else
  common_test_fail "landing-mode precedence" "before=[${cfg_lm_before}] declared=[${cfg_lm_declared}] other=[${cfg_lm_other}] bare=[${LAST_OUT}]"
fi
rm -rf "$repo"

# --- left behind: an unfinished series off its mode's declared pair is named, never moved ----
repo="$(make_config_repo)"
mkdir -p "$repo/specs/.orchestration/slices"
base_doc | jq --arg b "$BRANCH_CFG_OLD" '.series_id = "lb_open" | .target.branch = $b' \
  >"$repo/specs/.orchestration/slices/lb_open.json"
base_doc | jq --arg b "$BRANCH_CFG_OLD" '.series_id = "lb_done" | .target.branch = $b | .slices |= map(.state = "merged")' \
  >"$repo/specs/.orchestration/slices/lb_done.json"
base_doc | jq --arg b "$BRANCH_CFG_OLD" '.series_id = "lb_stack" | .target.branch = $b | .landing_mode = "squash"' \
  >"$repo/specs/.orchestration/slices/lb_stack.json"
printf 'not json' >"$repo/specs/.orchestration/slices/lb_broken.json"
cp "$repo/specs/.orchestration/slices/lb_open.json" "$WORKDIR/cfg-lb-open.json"

run_ss "$repo" config get
cfg_lb_undeclared="$(printf '%s\n' "$LAST_OUT" | grep -c '^SERIES ' || true)"
run_ss "$repo" config set --pr-target "/${BRANCH_CFG_OLD}" --pr-source work-ref
cfg_lb_on_pair="$(printf '%s\n' "$LAST_OUT" | grep -c '^SERIES ' || true)"
run_ss "$repo" config set --pr-target "/${BRANCH_CFG_REL}"
cfg_lb_set_out="$LAST_OUT"
run_ss "$repo" config get
cfg_lb_get_out="$LAST_OUT"
run_ss "$repo" config get --mode stack
cfg_lb_line="SERIES lb_open mode=pr target=/${BRANCH_CFG_OLD} left_behind=yes"
if [ "$cfg_lb_undeclared" -eq 0 ] && [ "$cfg_lb_on_pair" -eq 0 ] \
  && [ "$(printf '%s\n' "$cfg_lb_set_out" | grep '^SERIES ')" = "$cfg_lb_line" ] \
  && [ "$(printf '%s\n' "$cfg_lb_get_out" | grep '^SERIES ')" = "$cfg_lb_line" ] \
  && ! printf '%s\n' "$LAST_OUT" | grep -q '^SERIES ' \
  && cmp -s "$WORKDIR/cfg-lb-open.json" "$repo/specs/.orchestration/slices/lb_open.json"; then
  common_test_pass "left behind: an unfinished pr series on the old target is named by set and by get once the pr pair moves -- not while the mode is undeclared, not while it sits on the pair; a fully merged series, a series of the other mode and an unreadable document are not named; the series document is not rewritten"
else
  common_test_fail "left-behind report" "undeclared=${cfg_lb_undeclared} on_pair=${cfg_lb_on_pair} set=[${cfg_lb_set_out}] get=[${cfg_lb_get_out}] stack=[${LAST_OUT}]"
fi

# The source half of the pair: the series sits on the declared target, and the line it takes
# its commits from is no longer the declared one.
run_ss "$repo" config set --stack-target "/${BRANCH_CFG_LINE}" --pr-target "/${BRANCH_CFG_OLD}" --pr-source stack
cfg_lb_src_out="$LAST_OUT"
run_ss "$repo" config get --mode stack
if [ "$(printf '%s\n' "$cfg_lb_src_out" | grep '^SERIES ' | sort)" = "SERIES lb_open mode=pr target=/${BRANCH_CFG_OLD} left_behind=yes
SERIES lb_stack mode=stack target=/${BRANCH_CFG_OLD} left_behind=yes" ] \
  && [ "$(printf '%s\n' "$LAST_OUT" | grep '^SERIES ')" = "SERIES lb_stack mode=stack target=/${BRANCH_CFG_OLD} left_behind=yes" ]; then
  common_test_pass "left behind: a work-ref-cut pr series on a line that now names a source is named, as is a stack series off the declared stack line; --mode narrows the report to one mode"
else
  common_test_fail "left-behind report (source and stack halves)" "set=[${cfg_lb_src_out}] stack=[${LAST_OUT}]"
fi
rm -rf "$repo"

# --- static: the config arms make no forge call of their own ---------------------------------
cfg_block="$(sed -n '/^SS_DECLARATION_FILE=/,/^ss_main() {/p' "$SS")"
cfg_forge_hits="$(printf '%s\n' "$cfg_block" | grep -nE '(^|[^[:alnum:]_.-])(gh|glab|curl)[[:space:]]' | grep -v '^[0-9]*:[[:space:]]*#' || true)"
if [ -n "$cfg_block" ] && [ -z "$cfg_forge_hits" ] \
  && printf '%s\n' "$cfg_block" | grep -qF 'ss_cmd_config()'; then
  common_test_pass "static check: the config arms of slice-series.sh invoke no forge CLI and no network client -- the forge answer is handed in as --facts"
else
  common_test_fail "static check: forge invocation inside the config arms" "$cfg_forge_hits"
fi

# =======================================================================
# PROMOTED SERIES, in commands/slice.md: the command reaches the promote path from the
# repository's declaration alone. Static assertions over the command text, step by step. No
# flag selects it: the argument hint and the usage line carry the two mode flags and --config.
# =======================================================================

# cmd_step_body <n> -- the text of STEP <n> of commands/slice.md: from its own heading to the
# next step's heading, or for the last step to the first top-level section after it.
cmd_step_body() {
  local n="$1" start end
  start="$(grep -n "^### STEP ${n}:" "$CMD" | head -n1 | cut -d: -f1)"
  [ -n "$start" ] || return 0
  end="$(awk -v s="$start" 'NR > s && (/^### STEP [0-9]+:/ || /^## /) {print NR; exit}' "$CMD")"
  [ -n "$end" ] || end="$(($(wc -l <"$CMD") + 1))"
  sed -n "${start},$((end - 1))p" "$CMD"
}

pc_vocab="$(sed -n '/^## Vocabulary/,/^## Usage/p' "$CMD")"
pc_landing_line="$(printf '%s\n' "$pc_vocab" | grep -n '^- \*\*Landing line\*\*' | head -n1 | cut -d: -f1)"
pc_source_line="$(printf '%s\n' "$pc_vocab" | grep -n '^- \*\*Source\*\*: the declared line a `--pr` series takes its commits from; absent, the work ref\.$' | head -n1 | cut -d: -f1)"
if [ -n "$pc_source_line" ] && [ -n "$pc_landing_line" ] && [ "$((pc_landing_line - pc_source_line))" -eq 1 ] \
  && printf '%s\n' "$pc_vocab" | grep -q '^- \*\*Work ref\*\*: the branch this command runs on'; then
  common_test_pass "promoted, static: Vocabulary carries Source directly beside Landing line, and Work ref is the branch the command runs on"
else
  common_test_fail "promoted, static: Vocabulary" "source_line=${pc_source_line} landing_line=${pc_landing_line}"
fi

pc_hint='argument-hint: "[--review] [--local-greenness] [--pr | --stack | --config] [free-text description of what to slice]"'
pc_usage='/slice [--review] [--local-greenness] [--pr | --stack | --config] [free-text description of what to slice]'
if [ "$(grep -c '^argument-hint:' "$CMD")" -eq 1 ] && grep -qxF "$pc_hint" "$CMD" && grep -qxF "$pc_usage" "$CMD" \
  && ! grep -qE -- '--(from|source|promote)([^-[:alnum:]]|$)' "$CMD"; then
  common_test_pass "promoted, static: the argument hint and usage line carry the two mode flags and --config -- no flag selects the promote path"
else
  common_test_fail "promoted, static: argument hint / usage line" "hint=$(grep '^argument-hint:' "$CMD")"
fi

pc_step2="$(cmd_step_body 2)"
if printf '%s\n' "$pc_step2" | grep -qF 'bash .claude/scripts/slice-series.sh config get --mode <pr|stack>' \
  && printf '%s\n' "$pc_step2" | grep -qF "the line's \`target=\` is the target. Print it and ask nothing." \
  && printf '%s\n' "$pc_step2" | grep -qF 'which is not the id of any declared landing line.' \
  && printf '%s\n' "$pc_step2" | grep -qF 'declares itself as its own' \
  && printf '%s\n' "$pc_step2" | grep -qF 'declares a source that is not a' \
  && printf '%s\n' "$pc_step2" | grep -qF 'it never falls back to cutting' \
  && printf '%s\n' "$pc_step2" | grep -qF 'source     <line id> (<remote>/<branch>) at <sha>   (or: source     the work ref)' \
  && printf '%s\n' "$pc_step2" | grep -qF 'git rev-list --first-parent --count'; then
  common_test_pass "promoted, static: STEP 2 reads the declared target through config get --mode, and carries the three source refusals with no fall-back, the source print line, and the measurement against the source"
else
  common_test_fail "promoted, static: STEP 2" ""
fi

pc_step3="$(cmd_step_body 3)"
if printf '%s\n' "$pc_step3" | tr '\n' ' ' | grep -qF 'review skipped: a promoted series carries existing commits; nothing here can be revised'; then
  common_test_pass "promoted, static: STEP 3 carries the promoted skip line"
else
  common_test_fail "promoted, static: STEP 3" ""
fi

pc_step4="$(cmd_step_body 4)"
if printf '%s\n' "$pc_step4" | grep -qF 'bash .claude/scripts/slice-series.sh promote ' \
  && printf '%s\n' "$pc_step4" | grep -qF 'milestone_landed_on_line "$state_file" "<id>" "<line>"' \
  && printf '%s\n' "$pc_step4" | grep -qF 'milestone <id> already landed on <line>' \
  && printf '%s\n' "$pc_step4" | grep -qF 'nothing to promote' \
  && printf '%s\n' "$pc_step4" | grep -qF 'adopts <short' \
  && printf '%s\n' "$pc_step4" | grep -qF 'target_only=<n> promoted_merges=<m> other=<k>' \
  && printf '%s\n' "$pc_step4" | grep -qF '`narrow` is not offered'; then
  common_test_pass "promoted, static: STEP 4 subtracts a milestone already landed on the line, calls promote for a promoted run, and prints the adopts column and the target-only disclosure"
else
  common_test_fail "promoted, static: STEP 4" ""
fi

pc_step5="$(cmd_step_body 5)"
if printf '%s\n' "$pc_step5" | grep -qF 'THE MERGE-METHOD CONSTRAINT OF A PROMOTED SERIES' \
  && printf '%s\n' "$pc_step5" | grep -qF 'each request of this series must be merged with a merge commit' \
  && printf '%s\n' "$pc_step5" | grep -qF 'gh repo view --json mergeCommitAllowed,deleteBranchOnMerge' \
  && printf '%s\n' "$pc_step5" | grep -qF 'SLICE <id> adopted' \
  && printf '%s\n' "$pc_step5" | grep -qF 'merge settings'; then
  common_test_pass "promoted, static: STEP 5 names the merge-method constraint beside the retarget cost, the advisory fail-open forge read, and the adopted lines"
else
  common_test_fail "promoted, static: STEP 5" ""
fi

pc_step6="$(cmd_step_body 6)"
if printf '%s\n' "$pc_step6" | grep -qF 'this item cannot fire for a promoted series' \
  && printf '%s\n' "$pc_step6" | grep -qF 'That line is suppressed for a promoted series' \
  && printf '%s\n' "$pc_step6" | grep -qF 'merged=no landed=content' \
  && printf '%s\n' "$pc_step6" | grep -qF 'with a merge commit puts it back'; then
  common_test_pass "promoted, static: STEP 6 cannot rebuild a promoted slice, suppresses the stale-target line, and prints the squash line with its remedy"
else
  common_test_fail "promoted, static: STEP 6" ""
fi

# The only forge WRITE verbs in the command are still STEP 7's. The promoted arms add one
# read-only forge call and no write anywhere upstream of it. One line upstream of STEP 7 does
# carry the `api` subcommand: the configuration step's GraphQL read. It is dropped from this
# scan by its exact opening form and pinned read-only by the configuration-step case below --
# one occurrence in the whole command, a `query` operation, no method flag, no input file.
pc_upstream="$(sed -n "1,$(($(grep -n '^### STEP 7:' "$CMD" | head -n1 | cut -d: -f1) - 1))p" "$CMD")"
pc_write_hits="$(printf '%s\n' "$pc_upstream" | grep -vE '^[[:space:]]*facts="\$\(gh api graphql -f owner="<owner>" -f name="<name>" -f query='"'"'$' | grep -nE '\bgh[[:space:]]+(pr[[:space:]]+(create|close|edit|merge|review|comment)|api)\b|\bglab[[:space:]]+mr[[:space:]]+(create|close|edit|update|merge|approve)\b' || true)"
if [ -z "$pc_write_hits" ]; then
  common_test_pass "promoted, static: no forge write verb appears upstream of STEP 7"
else
  common_test_fail "promoted, static: forge write upstream of STEP 7" "$pc_write_hits"
fi

# =======================================================================
# CONFIG, in commands/slice.md: `--config` and the configuration step. Static assertions over
# the command text.
# =======================================================================

# The refusal beside --pr or --stack names both words and the unspent grant, ahead of STEP 1.
cc_refusal_line="$(grep -n 'Refused: --config and --<pr|stack>$' "$CMD" | head -n1 | cut -d: -f1 || true)"
cc_step1_line="$(grep -n '^### STEP 1:' "$CMD" | head -n1 | cut -d: -f1 || true)"
cc_parse="$(sed -n '/^\*\*Argument parsing (before STEP 1)\*\*/,/^### STEP 1:/p' "$CMD" | tr '\n' ' ')"
if [ -n "$cc_refusal_line" ] && [ -n "$cc_step1_line" ] && [ "$cc_refusal_line" -lt "$cc_step1_line" ] \
  && printf '%s' "$cc_parse" | grep -qF '`--config` the same way, noting which were present' \
  && printf '%s' "$cc_parse" | grep -qF 'cannot be combined: --config only sets where each mode draws from and lands.' \
  && printf '%s' "$cc_parse" | grep -qF 'A push grant the typed line may have minted expires unspent.'; then
  common_test_pass "config, static: --config is stripped with the other flags, and its refusal beside --pr or --stack sits ahead of STEP 1, naming both words and the grant that expires unspent"
else
  common_test_fail "config, static: the --config refusal" "refusal_line=${cc_refusal_line} step1_line=${cc_step1_line}"
fi

# cc_step -- the configuration step's own text: from its heading to the next third-level one.
cc_start="$(grep -n '^### The configuration step' "$CMD" | head -n1 | cut -d: -f1 || true)"
cc_step=""
if [ -n "$cc_start" ]; then
  cc_end="$(awk -v s="$cc_start" 'NR > s && /^### / {print NR; exit}' "$CMD")"
  [ -n "$cc_end" ] && cc_step="$(sed -n "${cc_start},$((cc_end - 1))p" "$CMD")"
fi
cc_step2_line="$(grep -n '^### STEP 2:' "$CMD" | head -n1 | cut -d: -f1 || true)"
if [ -n "$cc_step" ] && [ "$cc_start" -gt "$cc_step1_line" ] && [ "$cc_start" -lt "$cc_step2_line" ] \
  && [ "$(grep -c '^### STEP [0-9]*:' "$CMD")" -eq 7 ] \
  && printf '%s\n' "$cc_step" | grep -qF 'bash .claude/scripts/slice-series.sh config get' \
  && printf '%s\n' "$cc_step" | grep -qF 'bash .claude/scripts/slice-series.sh config candidates' \
  && printf '%s\n' "$cc_step" | grep -qF 'bash .claude/scripts/slice-series.sh config set' \
  && printf '%s\n' "$cc_step" | grep -qF 'the declared `integration_branch`' \
  && printf '%s\n' "$cc_step" | grep -qF 'is never offered as the `--stack` target' \
  && printf '%s\n' "$cc_step" | grep -qF '"slice: declare landing lines"'; then
  common_test_pass "config, static: the configuration step is a named section between STEP 1 and STEP 2 (seven numbered steps still), calls config get, candidates and set, prints the --stack source unasked, withholds a stack=no branch, and commits the declaration by its own subject"
else
  common_test_fail "config, static: the configuration step's wiring" "start=${cc_start} step1=${cc_step1_line} step2=${cc_step2_line}"
fi

# One question call, three questions, at most four options each.
cc_json_blocks="$(printf '%s\n' "$cc_step" | grep -c '^[[:space:]]*```json$' || true)"
cc_questions_keys="$(printf '%s\n' "$cc_step" | grep -c '"questions": \[' || true)"
cc_question_count="$(printf '%s\n' "$cc_step" | grep -c '"question": ' || true)"
cc_max_options="$(printf '%s\n' "$cc_step" | awk '
  /"options": \[/ {n = 0; inside = 1; next}
  inside && /\{"label":/ {n++}
  inside && /^[[:space:]]*\]/ {if (n > max) max = n; inside = 0}
  END {print max + 0}')"
if [ "$cc_json_blocks" -eq 1 ] && [ "$cc_questions_keys" -eq 1 ] && [ "$cc_question_count" -eq 3 ] \
  && [ "$cc_max_options" -ge 2 ] && [ "$cc_max_options" -le 4 ] \
  && printf '%s\n' "$cc_step" | grep -qF 'in ONE `AskUserQuestion` call' \
  && [ "$(printf '%s\n' "$cc_step" | grep -c '"label": "not used here"')" -eq 2 ]; then
  common_test_pass "config, static: the configuration step carries exactly one AskUserQuestion block holding the three questions, none with more than four options, and each target question offers 'not used here'"
else
  common_test_fail "config, static: the configuration step's question" "json_blocks=${cc_json_blocks} questions_keys=${cc_questions_keys} questions=${cc_question_count} max_options=${cc_max_options}"
fi

# It builds nothing, pushes nothing and opens nothing: no build call, no granted push, no forge
# create verb, no plain push. Its one GitHub read is the only `api` call in the whole command,
# and it is a GraphQL `query` with no method flag and no input file.
cc_out_hits="$(printf '%s\n' "$cc_step" | grep -nE '\bbuild\b|git-push-granted\.sh|\bgit[[:space:]]+push\b|\bgh[[:space:]]+pr[[:space:]]+(create|close|edit|merge|review|comment)\b|\bglab[[:space:]]+mr[[:space:]]+(create|close|edit|update|merge|approve)\b' || true)"
cc_api_all="$(grep -cE '\bgh[[:space:]]+api\b' "$CMD" || true)"
cc_api_here="$(printf '%s\n' "$cc_step" | grep -cE '^[[:space:]]*facts="\$\(gh api graphql -f owner="<owner>" -f name="<name>" -f query='"'"'$' || true)"
cc_api_unsafe="$(printf '%s\n' "$cc_step" | grep -nE '\bmutation\b|(^|[[:space:]])(-X|--method|--input)([[:space:]=]|$)|\bglab[[:space:]]+api[[:space:]]+(-X|--method)' || true)"
if [ -z "$cc_out_hits" ] && [ "$cc_api_all" -eq 1 ] && [ "$cc_api_here" -eq 1 ] && [ -z "$cc_api_unsafe" ] \
  && printf '%s\n' "$cc_step" | grep -qE '^[[:space:]]*query\(\$owner: String!, \$name: String!\) \{$' \
  && printf '%s\n' "$cc_step" | grep -qF 'viewerCanPush requiredApprovingReviewCount requiredStatusCheckContexts' \
  && printf '%s\n' "$cc_step" | grep -qF -- '--forge <github|gitlab> --facts -'; then
  common_test_pass "config, static: the configuration step names no build, no granted push and no forge write; the command's single api call is its read-only GraphQL query, handed to config candidates as --facts"
else
  common_test_fail "config, static: the configuration step's outward surface" "out_hits=[${cc_out_hits}] api_all=${cc_api_all} api_here=${cc_api_here} unsafe=[${cc_api_unsafe}]"
fi

# STEP 2: with a flag named the target is read; the target question is the mode-less path's.
cc_step2="$(cmd_step_body 2)"
cc_s2_get="$(printf '%s\n' "$cc_step2" | grep -n 'slice-series.sh config get --mode <pr|stack>' | head -n1 | cut -d: -f1 || true)"
cc_s2_bare="$(printf '%s\n' "$cc_step2" | grep -n '^\*\*With neither flag named, build the candidate set\*\*' | head -n1 | cut -d: -f1 || true)"
cc_s2_only="$(printf '%s\n' "$cc_step2" | grep -n "^or the named mode's declaration is ambiguous\.$" | head -n1 | cut -d: -f1 || true)"
cc_s2_question="$(printf '%s\n' "$cc_step2" | grep -n '"header": "Choose Target"' | head -n1 | cut -d: -f1 || true)"
cc_step2_flat="$(printf '%s\n' "$cc_step2" | tr '\n' ' ' | tr -s ' ')"
if [ -n "$cc_s2_get" ] && [ -n "$cc_s2_bare" ] && [ -n "$cc_s2_only" ] && [ -n "$cc_s2_question" ] \
  && [ "$cc_s2_get" -lt "$cc_s2_bare" ] && [ "$cc_s2_bare" -lt "$cc_s2_only" ] && [ "$cc_s2_only" -lt "$cc_s2_question" ] \
  && [ "$(printf '%s\n' "$cc_step2" | grep -c '"header": "Choose Target"')" -eq 1 ] \
  && printf '%s' "$cc_step2_flat" | grep -qF 'This question is reached only when neither flag was named, or the named mode'"'"'s declaration is ambiguous.' \
  && printf '%s' "$cc_step2_flat" | grep -qF 'run the configuration step above, then read `config get --mode` again' \
  && printf '%s' "$cc_step2_flat" | grep -qF 'neither the declaration nor the per-line record below is written for it' \
  && printf '%s' "$cc_step2_flat" | grep -qF '**IMMEDIATELY CONTINUE** to STEP 6 — no question'; then
  common_test_pass "config, static: STEP 2 reads a named mode's target through config get --mode -- a description override that saves nothing, a first run through the configuration step, an in-flight series continued without a question -- and its one target question is reached only with neither flag named or an ambiguous declaration"
else
  common_test_fail "config, static: STEP 2 with a flag named" "get=${cc_s2_get} bare=${cc_s2_bare} only=${cc_s2_only} question=${cc_s2_question}"
fi

# The resolution order, as STEP 2 gives it to the reader twice.
if printf '%s\n' "$cc_step2" | grep -qF 'source=<declared|last-used|last-used-legacy|default>' \
  && printf '%s\n' "$cc_step2" | grep -qF '(from flag | from series | from declared line | from last used | default, no record yet)' \
  && ! grep -qF 'source=<last-used|declared|last-used-legacy|default>' "$CMD"; then
  common_test_pass "config, static: STEP 2's source list reads declared, last-used, last-used-legacy, default, and the printed landing line names them in that order"
else
  common_test_fail "config, static: the resolution order in STEP 2" ""
fi

# The static forbidden-verb assertion, a third time, over the script as it now stands: the
# promote, adopt and ancestry arms use rev-list, merge-base, diff, log and update-ref only.
forbidden_hits_promoted="$(grep -nE '\bgit[[:space:]]+(push|checkout|switch|rebase)\b|\bgit[[:space:]]+merge([[:space:]]|$)|git-replay|\bgh[[:space:]]+(pr[[:space:]]+(create|close|edit|merge|review|comment)|api)\b|\bglab[[:space:]]+mr[[:space:]]+(create|close|edit|update|merge|approve)\b' "$SS" | grep -v '^[0-9]*:#' | grep -v "NEVER CALLS" || true)"
if [ -z "$forbidden_hits_promoted" ]; then
  common_test_pass "static check (promoted arms): no push/checkout/switch/merge/rebase/replay/forge-write invocation in slice-series.sh"
else
  common_test_fail "static check (promoted arms): found forbidden invocation(s)" "$forbidden_hits_promoted"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

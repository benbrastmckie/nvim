#!/usr/bin/env bash
# test-slice-series.sh - Fixture-driven regression suite covering slice-series.sh,
# commands/slice.md, and (as of the fourth declared subject below) slice-gate-forecast.sh.
# Phase 1 covers the static no-push/no-forge assertion (written and passing before any other
# case, per this task's own Decision record) and every `check` refusal class plus its passing
# path. Phase 2 adds `build` cases and the untouched-HEAD/index/worktree assertion. Phase 3 adds
# `status` cases, the union check, and two further static assertions (repo-agnosticism; no
# dependency on review-stack-prepare.sh). A later addition covers the proposal-time
# greenness-verifiability statement and the per-slice predicted-gate-status forecast (static
# assertions over commands/slice.md) and the STEP 4a plan-commit fixture (slice_plan_dir is left
# clean by a /slice --plan-shaped write-then-commit). A later addition covers the per-repo
# `landing-mode` subcommand (get/set), the OPTIONAL `landing_mode` document-schema validation in
# `check`, its inertness to `reconcile`, the squash-mode no-stack gate in `build`, and static
# assertions over the mutual-exclusion refusal, STEP 1's resolution/printed-line/record-write
# wiring, STEP 5's open-class refspec, and STEP 6's squash-mode landing-push bullet.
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
# Phase 1 (next): the `next` subcommand and its coverage read.
# =====================================================================

# write_state_json <repo> <milestones-json-array> -- writes a specs/state.json carrying the
# given roadmap_milestones array into the sandbox repo. make_repo itself writes none, so every
# `next` case supplies its own.
write_state_json() {
  local repo="$1" milestones="$2"
  mkdir -p "$repo/specs"
  jq -n --argjson m "$milestones" '{roadmap_milestones: $m}' >"$repo/specs/state.json"
}

# -----------------------------------------------------------------------
# (1) next with no document argument exits 2 (usage_error).
# -----------------------------------------------------------------------
repo="$(make_repo)"
run_ss "$repo" next
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "next with no document argument exits 2 (usage_error)"
else
  common_test_fail "next with no document argument" "expected exit 2, got ${LAST_CODE}: ${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (2) next returns the first non-closed milestone with no merged slice, in array order; also
# covers (7) a milestone with no slice in the document reports declared=no, since sliceA is the
# only declared id here and milestone m0 (declared=no) sorts before it in array order.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$doc" >"$repo/candidate.json"
write_state_json "$repo" '[
  {"id": "m0", "progress": {"status": "open"}},
  {"id": "sliceA", "progress": {"status": "open"}},
  {"id": "sliceB", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "NEXT m0 declared=no state=-" ]; then
  common_test_pass "next returns the first non-closed milestone in array order, declared=no when no matching slice exists"
else
  common_test_fail "next array-order / declared=no" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (3) a closed milestone is skipped.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$doc" >"$repo/candidate.json"
write_state_json "$repo" '[
  {"id": "m0", "progress": {"status": "closed"}},
  {"id": "sliceA", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "NEXT sliceA declared=yes state=proposed" ]; then
  common_test_pass "a closed milestone is skipped by next"
else
  common_test_fail "closed milestone skipped" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (4) a milestone whose matching slice is merged is skipped and the next one returned.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = [] | .slices[0].state = "merged"')"
printf '%s' "$doc" >"$repo/candidate.json"
write_state_json "$repo" '[
  {"id": "sliceA", "progress": {"status": "open"}},
  {"id": "sliceB", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "NEXT sliceB declared=yes state=proposed" ]; then
  common_test_pass "a milestone whose matching slice is merged is skipped; the next one is returned"
else
  common_test_fail "merged milestone skipped" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (5) reordering roadmap_milestones changes next's answer with no other input changed -- the
# record's own VERIFY BY clause.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$doc" >"$repo/candidate.json"
write_state_json "$repo" '[
  {"id": "sliceA", "progress": {"status": "open"}},
  {"id": "sliceB", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
first_answer="$LAST_OUT"
write_state_json "$repo" '[
  {"id": "sliceB", "progress": {"status": "open"}},
  {"id": "sliceA", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
second_answer="$LAST_OUT"
if [ "$first_answer" = "NEXT sliceA declared=yes state=proposed" ] \
  && [ "$second_answer" = "NEXT sliceB declared=yes state=proposed" ]; then
  common_test_pass "reordering roadmap_milestones changes next's answer with no other input changed"
else
  common_test_fail "reordering changes next's answer" "first=${first_answer} second=${second_answer}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (6) exhaustion (every milestone closed or covered) prints nothing and exits 0.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = [] | .slices[0].state = "merged" | .slices[1].state = "merged"')"
printf '%s' "$doc" >"$repo/candidate.json"
write_state_json "$repo" '[
  {"id": "sliceA", "progress": {"status": "open"}},
  {"id": "sliceB", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ -z "$LAST_OUT" ]; then
  common_test_pass "exhaustion (every milestone closed or covered) prints nothing and exits 0"
else
  common_test_fail "exhaustion prints nothing" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# missing specs/state.json, and an absent/empty roadmap_milestones, both print nothing and
# exit 0 (same D5 convention as exhaustion above).
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ -z "$LAST_OUT" ]; then
  common_test_pass "a missing specs/state.json prints nothing and exits 0"
else
  common_test_fail "missing specs/state.json" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
write_state_json "$repo" '[]'
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ -z "$LAST_OUT" ]; then
  common_test_pass "an empty roadmap_milestones array prints nothing and exits 0"
else
  common_test_fail "empty roadmap_milestones" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (8) a slice with a request_url but state: "open" is NOT treated as covered (D4).
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = [] | .slices[0].state = "open" | .slices[0].request_url = "https://example.invalid/pr/1"')"
printf '%s' "$doc" >"$repo/candidate.json"
write_state_json "$repo" '[
  {"id": "sliceA", "progress": {"status": "open"}},
  {"id": "sliceB", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "NEXT sliceA declared=yes state=open" ]; then
  common_test_pass "a slice with a request_url but state=open is NOT treated as covered"
else
  common_test_fail "request_url without merged state is not covered" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (9) a next run writes nothing durable: the candidate document and specs/state.json are
# byte-identical before and after, and no new file appears in the repo.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '.slices[1].depends_on = []')"
printf '%s' "$doc" >"$repo/candidate.json"
write_state_json "$repo" '[
  {"id": "sliceA", "progress": {"status": "open"}},
  {"id": "sliceB", "progress": {"status": "open"}}
]'
doc_before="$(cat "$repo/candidate.json")"
state_before="$(cat "$repo/specs/state.json")"
snapshot_repo "$repo"
run_ss "$repo" next candidate.json
doc_after="$(cat "$repo/candidate.json")"
state_after="$(cat "$repo/specs/state.json")"
if [ "$doc_before" = "$doc_after" ] && [ "$state_before" = "$state_after" ]; then
  common_test_pass "a next run writes nothing durable: candidate document and specs/state.json unchanged"
else
  common_test_fail "next writes nothing durable" "doc changed=$([ "$doc_before" = "$doc_after" ] && echo no || echo yes); state changed=$([ "$state_before" = "$state_after" ] && echo no || echo yes)"
fi
assert_untouched "$repo" "a next run leaves HEAD, the shared index, and the working tree unchanged"
rm -rf "$repo"

# -----------------------------------------------------------------------
# (10) series-order fallback: a wholly content-keyed document (no slice id anywhere in the
# document matches any open milestone id) is driven by the document's own array order instead
# of every milestone reporting declared=no.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '
  .slices[1].depends_on = []
  | .slices[0].id = "feature-foo" | .slices[0].state = "merged"
  | .slices[1].id = "feature-bar" | .slices[1].state = "proposed"
')"
printf '%s' "$doc" >"$repo/candidate.json"
write_state_json "$repo" '[
  {"id": "M1", "progress": {"status": "open"}},
  {"id": "M2", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "NEXT feature-bar declared=yes state=proposed" ]; then
  common_test_pass "series-order fallback: a wholly content-keyed document is driven by the document's array order"
else
  common_test_fail "series-order fallback" "exit=${LAST_CODE} out=${LAST_OUT}"
fi

# -----------------------------------------------------------------------
# (11) the fallback's answer comes from the document's own array order, not milestone order:
# reordering roadmap_milestones changes nothing for the same content-keyed document.
# -----------------------------------------------------------------------
write_state_json "$repo" '[
  {"id": "M2", "progress": {"status": "open"}},
  {"id": "M1", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "NEXT feature-bar declared=yes state=proposed" ]; then
  common_test_pass "series-order fallback answer is unchanged by reordering roadmap_milestones (selection comes from document order)"
else
  common_test_fail "series-order fallback reorder-invariance" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (12) series-order fallback, every slice merged: no output, exit 0 -- the fallback's own
# exhaustion case.
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '
  .slices[1].depends_on = []
  | .slices[0].id = "feature-foo" | .slices[0].state = "merged"
  | .slices[1].id = "feature-bar" | .slices[1].state = "merged"
')"
printf '%s' "$doc" >"$repo/candidate.json"
write_state_json "$repo" '[
  {"id": "M1", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ -z "$LAST_OUT" ]; then
  common_test_pass "series-order fallback: every slice merged prints nothing and exits 0"
else
  common_test_fail "series-order fallback exhaustion" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (13) mixed document (one slice id equals an open milestone id, one content-keyed): the
# milestone walk still runs end-to-end and still reports declared=no for the milestone with no
# matching slice -- the fallback must never engage merely because SOME milestone lacks a
# matching slice (the rejected per-milestone reading is pinned out by this case).
# -----------------------------------------------------------------------
repo="$(make_repo)"
doc="$(base_doc | jq '
  .slices[1].depends_on = []
  | .slices[0].id = "M1"
  | .slices[1].id = "feature-bar"
')"
printf '%s' "$doc" >"$repo/candidate.json"
write_state_json "$repo" '[
  {"id": "M0", "progress": {"status": "open"}},
  {"id": "M1", "progress": {"status": "open"}}
]'
run_ss "$repo" next candidate.json
if [ "$LAST_CODE" -eq 0 ] && [ "$LAST_OUT" = "NEXT M0 declared=no state=-" ]; then
  common_test_pass "mixed document: the milestone walk still runs end-to-end and reports declared=no, pinning the rejected per-milestone fallback reading out"
else
  common_test_fail "mixed document declared=no" "exit=${LAST_CODE} out=${LAST_OUT}"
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
forge_create_lines="$(grep -nE 'gh pr create|glab mr create' "$CMD" || true)"
bad_create_lines="$(printf '%s\n' "$forge_create_lines" | grep -vE -- '--body-file |\$\(cat ' || true)"
if [ -n "$forge_create_lines" ] && [ -z "$bad_create_lines" ]; then
  common_test_pass "static check: commands/slice.md's forge create lines (gh pr create / glab mr create) all reference the body path via --body-file or \$(cat ...)"
else
  common_test_fail "static check: a forge create line is missing a body-path reference, or no forge create line was found" "forge_create_lines=[${forge_create_lines}] bad=[${bad_create_lines}]"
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
# Static assertions over commands/slice.md: the fifth "create prep task" STEP 4 arm, its
# response-handling routing to STEP 4b, STEP 4b itself, the three new allowed-tools grants it
# needs, a re-assertion that Agent/Skill are still absent after those grants landed, the
# single-AskUserQuestion-object pin for STEP 4 (Phase 2's own hypothesis), and the dead-trigger
# guard over trigger (A)'s reachable-refusal-set definition.
# =====================================================================

# 1. The new arm's option label appears inside STEP 4's AskUserQuestion options array.
create_prep_label_hit="$(grep -n '"label": "create prep task"' "$CMD" || true)"
if [ -n "$create_prep_label_hit" ]; then
  common_test_pass "static check: commands/slice.md's STEP 4 options array carries the 'create prep task' label"
else
  common_test_fail "static check: 'create prep task' label not found in commands/slice.md" "$create_prep_label_hit"
fi

# 2. The response-handling list carries a bullet for it that routes to STEP 4b -- matched as a
#    single-line CONTINUE clause, never merely "STEP 4b appears somewhere nearby", so a bullet
#    that continues to the wrong step but still mentions STEP 4b in trailing prose is caught.
create_prep_continue_line="$(grep -nE -- '\*\*"create prep task"\*\*: \*\*IMMEDIATELY CONTINUE\*\* to STEP 4b\b' "$CMD" || true)"
if [ -n "$create_prep_continue_line" ]; then
  common_test_pass "static check: the 'create prep task' response-handling bullet's own CONTINUE clause routes to STEP 4b"
else
  common_test_fail "static check: 'create prep task' response-handling bullet missing, or its CONTINUE clause does not name STEP 4b" "$create_prep_continue_line"
fi

# 3. A ### STEP 4b heading exists and names state-write.sh, --allocate-into, and --audit-verdict.
step4b_heading_line="$(grep -n '^### STEP 4b:' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$step4b_heading_line" ]; then
  next_heading_line="$(awk -v start="$step4b_heading_line" 'NR > start && /^### /{print NR; exit}' "$CMD")"
  if [ -z "$next_heading_line" ]; then
    next_heading_line="$(wc -l < "$CMD" | tr -d ' ')"
  else
    next_heading_line=$((next_heading_line - 1))
  fi
  step4b_body="$(sed -n "${step4b_heading_line},${next_heading_line}p" "$CMD")"
  if printf '%s' "$step4b_body" | grep -q 'state-write.sh' \
    && printf '%s' "$step4b_body" | grep -q -- '--allocate-into' \
    && printf '%s' "$step4b_body" | grep -q -- '--audit-verdict'; then
    common_test_pass "static check: STEP 4b exists and names state-write.sh, --allocate-into, and --audit-verdict"
  else
    common_test_fail "static check: STEP 4b body missing one of state-write.sh / --allocate-into / --audit-verdict" "$step4b_body"
  fi
else
  common_test_fail "static check: no ### STEP 4b heading found in commands/slice.md" "$step4b_heading_line"
fi

# 4. The allowed-tools line now contains state-write.sh, manage-topics.sh, and
#    audit-task-proposals.sh.
if printf '%s' "$allowed_tools_line" | grep -q 'state-write.sh' \
  && printf '%s' "$allowed_tools_line" | grep -q 'manage-topics.sh' \
  && printf '%s' "$allowed_tools_line" | grep -q 'audit-task-proposals.sh'; then
  common_test_pass "static check: allowed-tools line grants state-write.sh, manage-topics.sh, and audit-task-proposals.sh"
else
  common_test_fail "static check: allowed-tools line missing one of the three new grants" "$allowed_tools_line"
fi

# 5. Re-assert, after the three new grants above, that Agent/Skill are still absent (do not
#    replace the earlier check above -- this is a second, independent assertion of the same
#    property, written fresh so a regression introduced by this phase's own grants is caught by
#    name here too).
if [ -n "$allowed_tools_line" ] \
  && ! printf '%s' "$allowed_tools_line" | grep -qE '\bAgent\b' \
  && ! printf '%s' "$allowed_tools_line" | grep -qE '\bSkill\b'; then
  common_test_pass "static check (re-asserted after the three new grants): allowed-tools line still names neither Agent nor Skill"
else
  common_test_fail "static check (re-asserted): allowed-tools line regressed to include Agent or Skill" "$allowed_tools_line"
fi

# 6. STEP 4 still contains exactly one AskUserQuestion call (Phase 2's own hypothesis, now
#    pinned as a test rather than left as a one-time check).
step4_start_line="$(grep -n '^### STEP 4: ' "$CMD" | head -1 | cut -d: -f1 || true)"
step4_end_line="$(grep -n '^### STEP 4b:' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$step4_start_line" ] && [ -n "$step4_end_line" ]; then
  step4_body="$(sed -n "${step4_start_line},$((step4_end_line - 1))p" "$CMD")"
  step4_ask_count="$(printf '%s\n' "$step4_body" | grep -c 'Ask via `AskUserQuestion`:')"
  if [ "$step4_ask_count" -eq 1 ]; then
    common_test_pass "static check: STEP 4 still contains exactly one AskUserQuestion call"
  else
    common_test_fail "static check: STEP 4 AskUserQuestion call count is not 1" "count=${step4_ask_count}"
  fi
else
  common_test_fail "static check: could not locate STEP 4 / STEP 4b heading bounds" "start=[${step4_start_line}] end=[${step4_end_line}]"
fi

# 7. Trigger (A)'s definition names exactly the two refusals a narrowed fresh draft can still
#    reach -- depends_on_cycle and unclaimed_deletion_or_rename -- and names none of
#    path_unassigned, path_in_two_slices or glob_empty as reachable: `narrow` produced the
#    candidate, so a trigger keyed on any of those three would be dead (the dead-trigger guard).
trigger_a_reachable_line="$(grep -n 'reachable refusal set here is exactly' "$CMD" || true)"
if [ -n "$trigger_a_reachable_line" ]; then
  trigger_a_window_start="$(printf '%s' "$trigger_a_reachable_line" | head -1 | cut -d: -f1)"
  trigger_a_window="$(sed -n "${trigger_a_window_start},$((trigger_a_window_start + 2))p" "$CMD")"
  if printf '%s' "$trigger_a_window" | grep -q 'depends_on_cycle' \
    && printf '%s' "$trigger_a_window" | grep -q 'unclaimed_deletion_or_rename' \
    && ! printf '%s' "$trigger_a_window" | grep -q 'path_in_two_slices' \
    && ! printf '%s' "$trigger_a_window" | grep -q 'glob_empty' \
    && ! printf '%s' "$trigger_a_window" | grep -q 'path_unassigned'; then
    common_test_pass "static check: trigger (A)'s reachable-set definition names depends_on_cycle and unclaimed_deletion_or_rename, and names none of path_unassigned, path_in_two_slices or glob_empty as reachable (dead-trigger guard)"
  else
    common_test_fail "static check: trigger (A)'s reachable-set definition is missing expected codes, or wrongly names a code narrow makes unreachable" "$trigger_a_window"
  fi
else
  common_test_fail "static check: could not locate trigger (A)'s reachable-set definition in commands/slice.md" "$trigger_a_reachable_line"
fi

# 7b. Both drafting branches route through the one `narrow` call, and no sentence of the
#     command prescribes removing a file_scope entry as the remedy for a drafting refusal.
#     The second half is a line-level scan: any line pairing a removal verb with file_scope
#     must also carry "never", "no " or "not" -- i.e. every such line is a prohibition.
narrow_call_hits="$(grep -c -F 'slice-series.sh narrow' "$CMD" || true)"
goal_branch_narrow="$(sed -n '/^\*\*When `slice_grain == "goal"`\*\*/,/^\*\*The diff is a defect detector/p' "$CMD" | grep -c -F 'slice-series.sh narrow' || true)"
milestone_branch_narrow="$(sed -n '/^\*\*When `slice_grain == "milestone"`\*\*/,/^\*\*When the included milestones cannot be partitioned/p' "$CMD" | grep -c -F 'bash .claude/scripts/slice-series.sh narrow' || true)"
removal_remedy_hits="$(grep -nE 'file_scope' "$CMD" | grep -iE '\b(remov|delet|drop)[a-z]*\b' | grep -viE '\b(never|no|not|neither)\b' || true)"
if [ "${narrow_call_hits:-0}" -ge 2 ] && [ "${goal_branch_narrow:-0}" -ge 1 ] && [ "${milestone_branch_narrow:-0}" -eq 1 ] \
  && grep -qF 'ever grounds for removing a `file_scope` entry' "$CMD" \
  && [ -z "$removal_remedy_hits" ]; then
  common_test_pass "static check: both drafting branches route through slice-series.sh narrow, and no line prescribes removing a file_scope entry as a refusal remedy"
else
  common_test_fail "static check: narrow routing / no-removal remedy" "narrow_calls=${narrow_call_hits} goal=${goal_branch_narrow} milestone=${milestone_branch_narrow} removal_lines=[${removal_remedy_hits}]"
fi

# =====================================================================
# Static assertions over commands/slice.md: STEP 2.5, the review-and-revise pass inserted on
# the STEP 2 -> STEP 3 edge. Pins the insertion point, the skip arm, the apply arm and its
# recompute-after-fix ordering (never STEP 4), the division-never-precedes-review guard, the
# single-AskUserQuestion-object pin for this new step, --skip-review parsing, the two new
# allowed-tools grants, a third independent re-assertion that Agent/Skill are still absent, and
# the STEP 4b boundary sentence.
# =====================================================================

# 1. A ^### STEP 2.5: heading exists, strictly between ^### STEP 2: and ^### STEP 3: (the
#    insertion-point pin).
step2_heading_line="$(grep -n '^### STEP 2: ' "$CMD" | head -1 | cut -d: -f1 || true)"
step2_5_heading_line="$(grep -n '^### STEP 2\.5: ' "$CMD" | head -1 | cut -d: -f1 || true)"
step3_heading_line="$(grep -n '^### STEP 3: ' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$step2_heading_line" ] && [ -n "$step2_5_heading_line" ] && [ -n "$step3_heading_line" ] \
  && [ "$step2_heading_line" -lt "$step2_5_heading_line" ] \
  && [ "$step2_5_heading_line" -lt "$step3_heading_line" ]; then
  common_test_pass "static check: commands/slice.md's STEP 2.5 heading sits strictly between the STEP 2 and STEP 3 headings"
else
  common_test_fail "static check: STEP 2.5 heading missing, or not strictly between STEP 2 and STEP 3" "step2=[${step2_heading_line}] step2_5=[${step2_5_heading_line}] step3=[${step3_heading_line}]"
fi

# STEP 2.5's own body, bounded by its heading and the next heading (STEP 3), for the
# per-property assertions below.
if [ -n "$step2_5_heading_line" ] && [ -n "$step3_heading_line" ]; then
  step2_5_body="$(sed -n "${step2_5_heading_line},$((step3_heading_line - 1))p" "$CMD")"
else
  step2_5_body=""
fi

# 2. STEP 2.5's AskUserQuestion options array carries the skip arm label and an apply-arm label.
if printf '%s' "$step2_5_body" | grep -q '{"label": "skip"' \
  && printf '%s' "$step2_5_body" | grep -q '{"label": "apply all"'; then
  common_test_pass "static check: STEP 2.5's options array carries the skip arm label and an apply-arm label"
else
  common_test_fail "static check: STEP 2.5's options array is missing the skip arm label or an apply-arm label" "$step2_5_body"
fi

# 3. The skip arm's response-handling bullet is a single-line CONTINUE clause naming STEP 3,
#    and the bullet applies nothing (matched as a CONTINUE clause, never as "STEP 3 appears
#    nearby").
if printf '%s' "$step2_5_body" | grep -qE -- '\*\*"skip"\*\*: apply nothing, write nothing, \*\*IMMEDIATELY CONTINUE\*\* to STEP 3\.'; then
  common_test_pass "static check: STEP 2.5's skip-arm bullet applies nothing and its own CONTINUE clause names STEP 3"
else
  common_test_fail "static check: STEP 2.5's skip-arm bullet is missing, or its CONTINUE clause does not name STEP 3" "$step2_5_body"
fi

# 4. The apply arm's response-handling bullet names git-commit-scoped.sh, and its own block
#    names STEP 3 but never STEP 4 (the recompute-after-fix ordering pin).
apply_bullet_start="$(printf '%s\n' "$step2_5_body" | grep -n -- '\*\*"apply all" / "apply some"\*\*:' | head -1 | cut -d: -f1 || true)"
skip_bullet_start="$(printf '%s\n' "$step2_5_body" | grep -n -- '\*\*"skip"\*\*:' | head -1 | cut -d: -f1 || true)"
if [ -n "$apply_bullet_start" ] && [ -n "$skip_bullet_start" ]; then
  apply_bullet_block="$(printf '%s\n' "$step2_5_body" | sed -n "${apply_bullet_start},$((skip_bullet_start - 1))p")"
  # Native bash substring tests, not a piped grep, on the "git-commit-scoped.sh" branch
  # specifically: a piped `grep` on a line that also names that script trips the
  # scoped-commit boundary lint's piped-invocation rule, even though this is a content
  # assertion over captured text, never an actual script invocation.
  if [[ "$apply_bullet_block" == *'git-commit-scoped.sh'* ]] \
    && printf '%s' "$apply_bullet_block" | grep -qE -- '\*\*IMMEDIATELY CONTINUE\*\* to STEP 3\b' \
    && ! printf '%s' "$apply_bullet_block" | grep -q 'STEP 4'; then
    common_test_pass "static check: STEP 2.5's apply-arm bullet names git-commit-scoped.sh and continues to STEP 3, never STEP 4"
  else
    common_test_fail "static check: STEP 2.5's apply-arm bullet is missing git-commit-scoped.sh, its own CONTINUE to STEP 3, or wrongly names STEP 4" "$apply_bullet_block"
  fi
else
  common_test_fail "static check: could not locate STEP 2.5's apply-arm or skip-arm bullet bounds" "apply_start=[${apply_bullet_start}] skip_start=[${skip_bullet_start}]"
fi

# 5. No slice-series.sh check invocation line appears above STEP 2.5's heading line (the
#    division-never-precedes-review guard).
if [ -n "$step2_5_heading_line" ]; then
  pre_step2_5_check_hits="$(sed -n "1,$((step2_5_heading_line - 1))p" "$CMD" | grep -n 'slice-series.sh check' || true)"
  if [ -z "$pre_step2_5_check_hits" ]; then
    common_test_pass "static check: no slice-series.sh check invocation appears above STEP 2.5's heading (division never precedes review)"
  else
    common_test_fail "static check: a slice-series.sh check invocation appears above STEP 2.5's heading" "$pre_step2_5_check_hits"
  fi
else
  common_test_fail "static check: could not locate STEP 2.5's heading line" "$step2_5_heading_line"
fi

# 6. STEP 2.5 contains exactly one AskUserQuestion call.
step2_5_ask_count="$(printf '%s\n' "$step2_5_body" | grep -c 'Ask via `AskUserQuestion`:')"
if [ "$step2_5_ask_count" -eq 1 ]; then
  common_test_pass "static check: STEP 2.5 contains exactly one AskUserQuestion call"
else
  common_test_fail "static check: STEP 2.5's AskUserQuestion call count is not 1" "count=${step2_5_ask_count}"
fi

# 7. --skip-review appears in the argument-hint frontmatter line and in the argument-parsing
#    paragraph.
argument_hint_line="$(grep -n '^argument-hint:' "$CMD" || true)"
arg_parsing_paragraph="$(grep -n -- '--skip-review.*invocation; strip that token too' "$CMD" || true)"
if printf '%s' "$argument_hint_line" | grep -q -- '--skip-review' \
  && [ -n "$arg_parsing_paragraph" ]; then
  common_test_pass "static check: --skip-review is named in the argument-hint line and parsed in the argument-parsing paragraph"
else
  common_test_fail "static check: --skip-review missing from the argument-hint line or the argument-parsing paragraph" "argument_hint=[${argument_hint_line}] arg_parsing=[${arg_parsing_paragraph}]"
fi

# 8. The allowed-tools line now grants Edit and git-commit-scoped.sh. Native bash substring
#    test on the "git-commit-scoped.sh" half, not a piped grep -- see the Phase 4 note on
#    assertion 4 above for why.
if printf '%s' "$allowed_tools_line" | grep -qE '(^|, )Edit(,|$)' \
  && [[ "$allowed_tools_line" == *'git-commit-scoped.sh'* ]]; then
  common_test_pass "static check: allowed-tools line grants Edit and git-commit-scoped.sh"
else
  common_test_fail "static check: allowed-tools line missing Edit or git-commit-scoped.sh" "$allowed_tools_line"
fi

# 9. Re-assert, after STEP 2.5's two new grants above, that Agent/Skill are still absent -- a
#    THIRD independent assertion of the same property (the two existing assertions above stay
#    exactly as they are; this one is written fresh for this phase's own grants, per that
#    comment's own stated intent).
if [ -n "$allowed_tools_line" ] \
  && ! printf '%s' "$allowed_tools_line" | grep -qE '\bAgent\b' \
  && ! printf '%s' "$allowed_tools_line" | grep -qE '\bSkill\b'; then
  common_test_pass "static check (third independent re-assertion, after STEP 2.5's own grants): allowed-tools line still names neither Agent nor Skill"
else
  common_test_fail "static check (third re-assertion): allowed-tools line regressed to include Agent or Skill" "$allowed_tools_line"
fi

# 10. The STEP 4b boundary sentence exists and names both STEP 2.5 and STEP 4b.
boundary_anchor_line="$(grep -n 'neither is folded into the other\.' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$boundary_anchor_line" ]; then
  boundary_window="$(sed -n "$((boundary_anchor_line - 3)),${boundary_anchor_line}p" "$CMD")"
  if printf '%s' "$boundary_window" | grep -q 'STEP 2\.5' \
    && printf '%s' "$boundary_window" | grep -q 'STEP 4b'; then
    common_test_pass "static check: the STEP 4b boundary sentence exists and names both STEP 2.5 and STEP 4b"
  else
    common_test_fail "static check: the STEP 4b boundary sentence does not name both STEP 2.5 and STEP 4b" "$boundary_window"
  fi
else
  common_test_fail "static check: the STEP 4b boundary sentence anchor not found" "$boundary_anchor_line"
fi

# =====================================================================
# Static assertions over commands/slice.md: the milestone/goal admission gate is scoped to the
# fresh-cut path only. STEP 1's two refuse branches (goal grain, milestone grain) now RECORD a
# shared admission_verdict instead of STOPping immediately; the STOP itself moves into STEP 2,
# downstream of item 1's in-flight-series detection, binding only a fresh-target path (the
# unconditional "continue" arm is never gated). Pins: the old STEP-1-local STOP text is gone
# from both grains, the new gate-STOP site sits strictly above the "If continue" arm (so a
# continue choice is never reached through it), the Otherwise branch's own deferred STOP text is
# present, and the member-report/route-table content STEP 1 used to print is still there
# (proving the STOP was relocated, not deleted along with its surrounding report).
# =====================================================================

step1_heading_line="$(grep -n '^### STEP 1: ' "$CMD" | head -1 | cut -d: -f1 || true)"
if_continue_line="$(grep -n '^\*\*If "continue \.\.\." was chosen\*\*:' "$CMD" | head -1 | cut -d: -f1 || true)"
otherwise_line="$(grep -n '^\*\*Otherwise\*\*:' "$CMD" | head -1 | cut -d: -f1 || true)"

# STEP 1's own body, bounded by its heading and the next heading (STEP 2), for the per-grain
# assertions below.
if [ -n "$step1_heading_line" ] && [ -n "$step2_heading_line" ]; then
  step1_body="$(sed -n "${step1_heading_line},$((step2_heading_line - 1))p" "$CMD")"
else
  step1_body=""
fi

# 11. Neither grain's refuse branch inside STEP 1 still carries the old, STEP-1-local STOP text
#     ("no continuation to STEP 2.") -- bounded to STEP 1's own body so this does not false-match
#     STEP 2's own new deferred-STOP text (checked separately below, assertion 13), which starts
#     with the same literal prefix one character further ("... STEP 2.5.").
no_continuation_hits="$(printf '%s\n' "$step1_body" | grep -c 'no continuation to STEP 2\.' || true)"
if [ "${no_continuation_hits:-0}" -eq 0 ]; then
  common_test_pass "static check: STEP 1's refuse branches no longer carry the 'no continuation to STEP 2' STOP text (both grains)"
else
  common_test_fail "static check: STEP 1 still carries the old 'no continuation to STEP 2' STOP text" "hits=${no_continuation_hits}"
fi

# 12. Both grains set the SAME shared admission_verdict="refuse" mechanism on refusal -- one
#     mechanism, not two independent ones (the goal/milestone symmetry this phase pins).
refuse_verdict_hits="$(printf '%s\n' "$step1_body" | grep -c 'admission_verdict="refuse"' || true)"
if [ "${refuse_verdict_hits:-0}" -eq 2 ]; then
  common_test_pass "static check: STEP 1 sets admission_verdict=\"refuse\" exactly twice (once per grain, one shared mechanism)"
else
  common_test_fail "static check: STEP 1's admission_verdict=\"refuse\" count is not exactly 2" "hits=${refuse_verdict_hits}"
fi

# 13. The new gate-STOP site sits strictly ABOVE (a smaller line number than) the "If continue"
#     arm -- so a continue choice is reached without ever passing through the deferred STOP.
gate_stop_site_line="$(grep -n 'Immediately after this detection' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$gate_stop_site_line" ] && [ -n "$if_continue_line" ] \
  && [ "$gate_stop_site_line" -lt "$if_continue_line" ]; then
  common_test_pass "static check: the new gate-STOP site (post item-1 detection) sits strictly above the 'If continue' arm's line number"
else
  common_test_fail "static check: the new gate-STOP site is not strictly above the 'If continue' arm" "gate_stop_site=[${gate_stop_site_line}] if_continue=[${if_continue_line}]"
fi

# 14. The Otherwise branch (reached only on a fresh-target choice) carries its own deferred STOP,
#     bounded to the region from STEP 2's "**Otherwise**:" line to the STEP 2.5 heading.
if [ -n "$otherwise_line" ] && [ -n "$step2_5_heading_line" ] \
  && [ "$otherwise_line" -lt "$step2_5_heading_line" ]; then
  otherwise_body="$(sed -n "${otherwise_line},$((step2_5_heading_line - 1))p" "$CMD")"
  if printf '%s' "$otherwise_body" | grep -q 'admission_verdict == "refuse"' \
    && printf '%s' "$otherwise_body" | grep -qE -- '\*\*STOP\*\*'; then
    common_test_pass "static check: the Otherwise branch carries the deferred admission STOP, bounded to the STEP 2 -> STEP 2.5 edge"
  else
    common_test_fail "static check: the Otherwise branch is missing the deferred admission STOP" "$otherwise_body"
  fi
else
  common_test_fail "static check: could not bound the Otherwise branch against the STEP 2.5 heading" "otherwise=[${otherwise_line}] step2_5=[${step2_5_heading_line}]"
fi

# 15. STEP 1's milestone-grain member report and clause route lines are still present -- a cheap
#     guard against deleting the report rather than relocating its STOP.
if printf '%s\n' "$step1_body" | grep -q 'milestone_maturity_member_report' \
  && printf '%s\n' "$step1_body" | grep -q 'member_partial_or_blocked' \
  && printf '%s\n' "$step1_body" | grep -q 'route: decompose the obstructing member with /spawn before'; then
  common_test_pass "static check: STEP 1 still prints the milestone member report and clause route lines (content relocated, never deleted)"
else
  common_test_fail "static check: STEP 1 is missing the milestone member report or a clause route line" "$step1_body"
fi

# =====================================================================
# Static assertions over commands/slice.md: the plan-sourced admission carve-out. The Otherwise
# branch's `admission_verdict == "refuse"` bind, assertion 14 above already pinned, is now
# itself conditional: a goal-grain refusal stays unconditional (D-B), but a milestone-grain
# refusal first runs a guarded plan lookup with four outcomes, carving past the refusal exactly
# when one matching, check-passing plan document exists. Pins: lookup-before-STOP ordering,
# the non-silence obligation (SCOPE item 6), the goal-grain regression guard (D-B), the
# check-passing/check-failing conjunction (never a plan's mere existence), STEP 4's pointer back
# rather than a second copy of the match rule, the unchanged milestone-derived refusal (SCOPE
# item 3, extending assertion 15's single-route-line check to all four), and a schema-level
# behavioral proof that `check` itself independently accepts and refuses a plan document, with
# no new slice-series.sh code.
# =====================================================================

milestone_guard_line="$(grep -n -F 'now conditional on a plan lookup' "$CMD" | head -1 | cut -d: -f1 || true)"
lookup_line="$(grep -n -F 'List `<plan_dir>/*.json` and' "$CMD" | head -1 | cut -d: -f1 || true)"
zero_match_stop_line="$(grep -n -F '**Zero matches**: print `$admission_message` and **STOP**' "$CMD" | head -1 | cut -d: -f1 || true)"

# 16. The guarded plan-lookup (milestone grain) sits inside the Otherwise-to-STEP-2.5 region,
#     strictly above the zero-match outcome's own STOP -- the STOP is no longer unconditionally
#     reachable; it is reached only once the lookup has run.
if [ -n "$otherwise_line" ] && [ -n "$milestone_guard_line" ] && [ -n "$lookup_line" ] \
  && [ -n "$zero_match_stop_line" ] && [ -n "$step2_5_heading_line" ] \
  && [ "$otherwise_line" -lt "$milestone_guard_line" ] \
  && [ "$milestone_guard_line" -lt "$lookup_line" ] \
  && [ "$lookup_line" -lt "$zero_match_stop_line" ] \
  && [ "$zero_match_stop_line" -lt "$step2_5_heading_line" ]; then
  common_test_pass "static check: the milestone-grain carve-out's plan lookup sits inside the Otherwise-to-STEP-2.5 region, strictly above its own zero-match STOP"
else
  common_test_fail "static check: the carve-out's plan lookup is not correctly ordered inside the Otherwise region" "otherwise=[${otherwise_line}] guard=[${milestone_guard_line}] lookup=[${lookup_line}] stop=[${zero_match_stop_line}] step2_5=[${step2_5_heading_line}]"
fi

# The milestone-grain guard's own body, bounded by its own opening line and STEP 2.5's heading,
# for the per-property assertions below.
if [ -n "$milestone_guard_line" ] && [ -n "$step2_5_heading_line" ] \
  && [ "$milestone_guard_line" -lt "$step2_5_heading_line" ]; then
  milestone_guard_body="$(sed -n "${milestone_guard_line},$((step2_5_heading_line - 1))p" "$CMD")"
else
  milestone_guard_body=""
fi

# 17. Carve-out presence (SCOPE item 6's non-silence obligation): both the printed
#     admission_message and a line naming the plan path being cut instead are named.
if printf '%s' "$milestone_guard_body" | grep -qF '$admission_message' \
  && printf '%s' "$milestone_guard_body" | grep -qF 'carve-out: cutting'; then
  common_test_pass "static check: the carve-out names both the refusal admission_message and the plan path being cut instead"
else
  common_test_fail "static check: the carve-out is missing admission_message or the 'cutting <path>' line" "$milestone_guard_body"
fi

# 18. Goal-grain guard (D-B's regression guard): the new gate's guard text names
#     slice_grain == "milestone" explicitly, the goal branch is guarded by slice_grain == "goal",
#     and D-B's own stated reason is present.
if grep -qF 'slice_grain == "milestone"' "$CMD" \
  && grep -qF 'slice_grain == "goal"' "$CMD" \
  && grep -qF 'A plan-sourced carve-out is never' "$CMD"; then
  common_test_pass "static check: the new gate's guard text names slice_grain == \"milestone\" explicitly (D-B regression guard)"
else
  common_test_fail "static check: the new gate's guard text is missing the slice_grain conjunction or D-B's stated reason" ""
fi

# 19. Conditionality: the matched-plan outcome is split on check passing vs. failing -- the
#     carve-out cannot be read as turning on a plan's mere existence.
if printf '%s' "$milestone_guard_body" | grep -qF 'Exactly one match, `check` passes' \
  && printf '%s' "$milestone_guard_body" | grep -qF 'Exactly one match, `check` fails'; then
  common_test_pass "static check: the carve-out's single-match outcome is conditioned on check passing, with a separate check-fails outcome"
else
  common_test_fail "static check: the carve-out's single-match outcome does not condition on check passing/failing separately" "$milestone_guard_body"
fi

# 20. STEP 4's own plan-lookup paragraph points back to the Otherwise branch's guard instead of
#     restating the match rule a second time (the single-source-of-truth mitigation).
step4_lookup_heading_line="$(grep -n '^### STEP 4: ' "$CMD" | head -1 | cut -d: -f1 || true)"
step4b_lookup_heading_line="$(grep -n '^### STEP 4b:' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$step4_lookup_heading_line" ] && [ -n "$step4b_lookup_heading_line" ]; then
  step4_lookup_body="$(sed -n "${step4_lookup_heading_line},$((step4b_lookup_heading_line - 1))p" "$CMD")"
  if printf '%s' "$step4_lookup_body" | grep -qF 'the same lookup was already performed there' \
    && printf '%s' "$step4_lookup_body" | grep -qF "STEP 2's **Otherwise** branch above"; then
    common_test_pass "static check: STEP 4's plan-lookup paragraph points back to STEP 2's Otherwise branch rather than restating the match rule"
  else
    common_test_fail "static check: STEP 4's plan-lookup paragraph does not point back to the Otherwise branch" "$step4_lookup_body"
  fi
else
  common_test_fail "static check: could not bound STEP 4's own body against STEP 4b's heading" "step4=[${step4_lookup_heading_line}] step4b=[${step4b_lookup_heading_line}]"
fi

# 21. Regression (SCOPE item 3): all four milestone-grain clause route lines are still present
#     and textually unchanged (assertion 15 above checked only one of the four), and the
#     no-matching-plan path still carries a STOP -- the milestone-derived refusal is unchanged.
if printf '%s\n' "$step1_body" | grep -qF 'route: decompose the obstructing member with /spawn before' \
  && printf '%s\n' "$step1_body" | grep -qF "route: continue that member's own lifecycle (research, plan, or" \
  && printf '%s\n' "$step1_body" | grep -qF 'route: use /roadmap to dispatch or' \
  && printf '%s\n' "$step1_body" | grep -qF 'route: this names a data error in the state layer; resolve the' \
  && [ -n "$zero_match_stop_line" ]; then
  common_test_pass "static check: all four milestone-grain clause route lines are unchanged, and the no-matching-plan path still STOPs"
else
  common_test_fail "static check: a milestone-grain clause route line is missing or changed, or the no-matching-plan STOP is gone" "zero_match_stop=[${zero_match_stop_line}]"
fi

# 22. Schema-level behavioral assertion (SCOPE item 2's second required fact): slice-series.sh
#     check itself independently accepts a well-formed plan document and refuses a broken one,
#     using the existing base_doc/install_durable_doc fixture style -- no new slice-series.sh
#     code is introduced or needed by the carve-out.
repo="$(make_repo)"
doc="$(base_doc)"
printf '%s' "$doc" >"$repo/candidate.json"
run_ss "$repo" check candidate.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q '^OK$'; then
  common_test_pass "schema-level: a well-formed plan document (base_doc) is check-accepted -- the carve-out's 'check passes' fact is independently testable"
else
  common_test_fail "schema-level: base_doc unexpectedly refused by check" "exit=${LAST_CODE} out=${LAST_OUT}"
fi
rm -rf "$repo"

repo="$(make_repo)"
doc="$(base_doc | jq 'del(.slices[1])')" # drop sliceB; its paths become unassigned -- a broken plan
run_ss_stdin "$repo" "$doc" check
assert_refusal "schema-level: a broken plan document refuses check (path_unassigned, exit 23) -- the carve-out's 'check fails' fact is independently testable, with no new slice-series.sh refusal code" 23 path_unassigned
rm -rf "$repo"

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
# Static assertions: the D8 refusal (STEP 5 item 1) names the blocking slice's request_url and
# the abandon-refuses consequence; the D9 paths-immutability-plus-reconciliation subsection
# exists in slice.md's "re-derive, never rebase" section.
# =====================================================================
if grep -qF 'request_url' "$CMD" \
  && grep -qF "abandon\` (STEP 6)" "$CMD" \
  && grep -qF 'close the request on the forge by hand first' "$CMD"; then
  common_test_pass "static check: STEP 5 item 1's D8 refusal names request_url and the abandon-refuses consequence"
else
  common_test_fail "static check: STEP 5 item 1's refusal text missing expected content" ""
fi

if grep -qF 'Decision D9' "$CMD" \
  && grep -qF "abandon\`'s read-only forge reconciliation" "$CMD" \
  && grep -qF 'locked_slice_paths' "$CMD" \
  && grep -qF 'may be dropped by a re-cut' "$CMD"; then
  common_test_pass "static check: the D9 paths-immutability and abandon-reconciliation subsection exists in slice.md, including the merged-drop exemption"
else
  common_test_fail "static check: the D9 subsection is missing expected content" ""
fi

# =====================================================================
# Static assertion: STEP 3/STEP 4 state the undeclared-greenness condition explicitly, in this
# repository's phrasing (neither key declared -- the "UNVERIFIABLE" state), rather than that
# surfacing only later as a post-build exit-20 skipped-no-command report.
# =====================================================================
if grep -qF 'greenness  UNVERIFIABLE' "$CMD" \
  && grep -qF 'no verification_scope.closing_gate declared' "$CMD" \
  && grep -qF "this repository's undeclared greenness means" "$CMD"; then
  common_test_pass "static check: STEP 3/STEP 4 carry the undeclared-greenness-verifiability statement"
else
  common_test_fail "static check: the undeclared-greenness statement is missing from STEP 3 and/or STEP 4" ""
fi

# =====================================================================
# Static assertion: STEP 4's proposal carries the per-slice predicted-gate-status report,
# invoking slice-gate-forecast.sh and printing its output as its own labeled block beside the
# table -- never folded into the `generated` bar-counting exemption line.
# =====================================================================
if grep -qF 'slice-gate-forecast.sh forecast' "$CMD" \
  && grep -qF 'predicted-gate-status forecast' "$CMD" \
  && grep -qF ' forecast   a  RED' "$CMD"; then
  common_test_pass "static check: STEP 4's proposal carries the per-slice predicted-gate-status forecast report"
else
  common_test_fail "static check: the per-slice predicted-gate-status forecast report is missing from STEP 4" ""
fi

# =====================================================================
# STEP 4a fixture: a /slice --plan-shaped write followed immediately by the exact commit
# invocation STEP 4a specifies leaves slice_plan_dir clean -- the leak this phase closes. Needs
# its own sandbox (git-commit-scoped.sh serializes through specs/.commit-lock/, so `specs/`
# must exist) and its own resolved git-commit-scoped.sh copy.
# =====================================================================
GCS="$(common_test_resolve_subject "git-commit-scoped.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/git-commit-scoped.sh" \
  "$EXT_ROOT/core/scripts/git-commit-scoped.sh")" || exit 2
common_test_declare_subject "$GCS"

step4a_repo="$(mktemp -d -p "$WORKDIR")"
git init -q -b main "$step4a_repo"
git -C "$step4a_repo" config user.email "test@example.com"
git -C "$step4a_repo" config user.name "Test Suite"
mkdir -p "$step4a_repo/specs"
echo '{}' >"$step4a_repo/specs/state.json"
git -C "$step4a_repo" add specs/state.json >/dev/null 2>&1
git -C "$step4a_repo" commit -q -m base >/dev/null 2>&1

# Deployed-shape install, same convention as install_scripts above: git-commit-scoped.sh (like
# every script in this family) resolves its own PROJECT_ROOT as "${SCRIPT_DIR}/../..", correct
# ONLY when run from a deployed .claude/scripts/ tree. Invoking the resolved $GCS path directly
# against step4a_repo would instead resolve PROJECT_ROOT to THIS suite's own real repository.
mkdir -p "$step4a_repo/.claude/scripts/lib"
cp -r "$LIBDIR/." "$step4a_repo/.claude/scripts/lib/"
cp "$GUARD" "$step4a_repo/.claude/scripts/deploy-root-guard.sh"
cp "$GCS" "$step4a_repo/.claude/scripts/git-commit-scoped.sh"
# check-staged-citations.sh: git-commit-scoped.sh's own V15 step fails LOUD (exit 11) when this
# sibling script is missing next to it -- it must be installed alongside GCS, not just GCS's own
# lib/ dependencies, since it lives one level up from lib/ in the same scripts/ directory.
cp "$(dirname "$GCS")/check-staged-citations.sh" "$step4a_repo/.claude/scripts/check-staged-citations.sh"
chmod +x "$step4a_repo"/.claude/scripts/*.sh

series_id="step4afix"
plan_dir="$step4a_repo/.slice-plans"
mkdir -p "$plan_dir"
echo '{"slices":[]}' >"$plan_dir/${series_id}.json"

( cd "$step4a_repo" && bash .claude/scripts/git-commit-scoped.sh \
    --message "slice: write plan ${series_id}" \
    --session "sess_slice_${series_id}" \
    -- ".slice-plans/${series_id}.json" ) >/dev/null 2>&1
step4a_status="$(git -C "$step4a_repo" status --porcelain -- "$plan_dir" 2>/dev/null)"
if [ -z "$step4a_status" ]; then
  common_test_pass "STEP 4a fixture: a write-then-commit of a plan file via git-commit-scoped.sh leaves slice_plan_dir clean"
else
  common_test_fail "STEP 4a fixture: slice_plan_dir not clean after the commit" "$step4a_status"
fi
rm -rf "$step4a_repo"

if grep -qF 'next:  review the plan, or edit it and re-run' "$CMD" \
  && ! grep -qF 'next:  commit and review the plan' "$CMD"; then
  common_test_pass "static check: STEP 4a's printed next-step line no longer instructs a commit"
else
  common_test_fail "static check: STEP 4a's next-step line still instructs a commit, or the rewritten line is missing" ""
fi

# =====================================================================
# The append path: an existing series gains exactly one slice and nothing already in it
# changes. Entered from commands/slice.md's STEP 4c, reached from STEP 5's Decision D8 site and
# from STEP 6's undeclared-ready-milestone bullet. Fixture convention follows the D9 section
# above: base_doc/doc_with_remote for the document shape, install_durable_doc for the canonical
# durable path ss_check_locked_slice_paths reads from.
# =====================================================================

# append_slice <doc-json> <id> <paths-json> <depends-json> -- the jq add STEP 4c performs: one
# slice object appended to an existing document's own bytes, every other byte carried through
# unchanged. Never a re-draft over the durable path (ss_check_locked_slice_paths compares only
# paths and old_path_claims, so a re-draft resetting state and dropping request_url passes).
append_slice() {
  local doc="$1" id="$2" paths="$3" deps="$4"
  printf '%s' "$doc" | jq \
    --arg id "$id" --argjson paths "$paths" --argjson deps "$deps" \
    '.slices += [{"id": $id, "title": $id, "paths": $paths, "depends_on": $deps, "over_bar_reason": "", "state": "proposed"}]'
}

# install_open_sliceA <repo> -- builds sliceA from a one-slice document, then marks it open with
# a recorded request_url and installs the result at the durable path. Echoes the resulting
# durable document. The in-review slice every append case below stacks on.
install_open_sliceA() {
  local repo="$1" extra_notland="${2:-sliceB/*}"
  local doc
  doc="$(doc_with_remote | jq --arg nl "$extra_notland" 'del(.slices[1]) | .not_landing += [$nl]')"
  printf '%s' "$doc" >"$repo/candidate.json"
  ( cd "$repo" && bash .claude/scripts/slice-series.sh build candidate.json ) >/dev/null 2>&1
  jq '.slices |= map(if .id == "sliceA" then .state = "open" | .request_url = "https://forge.example/pr/9" else . end)' \
    "$repo/candidate.json" >"$repo/candidate.json.tmp"
  mv "$repo/candidate.json.tmp" "$repo/candidate.json"
  install_durable_doc "$repo" "$(cat "$repo/candidate.json")"
  cat "$repo/candidate.json"
}

# -----------------------------------------------------------------------
# (a) Append happy path: the durable document plus exactly one slice passes check, build --only
# stacks the new slice on the open slice's own commit, and the open slice's FULL record -- not
# merely its paths -- is byte-identical before and after.
# -----------------------------------------------------------------------
repo="$(make_repo)"
durable="$(install_open_sliceA "$repo")"
locked_before="$(printf '%s' "$durable" | jq -cS '.slices[] | select(.id == "sliceA")')"
locked_commit="$(printf '%s' "$durable" | jq -r '.slices[] | select(.id == "sliceA") | .commit')"
append="$(append_slice "$(printf '%s' "$durable" | jq '.not_landing -= ["sliceB/*"]')" sliceB '["sliceB/*"]' '["sliceA"]')"
printf '%s' "$append" >"$repo/candidate_append.json"
run_ss "$repo" check candidate_append.json
append_check_code="$LAST_CODE"
run_ss "$repo" build --only sliceB candidate_append.json
new_commit="$(doc_field "$repo/candidate_append.json" sliceB commit)"
new_parent="$(git -C "$repo" rev-parse "${new_commit}^" 2>/dev/null || true)"
locked_after="$(jq -cS '.slices[] | select(.id == "sliceA")' "$repo/candidate_append.json")"
if [ "$append_check_code" -eq 0 ] \
  && [ "$LAST_CODE" -eq 0 ] \
  && printf '%s' "$LAST_OUT" | grep -qF "base_commit=${locked_commit} base_slice=sliceA" \
  && [ -n "$new_commit" ] \
  && [ "$new_parent" = "$locked_commit" ] \
  && [ "$locked_after" = "$locked_before" ]; then
  common_test_pass "append (a): the durable document plus one slice passes check, stacks on the open slice's commit, and leaves that slice's full record byte-identical"
else
  common_test_fail "append (a): happy path" "check=${append_check_code} build=${LAST_CODE} locked_commit=${locked_commit} new_commit=${new_commit} new_parent=${new_parent} before=${locked_before} after=${locked_after} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (b) A draft that ALSO changes a locked slice's declared paths still refuses 29 -- asserted at
# the append call shape (one slice added on top), not merely inherited from the D9 cases above.
# -----------------------------------------------------------------------
repo="$(make_repo)"
durable="$(install_open_sliceA "$repo")"
append="$(append_slice "$(printf '%s' "$durable" | jq '.not_landing -= ["sliceB/*"] | .slices[0].paths = ["sliceA/f1.txt"]')" sliceB '["sliceB/*", "sliceA/f2.txt"]' '["sliceA"]')"
printf '%s' "$append" >"$repo/candidate_append.json"
run_ss "$repo" check candidate_append.json
assert_refusal "append (b): an append draft that also changes a locked slice's paths refuses locked_slice_paths (29)" 29 locked_slice_paths
rm -rf "$repo"

# -----------------------------------------------------------------------
# (c) A draft dropping the locked `open` id while adding a new slice still refuses 29.
# -----------------------------------------------------------------------
repo="$(make_repo)"
durable="$(install_open_sliceA "$repo")"
append="$(printf '%s' "$durable" | jq '.not_landing -= ["sliceB/*"] | .not_landing += ["sliceA/*"] | del(.slices[0]) | .slices += [{"id": "sliceB", "title": "B", "paths": ["sliceB/*"], "depends_on": [], "over_bar_reason": "", "state": "proposed"}]')"
printf '%s' "$append" >"$repo/candidate_append.json"
run_ss "$repo" check candidate_append.json
assert_refusal "append (c): an append draft dropping the locked open slice's id refuses locked_slice_paths (29)" 29 locked_slice_paths
rm -rf "$repo"

# -----------------------------------------------------------------------
# (d) Drift: a locked slice whose own paths moved since its build is reported through
# own_path_drift/rebuild_due, and build --only <new-id> leaves both its commit and its ref
# untouched -- appending never rebuilds a slice already under review.
# -----------------------------------------------------------------------
repo="$(make_repo)"
durable="$(install_open_sliceA "$repo")"
locked_commit="$(printf '%s' "$durable" | jq -r '.slices[] | select(.id == "sliceA") | .commit')"
locked_ref="$(printf '%s' "$durable" | jq -r '.slices[] | select(.id == "sliceA") | .ref')"
locked_ref_sha_before="$(git -C "$repo" rev-parse "$locked_ref" 2>/dev/null || true)"
( cd "$repo" && git checkout -q "$BRANCH_WORK" \
  && echo drifted >>sliceA/f1.txt && git add sliceA/f1.txt >/dev/null 2>&1 \
  && git commit -q -m "drift a path sliceA claims (append drift fixture)" >/dev/null 2>&1 \
  && git checkout -q "$BRANCH_TARGET" )
append="$(append_slice "$(printf '%s' "$durable" | jq '.not_landing -= ["sliceB/*"]')" sliceB '["sliceB/*"]' '["sliceA"]')"
printf '%s' "$append" >"$repo/candidate_append.json"
run_ss "$repo" status candidate_append.json
drift="$(status_field "$LAST_OUT" sliceA own_path_drift)"
rebuild_due="$(status_field "$LAST_OUT" sliceA rebuild_due)"
run_ss "$repo" build --only sliceB candidate_append.json
locked_commit_after="$(doc_field "$repo/candidate_append.json" sliceA commit)"
locked_ref_sha_after="$(git -C "$repo" rev-parse "$locked_ref" 2>/dev/null || true)"
if [ "$drift" = "yes" ] \
  && [ "$rebuild_due" = "yes" ] \
  && [ "$LAST_CODE" -eq 0 ] \
  && [ "$locked_commit_after" = "$locked_commit" ] \
  && [ -n "$locked_ref_sha_before" ] \
  && [ "$locked_ref_sha_after" = "$locked_ref_sha_before" ]; then
  common_test_pass "append (d): a drifted locked slice is reported own_path_drift=yes rebuild_due=yes and build --only leaves its commit and ref untouched"
else
  common_test_fail "append (d): drift" "drift=${drift} rebuild_due=${rebuild_due} build=${LAST_CODE} commit_before=${locked_commit} commit_after=${locked_commit_after} ref_before=${locked_ref_sha_before} ref_after=${locked_ref_sha_after} out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# (e) Overlap refuses 24: a new slice claiming a path a DIRECTORY-SHAPED locked entry already
# covers is path_in_two_slices, which is why STEP 4c's subtraction must mirror
# _ss_path_matches_glob's trailing-slash normalization rather than compare strings.
# -----------------------------------------------------------------------
repo="$(make_repo)"
repo_doc="$(doc_with_remote | jq 'del(.slices[1]) | .slices[0].paths = ["sliceA/"] | .not_landing += ["sliceB/*"]')"
printf '%s' "$repo_doc" >"$repo/candidate.json"
( cd "$repo" && bash .claude/scripts/slice-series.sh build candidate.json ) >/dev/null 2>&1
jq '.slices |= map(if .id == "sliceA" then .state = "open" | .request_url = "https://forge.example/pr/9" else . end)' \
  "$repo/candidate.json" >"$repo/candidate.json.tmp"
mv "$repo/candidate.json.tmp" "$repo/candidate.json"
install_durable_doc "$repo" "$(cat "$repo/candidate.json")"
append="$(append_slice "$(jq '.not_landing -= ["sliceB/*"]' "$repo/candidate.json")" sliceB '["sliceB/*", "sliceA/f2.txt"]' '["sliceA"]')"
printf '%s' "$append" >"$repo/candidate_append.json"
run_ss "$repo" check candidate_append.json
assert_refusal "append (e): a new slice claiming a path a directory-shaped locked entry already covers refuses path_in_two_slices (24)" 24 path_in_two_slices
rm -rf "$repo"

# -----------------------------------------------------------------------
# (f) Full overlap: when the subtraction leaves nothing, the SCRIPT still passes check with
# files=0 lines=0 and build --only still writes an empty commit whose tree equals its parent's.
# That is exactly why Decision D-1 places the stop in the command file rather than widening a
# script refusal: the script-level behaviour here is pinned, not changed.
# -----------------------------------------------------------------------
repo="$(make_repo)"
repo_doc="$(doc_with_remote | jq 'del(.slices[1]) | .slices[0].paths = ["sliceA/", "sliceB/"]')"
printf '%s' "$repo_doc" >"$repo/candidate.json"
( cd "$repo" && bash .claude/scripts/slice-series.sh build candidate.json ) >/dev/null 2>&1
jq '.slices |= map(if .id == "sliceA" then .state = "open" | .request_url = "https://forge.example/pr/9" else . end)' \
  "$repo/candidate.json" >"$repo/candidate.json.tmp"
mv "$repo/candidate.json.tmp" "$repo/candidate.json"
install_durable_doc "$repo" "$(cat "$repo/candidate.json")"
locked_commit="$(doc_field "$repo/candidate.json" sliceA commit)"
append="$(append_slice "$(cat "$repo/candidate.json")" sliceC '[]' '["sliceA"]')"
printf '%s' "$append" >"$repo/candidate_append.json"
run_ss "$repo" check candidate_append.json
overlap_check_code="$LAST_CODE"
overlap_check_out="$LAST_OUT"
run_ss "$repo" build --only sliceC candidate_append.json
empty_commit="$(doc_field "$repo/candidate_append.json" sliceC commit)"
empty_tree="$(git -C "$repo" rev-parse "${empty_commit}^{tree}" 2>/dev/null || true)"
parent_tree="$(git -C "$repo" rev-parse "${empty_commit}^^{tree}" 2>/dev/null || true)"
if [ "$overlap_check_code" -eq 0 ] \
  && printf '%s' "$overlap_check_out" | grep -qE 'SLICE sliceC files=0 lines=0' \
  && [ "$LAST_CODE" -eq 0 ] \
  && [ -n "$empty_commit" ] \
  && [ -n "$empty_tree" ] \
  && [ "$empty_tree" = "$parent_tree" ]; then
  common_test_pass "append (f): a fully-overlapped new slice subtracts to zero paths -- check still passes files=0 lines=0 and build --only still writes an empty commit, so the stop belongs in the command file (Decision D-1)"
else
  common_test_fail "append (f): full overlap" "check=${overlap_check_code} build=${LAST_CODE} locked_commit=${locked_commit} empty_commit=${empty_commit} empty_tree=${empty_tree} parent_tree=${parent_tree} check_out=${overlap_check_out} build_out=${LAST_OUT}"
fi
rm -rf "$repo"

# -----------------------------------------------------------------------
# Static assertions over commands/slice.md: the append arm's own shape, in the same
# grep-over-$CMD style every other static check in this file uses.
# -----------------------------------------------------------------------
if grep -qF '### STEP 4c: The append arm' "$CMD" \
  && grep -qF 'bash .claude/scripts/slice-series.sh build --only <new-id>' "$CMD" \
  && grep -qF 'Never draft a milestone-derived document and write it over the durable path' "$CMD"; then
  common_test_pass "static check: STEP 4c exists, names build --only explicitly, and forbids a re-draft over the durable path"
else
  common_test_fail "static check: STEP 4c's append arm is missing, or does not name build --only / the durable-path prohibition" ""
fi

if grep -qF 'The diagnosis is printed on' "$CMD" \
  && grep -qF '**Append branch**' "$CMD" \
  && grep -qF '**Refusal branch**' "$CMD"; then
  common_test_pass "static check: STEP 5's Decision D8 site branches into append vs refusal and keeps the locked-slice diagnosis on both branches"
else
  common_test_fail "static check: STEP 5's D8 site does not carry the append/refusal branch, or drops the diagnosis from one branch" ""
fi

append_bullet_line="$(grep -n -F 'A milestone that is ready and not yet declared in this series' "$CMD" | head -1 | cut -d: -f1 || true)"
eligible_bullet_line="$(grep -n -F 'A selection over slices eligible to open' "$CMD" | head -1 | cut -d: -f1 || true)"
step6_heading_line="$(grep -n '^### STEP 6: ' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$append_bullet_line" ] && [ -n "$eligible_bullet_line" ] && [ -n "$step6_heading_line" ] \
  && [ "$append_bullet_line" -gt "$step6_heading_line" ] \
  && [ "$append_bullet_line" -lt "$eligible_bullet_line" ]; then
  common_test_pass "static check: STEP 6's undeclared-ready-milestone bullet is first in the what-is-due list"
else
  common_test_fail "static check: STEP 6's append bullet is absent or not first" "append=${append_bullet_line} eligible=${eligible_bullet_line} step6=${step6_heading_line}"
fi

next_invocations="$(grep -c -F 'bash .claude/scripts/slice-series.sh next' "$CMD" || true)"
if [ "$next_invocations" = "1" ]; then
  common_test_pass "static check: commands/slice.md still carries exactly one slice-series.sh next invocation (the append path adds none)"
else
  common_test_fail "static check: slice-series.sh next invocation count changed" "count=${next_invocations}"
fi

if grep -qF '**On an append proposal**' "$CMD" \
  && grep -qF 'kept by slice <id>' "$CMD" \
  && grep -qF -- '--force-with-lease' "$CMD"; then
  common_test_pass "static check: STEP 4's shared-path disclosure names each shared path's keeping slice and the force-with-lease consequence, before approval"
else
  common_test_fail "static check: STEP 4's shared-path disclosure block is missing or incomplete" ""
fi

if grep -qF '**Full-overlap stop.**' "$CMD" \
  && grep -qF 'nothing to append' "$CMD"; then
  common_test_pass "static check: STEP 4c carries the full-overlap pre-approval stop (Decision D-1)"
else
  common_test_fail "static check: STEP 4c's full-overlap stop is missing" ""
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

# (vii) static: STEP 4d (the repair arm) exists, is reached only from the repair branch, and
# names the --force-with-lease push grant and the no-new-consent-surface statement -- no literal
# remote or branch name anywhere in the new text.
step4d_heading_line="$(grep -n '^### STEP 4d: ' "$CMD" | head -1 | cut -d: -f1 || true)"
step5_heading_line="$(grep -n '^### STEP 5: ' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$step4d_heading_line" ] && [ -n "$step5_heading_line" ] && [ "$step4d_heading_line" -lt "$step5_heading_line" ] \
  && grep -qF 'reached only from STEP 5 item 1' "$CMD" \
  && grep -qF -- '--force-with-lease' "$CMD" \
  && grep -qF 'never a new consent' "$CMD"; then
  common_test_pass "866 (vii): static check: STEP 4d (the repair arm) exists, is gated on the repair branch, and names the force-with-lease grant"
else
  common_test_fail "866 (vii): static check: STEP 4d is missing or incomplete" "step4d=${step4d_heading_line} step5=${step5_heading_line}"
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
# 880 -- commands/slice.md's commit-cut drafting path: selecting a milestone's completion
# commit when path-grain partitioning fails, carrying the unfinished-milestone disclosure into
# the approval prompt, and the cost-line boundary statement. Static assertions only -- this is
# prose documentation for the user-invoked command, not code this suite drives end to end.
# =====================================================================

cut_commit_branch_heading="$(grep -n 'When the included milestones cannot be partitioned by path (commit-cut' "$CMD" | head -1 || true)"
if [ -n "$cut_commit_branch_heading" ] \
  && grep -qF "to that milestone's own completion commit" "$CMD" \
  && grep -qF 'mixed_series_cut_commit' "$CMD"; then
  common_test_pass "880: commands/slice.md names a commit-cut drafting branch that sets cut_commit and names the mixed_series_cut_commit refusal"
else
  common_test_fail "880: commit-cut drafting branch static check" "heading=[${cut_commit_branch_heading}]"
fi

unfinished_block_line="$(grep -n 'unfinished_milestone=<id> members_not_terminal' "$CMD" | head -1 | cut -d: -f1 || true)"
approve_question_line="$(grep -n 'approve / adjust bar / revise' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$unfinished_block_line" ] && [ -n "$approve_question_line" ] && [ "$unfinished_block_line" -gt "$approve_question_line" ] \
  && grep -qF 'ss_print_unfinished_milestone_notes' "$CMD" \
  && grep -qF 'zeros-shown-as-zero row' "$CMD"; then
  common_test_pass "880: the unfinished-milestone disclosure is printed below the proposal table (above the NEXT approve prompt it introduces), named back to ss_print_unfinished_milestone_notes"
else
  common_test_fail "880: unfinished-milestone disclosure static check" "unfinished_line=${unfinished_block_line} approve_line=${approve_question_line}"
fi

if grep -qF "boundary is the named commit's own tree, not a" "$CMD" \
  && grep -qF 'subtraction over `paths`' "$CMD"; then
  common_test_pass "880: the cost line carries the commit-cut boundary statement (named commit's tree, not a path declaration)"
else
  common_test_fail "880: cost-line boundary statement static check" ""
fi

# No literal branch or remote name in any text this phase added (the new section uses only
# <target>/\${work_ref}/<id>/<commit> placeholders, consistent with the rest of the file).
cut_commit_section_literal_hits="$(sed -n '/When the included milestones cannot be partitioned by path (commit-cut/,/^\*\*When `slice_grain == "goal"`\*\*/p' "$CMD" \
  | grep -nE "\b(${BRANCH_TARGET}|${BRANCH_WORK}|${REMOTE_NAME})\b" || true)"
if [ -z "$cut_commit_section_literal_hits" ]; then
  common_test_pass "880: no literal branch or remote name appears in the new commit-cut drafting section"
else
  common_test_fail "880: literal name found in new commit-cut drafting section" "$cut_commit_section_literal_hits"
fi

# Re-asserted, SCOPED to this phase's own new text (never the whole file: STEP 7 legitimately
# carries gh/glab forge-write invocations elsewhere in commands/slice.md, "the only place a
# forge call appears" by that step's own title) -- the new commit-cut drafting section and the
# new cost-line/unfinished-milestone disclosure text introduce no forge-write or bare-force
# invocation of their own.
cut_commit_additions="$(sed -n '/When the included milestones cannot be partitioned by path (commit-cut/,/^\*\*When `slice_grain == "goal"`\*\*/p' "$CMD"; \
  sed -n '/When the draft carries at least one commit-cut slice/,/run the per-slice/p' "$CMD")"
cmd_forbidden_hits="$(printf '%s\n' "$cut_commit_additions" | grep -nE '\bgit[[:space:]]+push\b|\bgh[[:space:]]+(pr[[:space:]]+(create|close|edit|merge|review|comment)|api)\b|\bglab[[:space:]]+mr[[:space:]]+(create|close|edit|update|merge|approve)\b' || true)"
cmd_bare_force_hits="$(printf '%s\n' "$cut_commit_additions" | grep -nE -- '--force($|[^-])' | grep -v -- '--force-with-lease' || true)"
if [ -z "$cmd_forbidden_hits" ] && [ -z "$cmd_bare_force_hits" ]; then
  common_test_pass "880: the new commit-cut drafting/disclosure text introduces no forge-write or bare-force invocation of its own"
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
lm_mutex_line="$(grep -n 'Refused: --pr and --stack are mutually exclusive' "$CMD" | head -1 | cut -d: -f1 || true)"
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

if [ -n "$lm_step1_line" ] && [ -n "$lm_step2_line" ]; then
  lm_step1_body="$(sed -n "${lm_step1_line},$((lm_step2_line - 1))p" "$CMD")"
  lm_get_hit="$(printf '%s\n' "$lm_step1_body" | grep -c 'slice-series.sh landing-mode get' || true)"
  lm_set_hit="$(printf '%s\n' "$lm_step1_body" | grep -c 'slice-series.sh landing-mode set' || true)"
  lm_printed_hit="$(printf '%s\n' "$lm_step1_body" | grep -cE '^landing[[:space:]]' || true)"
  if [ "$lm_get_hit" -ge 1 ] && [ "$lm_set_hit" -ge 1 ] && [ "$lm_printed_hit" -ge 1 ]; then
    common_test_pass "static check: STEP 1's body contains the landing-mode get call, the landing-mode set record write, and the printed landing line"
  else
    common_test_fail "static check: STEP 1 landing-mode wiring" "get_hit=${lm_get_hit} set_hit=${lm_set_hit} printed_hit=${lm_printed_hit}"
  fi
else
  common_test_fail "static check: STEP 1 landing-mode wiring" "could not locate STEP 1/STEP 2 headings in ${CMD}"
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
  lm_closed_hit="$(printf '%s\n' "$lm_stack_fence_body" | grep -cF 'push <remote> <target-branch>' || true)"
  lm_local_only_hit="$(printf '%s\n' "$lm_stack_fence_body" | grep -cF '(local only, not pushed)' || true)"
  if [ "$lm_refspec_hit" -eq 0 ] && [ "$lm_closed_hit" -eq 1 ] && [ "$lm_local_only_hit" -ge 1 ]; then
    common_test_pass "static check: STEP 5's --stack branch prints exactly ONE closed-grammar target push line, no colon refspec, and marks each slice local-only"
  else
    common_test_fail "static check: STEP 5 stack push line" "refspec_hit=${lm_refspec_hit} closed_target_hit=${lm_closed_hit} local_only_hit=${lm_local_only_hit}"
  fi
  # The undecorated-invocation warning accompanies that push line (Phase 1's belt-and-braces:
  # the guard's own redirection filter makes a decorated line harmless on a current deploy, but
  # the exclusion is checked before any grant lookup, so an older deployed hook still refuses it
  # with a message that names refspec count rather than the decoration).
  if printf '%s\n' "$lm_step5_body" | grep -qF 'with nothing appended' \
    && printf '%s\n' "$lm_step5_body" | grep -qF 'SECOND REFSPEC'; then
    common_test_pass "static check: STEP 5's --stack push line carries the run-it-undecorated warning"
  else
    common_test_fail "static check: STEP 5 undecorated warning" "$lm_step5_body"
  fi
else
  common_test_fail "static check: STEP 5 stack push line" "could not locate STEP 5/STEP 6 headings in ${CMD}"
fi

if [ -n "$lm_step6_line" ] && [ -n "$lm_step7_line" ]; then
  lm_step6_body="$(sed -n "${lm_step6_line},$((lm_step7_line - 1))p" "$CMD")"
  lm_squash_bullet_start="$(printf '%s\n' "$lm_step6_body" | grep -n 'The stack-mode landing push' | head -1 | cut -d: -f1 || true)"
  lm_squash_bullet_end="$(printf '%s\n' "$lm_step6_body" | grep -n 'The reviewer candidate pool' | head -1 | cut -d: -f1 || true)"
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
    && grep -qF 'slice-series.sh merge-up specs/.orchestration/slices/<series_id>.json' "$CMD"; then
    common_test_pass "static check: STEP 6's once-per-series merge-up bullet sits strictly above the stack-mode landing push bullet and names the merge-up invocation"
  else
    common_test_fail "static check: STEP 6 merge-up bullet placement" "step6=[${lm_step6_line}] mergeup=[${lm_mergeup_abs}] stackpush=[${lm_stackpush_abs}] step7=[${lm_step7_line}]"
  fi
fi

# STEP 5's --stack branch builds the WHOLE series (no --only selector) -- the one-slice-per-
# invocation shape this mode exists to replace.
if [ -n "$lm_step5_line" ] && [ -n "$lm_step6_line" ]; then
  lm_step5_body2="$(sed -n "${lm_step5_line},$((lm_step6_line - 1))p" "$CMD")"
  if printf '%s\n' "$lm_step5_body2" | grep -qF 'build the WHOLE SERIES in this one invocation' \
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
if [ -n "$step1_start_line" ] && [ -n "$step2_start_line" ]; then
  step1_body="$(sed -n "${step1_start_line},$((step2_start_line - 1))p" "$CMD")"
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
# Static assertions over commands/slice.md: ALL READY, NOT NEXT. One invocation evaluates every
# open milestone candidate and drafts every ready one; a refusing candidate is reported with its
# clause and blocks nothing. Plus: --plan can bootstrap past a refusing admission, the drafter
# emits the trailing-slash directory form, and STEP 6 can build a declared-but-unbuilt slice.
# =====================================================================

ar_step1_line="$(grep -n '^### STEP 1: ' "$CMD" | head -1 | cut -d: -f1 || true)"
ar_step2_line="$(grep -n '^### STEP 2: ' "$CMD" | head -1 | cut -d: -f1 || true)"
ar_step4_line="$(grep -n '^### STEP 4: ' "$CMD" | head -1 | cut -d: -f1 || true)"
ar_step4b_line="$(grep -n '^### STEP 4b:' "$CMD" | head -1 | cut -d: -f1 || true)"
ar_step6_line="$(grep -n '^### STEP 6:' "$CMD" | head -1 | cut -d: -f1 || true)"
ar_step7_line="$(grep -n '^### STEP 7:' "$CMD" | head -1 | cut -d: -f1 || true)"

# 1. STEP 1's admission block resolves the PLURAL candidate set, and no longer resolves the
#    singular one -- the "resolves one candidate, the wrong one" defect.
if [ -n "$ar_step1_line" ] && [ -n "$ar_step2_line" ]; then
  ar_step1_body="$(sed -n "${ar_step1_line},$((ar_step2_line - 1))p" "$CMD")"
  ar_plural_hits="$(printf '%s\n' "$ar_step1_body" | grep -c 'milestone_maturity_candidates "\$state_file"' || true)"
  ar_singular_hits="$(printf '%s\n' "$ar_step1_body" | grep -c 'candidate="\$(milestone_maturity_candidate ' || true)"
  if [ "${ar_plural_hits:-0}" -ge 1 ] && [ "${ar_singular_hits:-0}" -eq 0 ]; then
    common_test_pass "all-ready: STEP 1 resolves the plural candidate set and no longer resolves only the first candidate"
  else
    common_test_fail "all-ready: STEP 1 candidate resolution" "plural_hits=${ar_plural_hits} singular_hits=${ar_singular_hits}"
  fi
  # 2. A refusing candidate explicitly blocks nothing, and the all-refuse branch still sets the
  #    SAME shared admission_verdict mechanism (assertion 12 above pins the count at 2).
  if printf '%s\n' "$ar_step1_body" | grep -qF 'A refusing candidate blocks' \
    && printf '%s\n' "$ar_step1_body" | grep -qF 'ready_ids' \
    && printf '%s\n' "$ar_step1_body" | grep -qF 'slice_target_ids'; then
    common_test_pass "all-ready: STEP 1 states a refusing candidate blocks nothing and records the all-ready array for STEP 4"
  else
    common_test_fail "all-ready: STEP 1 all-ready recording" "$ar_step1_body"
  fi
else
  common_test_fail "all-ready: could not bound STEP 1 against STEP 2" "step1=[${ar_step1_line}] step2=[${ar_step2_line}]"
fi

# 3. STEP 2's zero-match outcome branches on --plan: the bootstrap. The pre-existing STOP text
#    (assertion 16/21 above pin its presence and ordering) is retained, with the --plan
#    continuation and the plain no-plan-written statement added beside it.
ar_zero_line="$(grep -n -F '**Zero matches**: print `$admission_message` and **STOP**' "$CMD" | head -1 | cut -d: -f1 || true)"
if [ -n "$ar_zero_line" ]; then
  ar_zero_body="$(sed -n "${ar_zero_line},$((ar_zero_line + 16))p" "$CMD")"
  if printf '%s\n' "$ar_zero_body" | grep -qF 'unless `--plan` was given' \
    && printf '%s\n' "$ar_zero_body" | grep -qF 'no plan written: re-run with --plan'; then
    common_test_pass "all-ready: STEP 2's zero-match outcome continues under --plan and otherwise says plainly that no plan will be written"
  else
    common_test_fail "all-ready: STEP 2 --plan bootstrap" "$ar_zero_body"
  fi
else
  common_test_fail "all-ready: could not locate STEP 2's zero-match outcome" ""
fi

# 4. STEP 4's drafter includes EVERY ready candidate and no longer stops at the first refusal.
if [ -n "$ar_step4_line" ] && [ -n "$ar_step4b_line" ]; then
  ar_step4_body="$(sed -n "${ar_step4_line},$((ar_step4b_line - 1))p" "$CMD")"
  ar_stop_at_first="$(printf '%s\n' "$ar_step4_body" | grep -c 'stopping at the first `refuse`' || true)"
  if [ "${ar_stop_at_first:-0}" -eq 0 ] \
    && printf '%s\n' "$ar_step4_body" | grep -qF 'Include **every** entry of `slice_target_ids`' \
    && printf '%s\n' "$ar_step4_body" | grep -qF 'blocks nothing'; then
    common_test_pass "all-ready: STEP 4's drafter includes every ready candidate and no longer carries the stop-at-the-first-refusal rule"
  else
    common_test_fail "all-ready: STEP 4 drafter" "stop_at_first_hits=${ar_stop_at_first}"
  fi
  # 5. The narrowing step keeps the trailing-slash directory form, forbids hand-retyping an
  #    entry, and names the dir/* silent drop by its refusal code.
  if printf '%s\n' "$ar_step4_body" | grep -qF 'TRAILING-SLASH directory form' \
    && printf '%s\n' "$ar_step4_body" | grep -qF "Entry forms are \`narrow\`'s output, never retyped" \
    && printf '%s\n' "$ar_step4_body" | grep -qF 'glob_drops_nested_paths'; then
    common_test_pass "all-ready: STEP 4's narrowing step emits the trailing-slash form and names the dir/* silent drop by its refusal code"
  else
    common_test_fail "all-ready: STEP 4 glob emission" "$ar_step4_body"
  fi
else
  common_test_fail "all-ready: could not bound STEP 4 against STEP 4b" "step4=[${ar_step4_line}] step4b=[${ar_step4b_line}]"
fi

# 6. STEP 6 carries a build arm for a declared-but-unbuilt proposed slice, placed strictly above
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

# 7. That arm builds the WHOLE series rather than one slice at a time -- a chain's later slices
#    take their parent from the predecessor's commit built in the same invocation, which
#    `build --only <id>` cannot supply.
if [ -n "$ar_unbuilt_line" ]; then
  ar_unbuilt_body="$(sed -n "${ar_unbuilt_line},$((ar_unbuilt_line + 16))p" "$CMD")"
  if printf '%s\n' "$ar_unbuilt_body" | grep -qF 'over the whole series' \
    && printf '%s\n' "$ar_unbuilt_body" | grep -qF 'not `build --only <id>` per slice'; then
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

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

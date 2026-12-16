#!/usr/bin/env bash
# test-slice-ci-tracker.sh - Fixture-driven regression suite for slice-ci-tracker.sh, the
# repo-agnostic CI tracker for an opened slice request. Covers four static assertions written
# and passing before any behavioural case (read-only/no-push, no-blocking-wait, source-list,
# and repo-agnosticism), every usage/document refusal for both subcommands, a successful
# `record`, and every `check` disposition (`stale`, `green`, `red`, `running`) plus the single
# `unread` fail-open degrade line across its four named triggers (absent CLI, non-zero exit,
# empty output, unparseable output). Every forge-facing case drives a stubbed `gh`/`glab` on
# `PATH` -- no real network call is ever made.
#
# Follows the deployed-shape sandbox convention established by test-slice-series.sh / test-
# slice-greenness.sh (deploy-root-guard.sh's default structural check requires the script's own
# directory to end in /.claude or /.opencode). Roots are resolved via common_test_repo_root /
# common_test_ext_root rather than a fixed-depth parent walk, so this suite runs correctly from
# both the source store and the deployed tree.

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
  echo "ERROR: test-slice-ci-tracker.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || EXT_ROOT="$REPO_ROOT/agent-system/extensions"
SCT="$(common_test_resolve_subject "slice-ci-tracker.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/slice-ci-tracker.sh" \
  "$EXT_ROOT/git/scripts/slice-ci-tracker.sh")" || exit 2
# GUARD and LIBDIR are resolved independently against CORE's own candidates, mirroring test-
# slice-greenness.sh's own rationale: deploy-root-guard.sh and lib/ are core-owned source-store
# files, never git-extension-owned ones, so deriving them as siblings of wherever SCT resolved
# to would break under CORE_TEST_SUBJECT_MODE=source-store (SCT would resolve to git's own
# source-store scripts/ dir, which holds neither).
GUARD="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" \
  "$EXT_ROOT/core/scripts/deploy-root-guard.sh")" || exit 2
LIBDIR="$(dirname "$GUARD")/lib"
common_test_declare_subject "$SCT"
common_test_declare_subject "$GUARD"

PASSED=0
FAILED=0

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 1
fi

common_test_workdir_init

# install_scripts <repo> -- the deployed-shape copies the script under test needs.
install_scripts() {
  local d="$1"
  mkdir -p "$d/.claude/scripts/lib"
  cp -r "$LIBDIR/." "$d/.claude/scripts/lib/"
  cp "$GUARD" "$d/.claude/scripts/deploy-root-guard.sh"
  cp "$SCT" "$d/.claude/scripts/slice-ci-tracker.sh"
  chmod +x "$d"/.claude/scripts/*.sh
}

# make_repo -- a minimal git sandbox with the deployed-shape scripts installed.
make_repo() {
  local d
  if [ -z "${WORKDIR:-}" ] || [ ! -d "${WORKDIR:-}" ]; then
    echo "FATAL: make_repo: WORKDIR unset or not a directory -- refusing to run git" >&2
    exit 1
  fi
  d="$(mktemp -d -p "$WORKDIR")"
  case "$d" in
    /*) : ;;
    *) echo "FATAL: make_repo: scratch dir '$d' is not absolute -- refusing to run git" >&2; exit 1 ;;
  esac
  if [ ! -d "$d" ] || [ -e "$d/.git" ]; then
    echo "FATAL: make_repo: scratch dir '$d' missing or already a repository -- refusing to run git" >&2
    exit 1
  fi
  git init -q -b main "$d"
  git -C "$d" config user.email "test@example.com"
  git -C "$d" config user.name "Test Suite"
  install_scripts "$d"
  echo base >"$d/README.md"
  git -C "$d" add README.md >/dev/null 2>&1
  git -C "$d" commit -q -m base >/dev/null 2>&1
  printf '%s' "$d"
}

run_sct() {
  local repo="$1"
  shift
  LAST_OUT="$(cd "$repo" && bash .claude/scripts/slice-ci-tracker.sh "$@" 2>&1)"
  LAST_CODE=$?
}

run_sct_stdin() {
  local repo="$1" doc="$2"
  shift 2
  LAST_OUT="$(cd "$repo" && printf '%s' "$doc" | bash .claude/scripts/slice-ci-tracker.sh "$@" - 2>&1)"
  LAST_CODE=$?
}

# run_sct_path <repo> <path> -- like run_sct, but with an explicit PATH override (for the
# absent-CLI and stubbed-forge-CLI behavioural cases below).
run_sct_path() {
  local repo="$1" path_override="$2"
  shift 2
  local bash_abs
  bash_abs="$(command -v bash)"
  LAST_OUT="$(cd "$repo" && PATH="$path_override" "$bash_abs" .claude/scripts/slice-ci-tracker.sh "$@" 2>&1)"
  LAST_CODE=$?
}

assert_refusal() {
  local label="$1" expected_code="$2" expected_reason="$3"
  if [ "$LAST_CODE" -eq "$expected_code" ] && printf '%s' "$LAST_OUT" | grep -q "REFUSED: slice-ci-tracker.sh: ${expected_reason}:"; then
    common_test_pass "$label"
  else
    common_test_fail "$label" "expected exit ${expected_code} with reason ${expected_reason}, got exit ${LAST_CODE}: ${LAST_OUT}"
  fi
}

# doc_with_slice <id> <commit> -- the smallest document slice-ci-tracker.sh's hard requirements
# (series_id, a slices array, a declared commit for the named slice) need.
doc_with_slice() {
  local id="$1" commit="$2"
  jq -n --arg id "$id" --arg commit "$commit" '{series_id: "s1", slices: [{id: $id, commit: $commit}]}'
}

# narrow_path_without_forge_tools -- a directory containing symlinks to every external binary
# slice-ci-tracker.sh needs (git, jq, mktemp, date, cat, rm, awk, grep, printf, sed, mkdir, sh)
# but deliberately EXCLUDING gh and glab, so a PATH override consisting solely of this directory
# makes the forge CLI unreachable regardless of whether the host running this suite actually has
# gh/glab installed. Reused verbatim in technique from test-slice-series.sh's own helper of the
# same name.
narrow_path_without_forge_tools() {
  local dir
  dir="$(mktemp -d -p "$WORKDIR")"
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

# =====================================================================
# Static assertions, written and passing before any other case.
# =====================================================================

# Static assertion 1: read-only/no-push/no-forge-write -- reused verbatim from
# test-slice-series.sh's own forbidden-invocation pattern, over this subject's non-comment
# lines (the "NEVER CALLS" header sentence itself is excluded, exactly as that suite excludes
# it from its own subject).
forbidden_hits="$(grep -nE '\bgit[[:space:]]+(push|checkout|switch|rebase)\b|\bgit[[:space:]]+merge([[:space:]]|$)|git-replay|\bgh[[:space:]]+(pr[[:space:]]+(create|close|edit|merge|review|comment)|api)\b|\bglab[[:space:]]+mr[[:space:]]+(create|close|edit|update|merge|approve)\b' "$SCT" | grep -v '^[0-9]*:#' | grep -v "NEVER CALLS" || true)"
if [ -z "$forbidden_hits" ]; then
  common_test_pass "static check: slice-ci-tracker.sh contains no push/checkout/switch/merge/rebase/replay/forge-write invocation"
else
  common_test_fail "static check: forbidden git/forge invocation found" "$forbidden_hits"
fi

# Static assertion 2: no-blocking-wait -- a new pattern set, tuned to this script's own actual
# vocabulary (gh pr checks, gh run view, gh auth status, glab mr view, glab auth status; no
# loop or sleep anywhere). The four flag names below are confirmed live against gh 2.106.0 and
# glab 1.99.0 at this plan's own authoring time.
blocking_hits="$(grep -nE 'gh[[:space:]]+event[[:space:]]+listen|gh[[:space:]]+run[[:space:]]+watch|gh[[:space:]]+pr[[:space:]]+checks.*(--watch|--fail-fast|(^|[[:space:]])-i[[:space:]]|--interval)|glab[[:space:]]+ci[[:space:]]+status|--live' "$SCT" | grep -v '^[0-9]*:#' || true)"
sleep_in_loop_hits="$(awk '
  /while|until/ { depth=1; next }
  depth > 0 && /sleep/ { print NR": "$0 }
  depth > 0 && /done/ { depth=0 }
' "$SCT" || true)"
if [ -z "$blocking_hits" ] && [ -z "$sleep_in_loop_hits" ]; then
  common_test_pass "static check: slice-ci-tracker.sh contains no blocking-wait invocation (gh event listen, gh run watch, gh pr checks --watch/--fail-fast/-i/--interval, glab ci status --live) and no sleep inside a while/until loop"
else
  common_test_fail "static check: found a blocking-wait pattern" "${blocking_hits}${sleep_in_loop_hits}"
fi

# Negative control for static assertion 2: the pattern set must actually fire on an injected
# forbidden token -- a pattern that matches nothing asserts nothing.
injected_tmp="$(mktemp -p "$WORKDIR")"
{
  cat "$SCT"
  echo 'gh pr checks "$url" --watch'
} >"$injected_tmp"
injected_hits="$(grep -nE 'gh[[:space:]]+pr[[:space:]]+checks.*(--watch|--fail-fast|(^|[[:space:]])-i[[:space:]]|--interval)' "$injected_tmp" | grep -v '^[0-9]*:#' || true)"
if [ -n "$injected_hits" ]; then
  common_test_pass "static check: the no-blocking-wait pattern set demonstrably fires on an injected --watch token"
else
  common_test_fail "static check: the no-blocking-wait pattern set failed to fire on an injected --watch token (pattern matches nothing, asserts nothing)" ""
fi
rm -f "$injected_tmp"

# Static assertion 3: sources nothing beyond lib/common.sh and deploy-root-guard.sh, mirroring
# test-slice-series.sh's own other_source_hits check.
other_source_hits="$(grep -nE '^\s*(source|\.)\s+"?\$\{?SCRIPT_DIR\}?/' "$SCT" | grep -v 'lib/common\.sh' | grep -v 'deploy-root-guard\.sh' || true)"
if [ -z "$other_source_hits" ]; then
  common_test_pass "static check: slice-ci-tracker.sh sources nothing beyond lib/common.sh and deploy-root-guard.sh"
else
  common_test_fail "static check: found an unexpected source/invocation" "$other_source_hits"
fi

# Static assertion 4: no hardcoded project-specific command, remote, or branch name --
# mirroring test-slice-series.sh's own repo-agnosticism posture. This script is a standalone,
# repo-agnostic sibling; it has no reason to ever name a specific repository, remote, or branch
# literally.
hardcoded_hits="$(grep -niE '\bneotex\b|\.config/nvim|\bbenjamin\b|\borigin\b|\bmain\b|\bmaster\b' "$SCT" | grep -v '^[0-9]*:#' || true)"
if [ -z "$hardcoded_hits" ]; then
  common_test_pass "static check: slice-ci-tracker.sh names no hardcoded project-specific command, remote, or branch"
else
  common_test_fail "static check: found a hardcoded project-specific token" "$hardcoded_hits"
fi

REPO="$(make_repo)"

# =====================================================================
# Usage refusals
# =====================================================================
run_sct "$REPO"
assert_refusal "no subcommand given -> usage_error (2)" 2 "usage_error"

run_sct "$REPO" bogus
assert_refusal "unknown subcommand -> usage_error (2)" 2 "usage_error"

run_sct "$REPO" record one two three
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "record with too few arguments exits 2 (usage)"
else
  common_test_fail "record with too few arguments exits 2 (usage)" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

run_sct "$REPO" check
if [ "$LAST_CODE" -eq 2 ]; then
  common_test_pass "check with no document argument exits 2 (usage)"
else
  common_test_fail "check with no document argument exits 2 (usage)" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# =====================================================================
# record refusals and the successful path
# =====================================================================
run_sct "$REPO" record /no/such/document.json sliceA https://github.com/o/r/pull/1 deadbeef
assert_refusal "record: unreadable document path -> document_unreadable (11)" 11 "document_unreadable"

echo "not json at all" >"$REPO/bad.json"
run_sct "$REPO" record bad.json sliceA https://github.com/o/r/pull/1 deadbeef
assert_refusal "record: document not a JSON object -> document_invalid (10)" 10 "document_invalid"

run_sct "$REPO" record - sliceA https://github.com/o/r/pull/1 deadbeef
assert_refusal "record: '-' document path refused -> record_requires_path (13)" 13 "record_requires_path"

doc_json="$(doc_with_slice sliceA deadbeef)"
printf '%s' "$doc_json" >"$REPO/doc.json"

run_sct "$REPO" record doc.json sliceZ https://github.com/o/r/pull/1 deadbeef
assert_refusal "record: undeclared slice id -> slice_id_unknown (12)" 12 "slice_id_unknown"

run_sct "$REPO" record doc.json sliceA https://github.com/o/r/pull/1 wrongsha
assert_refusal "record: head sha mismatch -> head_sha_mismatch (14)" 14 "head_sha_mismatch"

run_sct "$REPO" record doc.json sliceA https://github.com/o/r/pull/1 deadbeef
if [ "$LAST_CODE" -eq 0 ]; then
  common_test_pass "record: successful record exits 0"
else
  common_test_fail "record: successful record exits 0" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi
tracker_file="$REPO/specs/.orchestration/slices/s1/ci-tracker/sliceA.json"
if [ -f "$tracker_file" ]; then
  common_test_pass "record: tracker file written at the expected path"
  key_count="$(jq '[.slice_id, .request_url, .head_sha, .recorded_at] | map(select(. != null)) | length' "$tracker_file" 2>/dev/null)"
  if [ "$key_count" = "4" ]; then
    common_test_pass "record: tracker file carries the expected four keys (slice_id, request_url, head_sha, recorded_at)"
  else
    common_test_fail "record: tracker file key count" "expected 4 non-null keys, got ${key_count}: $(cat "$tracker_file")"
  fi
  if [ "$(jq -r '.head_sha' "$tracker_file")" = "deadbeef" ] && [ "$(jq -r '.request_url' "$tracker_file")" = "https://github.com/o/r/pull/1" ]; then
    common_test_pass "record: tracker file carries the exact given head_sha and request_url"
  else
    common_test_fail "record: tracker file content" "$(cat "$tracker_file")"
  fi
else
  common_test_fail "record: tracker file written at the expected path" "expected ${tracker_file} to exist"
fi

# =====================================================================
# check behavioural cases, each with a stubbed forge CLI on PATH so no real network call is
# ever made.
# =====================================================================

STUBDIR="$(mktemp -d -p "$WORKDIR")"
CALL_LOG="$(mktemp -p "$WORKDIR")"

cat >"$STUBDIR/gh" <<'STUBEOF'
#!/usr/bin/env bash
[ -n "${SCT_CALL_LOG:-}" ] && printf 'gh %s\n' "$*" >>"$SCT_CALL_LOG"
case "$1 $2" in
  "pr checks")
    case "${GH_MODE:-}" in
      green)
        echo '[{"name":"build","state":"SUCCESS","bucket":"pass","link":"https://github.com/o/r/actions/runs/111/jobs/1","workflow":"CI"}]'
        exit 0
        ;;
      red)
        echo '[{"name":"build","state":"FAILURE","bucket":"fail","link":"https://github.com/o/r/actions/runs/222/jobs/1","workflow":"CI"}]'
        exit 1
        ;;
      running)
        exit 8
        ;;
      nonzero)
        echo "error: something went wrong"
        exit 3
        ;;
      empty)
        echo -n ""
        exit 1
        ;;
      badjson)
        echo "not json at all"
        exit 0
        ;;
      *)
        exit 1
        ;;
    esac
    ;;
  "run view")
    echo "fake failing-run log for run $3"
    exit 0
    ;;
  "auth status")
    exit "${GH_AUTH_RC:-0}"
    ;;
esac
exit 1
STUBEOF
chmod +x "$STUBDIR/gh"

cat >"$STUBDIR/glab" <<'STUBEOF'
#!/usr/bin/env bash
[ -n "${SCT_CALL_LOG:-}" ] && printf 'glab %s\n' "$*" >>"$SCT_CALL_LOG"
case "$1 $2" in
  "mr view")
    case "${GLAB_MODE:-}" in
      green)
        echo '{"head_pipeline":{"status":"success"}}'
        exit 0
        ;;
      red)
        echo '{"head_pipeline":{"status":"failed"}}'
        exit 0
        ;;
      running)
        echo '{"head_pipeline":{"status":"running"}}'
        exit 0
        ;;
      *)
        exit 1
        ;;
    esac
    ;;
  "auth status")
    exit "${GLAB_AUTH_RC:-0}"
    ;;
esac
exit 1
STUBEOF
chmod +x "$STUBDIR/glab"

run_sct_check_stubbed() {
  local repo="$1" doc_path="$2"
  shift 2
  local bash_abs
  bash_abs="$(command -v bash)"
  LAST_OUT="$(cd "$repo" && PATH="$STUBDIR:$PATH" SCT_CALL_LOG="$CALL_LOG" "$bash_abs" .claude/scripts/slice-ci-tracker.sh check "$doc_path" 2>&1)"
  LAST_CODE=$?
}

# --- stale: a tracker recorded against a commit that no longer matches the document's current
# commit for that slice. Asserted to make NO forge call at all. ---------------------------------
: >"$CALL_LOG"
doc_current="$(doc_with_slice sliceA newcommit)"
printf '%s' "$doc_current" >"$REPO/doc_stale.json"
GH_MODE="" GLAB_MODE="" run_sct_check_stubbed "$REPO" doc_stale.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "sliceA stale"; then
  common_test_pass "check: a stale tracker reports 'stale', exit 0"
else
  common_test_fail "check: stale disposition" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi
if [ ! -s "$CALL_LOG" ]; then
  common_test_pass "check: a stale tracker makes NO forge call at all"
else
  common_test_fail "check: a stale tracker made a forge call" "$(cat "$CALL_LOG")"
fi

doc_json="$(doc_with_slice sliceA deadbeef)"
printf '%s' "$doc_json" >"$REPO/doc.json"

# --- green ---------------------------------------------------------------------------------
: >"$CALL_LOG"
GH_MODE="green" run_sct_check_stubbed "$REPO" doc.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "sliceA green"; then
  common_test_pass "check: every GitHub check passing reports 'green', exit 0"
else
  common_test_fail "check: green disposition" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# --- red, naming the failing check -----------------------------------------------------------
GH_MODE="red" run_sct_check_stubbed "$REPO" doc.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "sliceA red" && printf '%s' "$LAST_OUT" | grep -q "build"; then
  common_test_pass "check: a failing GitHub check reports 'red' naming the failing check, exit 0"
else
  common_test_fail "check: red disposition" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# --- running, driven by a stubbed exit code 8 -------------------------------------------------
GH_MODE="running" run_sct_check_stubbed "$REPO" doc.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "sliceA running"; then
  common_test_pass "check: gh pr checks exit code 8 reports 'running', exit 0"
else
  common_test_fail "check: running disposition" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# --- unread, trigger 1: absent CLI (neither gh nor glab reachable) ----------------------------
narrow_path="$(narrow_path_without_forge_tools)"
run_sct_path "$REPO" "$narrow_path" check doc.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "sliceA unread"; then
  common_test_pass "check: no forge CLI reachable reports 'unread', exit 0"
else
  common_test_fail "check: unread (absent CLI) disposition" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# --- unread, trigger 2: non-zero exit with unrecognized output -------------------------------
GH_MODE="nonzero" run_sct_check_stubbed "$REPO" doc.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "sliceA unread"; then
  common_test_pass "check: a non-zero gh exit with unrecognized output reports 'unread', exit 0"
else
  common_test_fail "check: unread (non-zero exit) disposition" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# --- unread, trigger 3: empty output -----------------------------------------------------------
GH_MODE="empty" run_sct_check_stubbed "$REPO" doc.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "sliceA unread"; then
  common_test_pass "check: empty gh output reports 'unread', exit 0"
else
  common_test_fail "check: unread (empty output) disposition" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# --- unread, trigger 4: unparseable output -----------------------------------------------------
GH_MODE="badjson" run_sct_check_stubbed "$REPO" doc.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "sliceA unread"; then
  common_test_pass "check: unparseable gh output reports 'unread', exit 0"
else
  common_test_fail "check: unread (unparseable output) disposition" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

# --- GitLab arm bonus coverage: green and red (named asymmetry -- pipeline + URL only) --------
doc_gitlab="$(doc_with_slice sliceB deadbeef)"
printf '%s' "$doc_gitlab" >"$REPO/doc_gitlab.json"
run_sct "$REPO" record doc_gitlab.json sliceB https://gitlab.com/o/r/-/merge_requests/1 deadbeef >/dev/null

GLAB_MODE="green" run_sct_check_stubbed "$REPO" doc_gitlab.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "sliceB green"; then
  common_test_pass "check: a successful GitLab pipeline reports 'green', exit 0"
else
  common_test_fail "check: GitLab green disposition" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

GLAB_MODE="red" run_sct_check_stubbed "$REPO" doc_gitlab.json
if [ "$LAST_CODE" -eq 0 ] && printf '%s' "$LAST_OUT" | grep -q "sliceB red" && printf '%s' "$LAST_OUT" | grep -q "gitlab.com"; then
  common_test_pass "check: a failed GitLab pipeline reports 'red' naming the pipeline URL, exit 0"
else
  common_test_fail "check: GitLab red disposition" "got exit ${LAST_CODE}: ${LAST_OUT}"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

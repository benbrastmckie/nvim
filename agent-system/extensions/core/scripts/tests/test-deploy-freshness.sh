#!/usr/bin/env bash
# test-deploy-freshness.sh - Fixture-driven regression suite for check-deploy-freshness.sh, the
# bash read side of the source_git_head staleness stamp (see state.lua's
# `resolve_source_git_head` for the write side this checker's comparison logic mirrors).
#
# Structural model: test-phase-heading-patterns.sh (pass()/fail()/info() helpers, PASSED/FAILED
# integer counters, exit 0 on all-pass / exit 1 on any-fail) combined with
# test-deploy-propagation.sh's trap-based scratch WORKDIR pattern, since this suite -- like that
# one -- drives a real subprocess rather than sourcing a library.
#
# Fixture: a throwaway SOURCE git repo (standing in for the agent-system source store) holding a
# committed "ext" subdirectory, and one throwaway CONSUMER directory per case holding a
# fabricated .claude-extensions.json whose `source_dir` points at that subdirectory. The real
# check-deploy-freshness.sh AND its sibling scripts/lib/deploy-freshness-lib.sh are copied
# byte-for-byte into the fixture (checker at $WORKDIR/bin/, library at $WORKDIR/bin/lib/,
# preserving the sibling relationship the checker's own SCRIPT_DIR-relative resolution requires)
# and invoked only against these throwaway consumers -- never against this repo's own
# .claude-extensions.json or specs/ tree.
#
# Extended for the Phase 2 library extraction: this suite also sources
# deploy-freshness-lib.sh directly (a second, independent invocation path from the subprocess
# checker above) to pin its two exported functions' own contracts -- in particular the
# STALE/FRESH/CANNOTVERIFY three-way distinction `deploy_freshness_status` provides and
# check-deploy-freshness.sh's own WARN-or-silence output deliberately collapses.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (checker script, library, or git not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# REPO_ROOT resolution must work from BOTH invocation sites this suite supports: the
# source-store copy (agent-system/extensions/core/scripts/tests/) and the deployed copy
# (.claude/scripts/tests/), which sit at different depths below the repo root. Resolve via the
# git worktree root first (depth-independent) and only fall back to the fixed-depth guess
# (matching the source-store depth) when SCRIPT_DIR is not inside a git work tree.
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

CHECKER="$(common_test_resolve_subject "check-deploy-freshness.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/check-deploy-freshness.sh" \
  "$SCRIPT_DIR/../check-deploy-freshness.sh")" || exit 2
common_test_declare_subject "$CHECKER"

LIB="$(common_test_resolve_subject "deploy-freshness-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/deploy-freshness-lib.sh" \
  "$SCRIPT_DIR/../lib/deploy-freshness-lib.sh")" || exit 2
common_test_declare_subject "$LIB"

# Argued addition (not mechanical): check-deploy-freshness.sh's two WARN remedy lines are being
# converted to route through scripts/lib/redeploy-remedy-lib.sh (see that library's own header).
# This suite's stated intent, quoted from the comment block above, is that the checker and its
# sibling library are "copied byte-for-byte so the suite exercises exactly the deployed
# artifacts" -- a fixture that omitted the new lib would exercise Decision 1(c)'s degrade-safe
# FALLBACK path instead of the real deployed shape, which is the opposite of what this suite
# exists to prove. RR_LIB is OPTIONAL at this resolution step (unlike CHECKER/LIB above, which
# exit 2 if missing): Phase 2 (this edit) lands before any call site, including
# check-deploy-freshness.sh itself, is converted, so the library legitimately does not exist yet
# on a checkout that has not advanced past this phase. The `cp` below guards on its presence for
# the same reason.
RR_LIB="$(common_test_resolve_subject "redeploy-remedy-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/redeploy-remedy-lib.sh" \
  "$SCRIPT_DIR/../lib/redeploy-remedy-lib.sh" 2>/dev/null)" || RR_LIB=""
[[ -n "$RR_LIB" ]] && common_test_declare_subject "$RR_LIB"

if ! command -v git >/dev/null 2>&1; then
  echo "ERROR: git not found on PATH" >&2
  exit 2
fi

PASSED=0
FAILED=0

common_test_workdir_init

common_test_info "Using checker: $CHECKER"
common_test_info "Using library: $LIB"

# --- Fixture: throwaway source-store stand-in with a committed "ext" subdirectory ---
SOURCE_REPO="$WORKDIR/source-repo"
mkdir -p "$SOURCE_REPO/ext"
git init -q "$SOURCE_REPO"
git -C "$SOURCE_REPO" config user.email "test@example.com"
git -C "$SOURCE_REPO" config user.name "Test"
echo "v1" > "$SOURCE_REPO/ext/file.txt"
git -C "$SOURCE_REPO" add ext/file.txt
git -C "$SOURCE_REPO" commit -q -m "initial ext"
EXT_DIR="$SOURCE_REPO/ext"
HEAD_V1="$(git -C "$SOURCE_REPO" log -1 --format=%H -- "$EXT_DIR")"

# Real checker + its sibling library, copied byte-for-byte so the suite exercises exactly the
# deployed artifacts and so the checker's own SCRIPT_DIR-relative `lib/deploy-freshness-lib.sh`
# sibling lookup resolves inside the fixture exactly as it does in either real deployment
# location.
mkdir -p "$WORKDIR/bin/lib"
cp "$CHECKER" "$WORKDIR/bin/check-deploy-freshness.sh"
chmod +x "$WORKDIR/bin/check-deploy-freshness.sh"
cp "$LIB" "$WORKDIR/bin/lib/deploy-freshness-lib.sh"
# Copy the redeploy-remedy helper too, iff it exists yet (see the RR_LIB resolution comment
# above) -- same byte-for-byte-sibling rationale as the two copies above.
if [[ -n "$RR_LIB" ]]; then
  cp "$RR_LIB" "$WORKDIR/bin/lib/redeploy-remedy-lib.sh"
fi

run_checker() {
  bash "$WORKDIR/bin/check-deploy-freshness.sh" "$1"
}

# $1 consumer dir, $2 source_dir, $3 recorded head (ignored if $4 == true), $4 omit-head flag,
# $5 optional source_content_digest value (field omitted entirely when $5 is empty, matching
# every pre-existing call site below byte-for-byte since none of them pass a 5th argument).
write_state() {
  local consumer="$1" ext_dir="$2" head="$3" omit_head="${4:-false}" digest="${5:-}"
  mkdir -p "$consumer"
  local digest_json=""
  if [[ -n "$digest" ]]; then
    digest_json=",\"source_content_digest\":\"${digest}\""
  fi
  if [[ "$omit_head" == "true" ]]; then
    cat > "$consumer/.claude-extensions.json" << EOF
{"version":"1.0.0","extensions":{"ext":{"version":"1.0.0","source_dir":"${ext_dir}"${digest_json}}}}
EOF
  else
    cat > "$consumer/.claude-extensions.json" << EOF
{"version":"1.0.0","extensions":{"ext":{"version":"1.0.0","source_dir":"${ext_dir}","source_git_head":"${head}"${digest_json}}}}
EOF
  fi
}

# =====================================================================
# Case STALE: recorded source_git_head is an older/bogus commit
# =====================================================================
CONSUMER_STALE="$WORKDIR/consumer-stale"
write_state "$CONSUMER_STALE" "$EXT_DIR" "0000000000000000000000000000000000dead"
OUT_STALE="$(run_checker "$CONSUMER_STALE" 2>&1)"
RC_STALE=$?
WARN_COUNT_STALE=$(printf '%s\n' "$OUT_STALE" | grep -c '^WARN:')
if [[ "$RC_STALE" -eq 0 && "$WARN_COUNT_STALE" -eq 1 && "$OUT_STALE" == *"'ext'"* ]]; then
  common_test_pass "STALE: exactly one WARN naming the extension, exit 0"
else
  common_test_fail "STALE: expected exactly one WARN naming 'ext' and exit 0, got rc=$RC_STALE warn_count=$WARN_COUNT_STALE output=<<<$OUT_STALE>>>"
fi
if [[ "$OUT_STALE" == *"deploy-headless.sh"* ]]; then
  common_test_pass "STALE: WARN names the regeneration remedy"
else
  common_test_fail "STALE: WARN did not name deploy-headless.sh remedy: <<<$OUT_STALE>>>"
fi

# =====================================================================
# Case FRESH: recorded source_git_head equals the current revision
# =====================================================================
CONSUMER_FRESH="$WORKDIR/consumer-fresh"
write_state "$CONSUMER_FRESH" "$EXT_DIR" "$HEAD_V1"
OUT_FRESH="$(run_checker "$CONSUMER_FRESH" 2>&1)"
RC_FRESH=$?
if [[ "$RC_FRESH" -eq 0 && -z "$OUT_FRESH" ]]; then
  common_test_pass "FRESH: no output, exit 0"
else
  common_test_fail "FRESH: expected silence and exit 0, got rc=$RC_FRESH output=<<<$OUT_FRESH>>>"
fi

# =====================================================================
# Case MISSING FIELD: entry has source_dir but no source_git_head
# =====================================================================
CONSUMER_MISSING="$WORKDIR/consumer-missing-field"
write_state "$CONSUMER_MISSING" "$EXT_DIR" "" true
OUT_MISSING="$(run_checker "$CONSUMER_MISSING" 2>&1)"
RC_MISSING=$?
if [[ "$RC_MISSING" -eq 0 && -z "$OUT_MISSING" ]]; then
  common_test_pass "MISSING FIELD: no output, exit 0"
else
  common_test_fail "MISSING FIELD: expected silence and exit 0, got rc=$RC_MISSING output=<<<$OUT_MISSING>>>"
fi

# =====================================================================
# Case UNVERIFIABLE (variant A): source_dir exists but is not inside any git repository
# =====================================================================
CONSUMER_NONGIT="$WORKDIR/consumer-nongit"
NONGIT_DIR="$WORKDIR/not-a-git-dir"
mkdir -p "$NONGIT_DIR"
write_state "$CONSUMER_NONGIT" "$NONGIT_DIR" "deadbeef"
OUT_NONGIT="$(run_checker "$CONSUMER_NONGIT" 2>&1)"
RC_NONGIT=$?
if [[ "$RC_NONGIT" -eq 0 && -z "$OUT_NONGIT" ]]; then
  common_test_pass "UNVERIFIABLE (non-git source_dir): no output, exit 0"
else
  common_test_fail "UNVERIFIABLE (non-git source_dir): expected silence and exit 0, got rc=$RC_NONGIT output=<<<$OUT_NONGIT>>>"
fi

# =====================================================================
# Case UNVERIFIABLE (variant B): source_dir does not exist on disk
# =====================================================================
CONSUMER_NOPATH="$WORKDIR/consumer-nopath"
write_state "$CONSUMER_NOPATH" "$WORKDIR/does-not-exist-xyz" "deadbeef"
OUT_NOPATH="$(run_checker "$CONSUMER_NOPATH" 2>&1)"
RC_NOPATH=$?
if [[ "$RC_NOPATH" -eq 0 && -z "$OUT_NOPATH" ]]; then
  common_test_pass "UNVERIFIABLE (nonexistent source_dir): no output, exit 0"
else
  common_test_fail "UNVERIFIABLE (nonexistent source_dir): expected silence and exit 0, got rc=$RC_NOPATH output=<<<$OUT_NOPATH>>>"
fi

# =====================================================================
# Case SCOPING: commit a change elsewhere in the fixture source repo, outside ext/'s own
# subdirectory -- must produce no output (path-scoped comparison, not whole-repo HEAD)
# =====================================================================
echo "unrelated change" > "$SOURCE_REPO/outside.txt"
git -C "$SOURCE_REPO" add outside.txt
git -C "$SOURCE_REPO" commit -q -m "unrelated change outside ext/"
CONSUMER_SCOPING="$WORKDIR/consumer-scoping"
write_state "$CONSUMER_SCOPING" "$EXT_DIR" "$HEAD_V1"
OUT_SCOPING="$(run_checker "$CONSUMER_SCOPING" 2>&1)"
RC_SCOPING=$?
if [[ "$RC_SCOPING" -eq 0 && -z "$OUT_SCOPING" ]]; then
  common_test_pass "SCOPING: change outside ext/ subdirectory produces no output (path-scoped, not whole-repo HEAD)"
else
  common_test_fail "SCOPING: expected silence after unrelated commit, got rc=$RC_SCOPING output=<<<$OUT_SCOPING>>>"
fi

# =====================================================================
# Deliberate-break check (documented here, not run automatically): inverting the comparison
# (recomputed_head == recorded_head triggers WARN instead of !=) makes the FRESH case emit a
# WARN and the STALE case go silent -- proving these cases are load-bearing rather than vacuous.
# Verified manually during implementation; not re-run on every invocation since it requires
# mutating the checker script in place.
# =====================================================================

# =====================================================================
# PARTIAL STALENESS: reproduces the observed incident shape directly -- ONE extension with an
# untouched file plus a changed file (STALE), alongside a SECOND, wholly-untouched extension in
# the SAME consumer tree (FRESH) -- proving a spot-check of the fresh extension would have
# concluded "the deploy is current" while a different extension in the identical tree was
# already stale. This is the exact reasoning trap named in the task motivating this suite
# extension: partial staleness, not whole-tree staleness, is what a single-file or
# single-extension spot-check misses.
# =====================================================================
PARTIAL_SOURCE_REPO="$WORKDIR/partial-source-repo"
mkdir -p "$PARTIAL_SOURCE_REPO/extA" "$PARTIAL_SOURCE_REPO/extB"
git init -q "$PARTIAL_SOURCE_REPO"
git -C "$PARTIAL_SOURCE_REPO" config user.email "test@example.com"
git -C "$PARTIAL_SOURCE_REPO" config user.name "Test"
echo "extA file1 v1" > "$PARTIAL_SOURCE_REPO/extA/file1.txt"
echo "extA file2 v1" > "$PARTIAL_SOURCE_REPO/extA/file2.txt"
echo "extB fileB v1" > "$PARTIAL_SOURCE_REPO/extB/fileB.txt"
git -C "$PARTIAL_SOURCE_REPO" add extA/file1.txt extA/file2.txt extB/fileB.txt
git -C "$PARTIAL_SOURCE_REPO" commit -q -m "initial extA + extB"
EXTA_DIR="$PARTIAL_SOURCE_REPO/extA"
EXTB_DIR="$PARTIAL_SOURCE_REPO/extB"
EXTA_HEAD_V1="$(git -C "$PARTIAL_SOURCE_REPO" log -1 --format=%H -- "$EXTA_DIR")"
EXTB_HEAD_V1="$(git -C "$PARTIAL_SOURCE_REPO" log -1 --format=%H -- "$EXTB_DIR")"
EXTA_FILE2_HASH_BEFORE="$(git -C "$PARTIAL_SOURCE_REPO" hash-object "$EXTA_DIR/file2.txt")"

# Commit a change to exactly ONE of extA's two files. extB and extA/file2.txt are untouched.
echo "extA file1 v2" > "$PARTIAL_SOURCE_REPO/extA/file1.txt"
git -C "$PARTIAL_SOURCE_REPO" add extA/file1.txt
git -C "$PARTIAL_SOURCE_REPO" commit -q -m "change extA/file1.txt only"
EXTA_FILE2_HASH_AFTER="$(git -C "$PARTIAL_SOURCE_REPO" hash-object "$EXTA_DIR/file2.txt")"

CONSUMER_PARTIAL="$WORKDIR/consumer-partial"
mkdir -p "$CONSUMER_PARTIAL"
cat > "$CONSUMER_PARTIAL/.claude-extensions.json" << EOF
{"version":"1.0.0","extensions":{"extA":{"version":"1.0.0","source_dir":"${EXTA_DIR}","source_git_head":"${EXTA_HEAD_V1}"},"extB":{"version":"1.0.0","source_dir":"${EXTB_DIR}","source_git_head":"${EXTB_HEAD_V1}"}}}
EOF

(
  # shellcheck disable=SC1090
  . "$WORKDIR/bin/lib/deploy-freshness-lib.sh"

  if [[ "$EXTA_FILE2_HASH_BEFORE" == "$EXTA_FILE2_HASH_AFTER" ]]; then
    echo "LIBPASS partial: extA/file2.txt is byte-identical across both commits (independently confirmed, not just 'a hash moved')"
  else
    echo "LIBFAIL partial: extA/file2.txt hash changed unexpectedly (before=$EXTA_FILE2_HASH_BEFORE after=$EXTA_FILE2_HASH_AFTER) -- fixture is broken"
  fi

  status_partial_a="$(deploy_freshness_status "$CONSUMER_PARTIAL" extA)"
  if [[ "$status_partial_a" == "STALE" ]]; then
    echo "LIBPASS partial: extA (one changed file among two) -> STALE"
  else
    echo "LIBFAIL partial: extA expected STALE got '$status_partial_a'"
  fi

  status_partial_b="$(deploy_freshness_status "$CONSUMER_PARTIAL" extB)"
  if [[ "$status_partial_b" == "FRESH" ]]; then
    echo "LIBPASS partial: extB (wholly untouched, same consumer tree) -> FRESH"
  else
    echo "LIBFAIL partial: extB expected FRESH got '$status_partial_b'"
  fi

  names_partial="$(deploy_freshness_stale_names "$CONSUMER_PARTIAL" | sort)"
  if [[ "$names_partial" == "extA" ]]; then
    echo "LIBPASS partial: stale_names lists extA and omits extB (one fresh, one stale, same tree)"
  else
    echo "LIBFAIL partial: stale_names expected exactly 'extA' got '<<<$names_partial>>>'"
  fi
) > "$WORKDIR/partial-lib-direct.out"

while IFS= read -r line; do
  case "$line" in
    LIBPASS*) common_test_pass "${line#LIBPASS }" ;;
    LIBFAIL*) common_test_fail "${line#LIBFAIL }" ;;
    *) : ;;
  esac
done < "$WORKDIR/partial-lib-direct.out"

# Checker-level confirmation of the same partial-staleness shape (subprocess path, not just the
# library-direct path exercised above).
OUT_PARTIAL="$(run_checker "$CONSUMER_PARTIAL" 2>&1)"
RC_PARTIAL=$?
WARN_COUNT_PARTIAL=$(printf '%s\n' "$OUT_PARTIAL" | grep -c '^WARN:')
if [[ "$RC_PARTIAL" -eq 0 && "$WARN_COUNT_PARTIAL" -eq 1 && "$OUT_PARTIAL" == *"'extA'"* && "$OUT_PARTIAL" != *"'extB'"* ]]; then
  common_test_pass "partial (checker subprocess): exactly one WARN naming 'extA', no mention of 'extB', exit 0"
else
  common_test_fail "partial (checker subprocess): expected exactly one WARN naming 'extA' only, got rc=$RC_PARTIAL warn_count=$WARN_COUNT_PARTIAL output=<<<$OUT_PARTIAL>>>"
fi

# =====================================================================
# STAGE 2 (digest-admission) cases: a commit-hash-STALE verdict is admitted to FRESH only when
# the entry's recorded source_content_digest is present, carries a recognized tag, and matches
# the source_dir's live git-tracked content; every other combination -- absent, unrecognized
# tag, or a differing value -- falls through to STALE unchanged. The recomputed_head ==
# recorded_head FRESH branch is pinned separately as untouched by a differing digest.
# =====================================================================
STALE_HEAD="0000000000000000000000000000000000dead"
DIGEST_ACTUAL_EXT="$(. "$WORKDIR/bin/lib/deploy-freshness-lib.sh"; deploy_content_digest "$EXT_DIR")"
DIGEST_WRONG="v1:0000000000000000000000000000000000000000000000000000000000000000"

CONSUMER_STAGE2_MATCH="$WORKDIR/consumer-stage2-match"
write_state "$CONSUMER_STAGE2_MATCH" "$EXT_DIR" "$STALE_HEAD" false "$DIGEST_ACTUAL_EXT"

CONSUMER_STAGE2_DIFFER="$WORKDIR/consumer-stage2-differ"
write_state "$CONSUMER_STAGE2_DIFFER" "$EXT_DIR" "$STALE_HEAD" false "$DIGEST_WRONG"

CONSUMER_STAGE2_ABSENT="$WORKDIR/consumer-stage2-absent"
write_state "$CONSUMER_STAGE2_ABSENT" "$EXT_DIR" "$STALE_HEAD"

CONSUMER_STAGE2_UNRECOGNIZED="$WORKDIR/consumer-stage2-unrecognized"
write_state "$CONSUMER_STAGE2_UNRECOGNIZED" "$EXT_DIR" "$STALE_HEAD" false "v2:${DIGEST_ACTUAL_EXT#v1:}"

CONSUMER_STAGE2_FRESH_DIFFER="$WORKDIR/consumer-stage2-fresh-differ"
write_state "$CONSUMER_STAGE2_FRESH_DIFFER" "$EXT_DIR" "$HEAD_V1" false "$DIGEST_WRONG"

(
  # shellcheck disable=SC1090
  . "$WORKDIR/bin/lib/deploy-freshness-lib.sh"

  s_match="$(deploy_freshness_status "$CONSUMER_STAGE2_MATCH" ext)"
  if [[ "$s_match" == "FRESH" ]]; then
    echo "LIBPASS stage2: hash-stale + matching recognized-tag digest -> FRESH"
  else
    echo "LIBFAIL stage2: hash-stale + matching digest expected FRESH got '$s_match'"
  fi

  s_differ="$(deploy_freshness_status "$CONSUMER_STAGE2_DIFFER" ext)"
  if [[ "$s_differ" == "STALE" ]]; then
    echo "LIBPASS stage2: hash-stale + differing digest -> STALE"
  else
    echo "LIBFAIL stage2: hash-stale + differing digest expected STALE got '$s_differ'"
  fi

  s_absent="$(deploy_freshness_status "$CONSUMER_STAGE2_ABSENT" ext)"
  if [[ "$s_absent" == "STALE" ]]; then
    echo "LIBPASS stage2: hash-stale + absent digest field -> STALE (today's exact behavior)"
  else
    echo "LIBFAIL stage2: hash-stale + absent digest expected STALE got '$s_absent'"
  fi

  s_unrecognized="$(deploy_freshness_status "$CONSUMER_STAGE2_UNRECOGNIZED" ext)"
  if [[ "$s_unrecognized" == "STALE" ]]; then
    echo "LIBPASS stage2: hash-stale + unrecognized algorithm tag -> STALE"
  else
    echo "LIBFAIL stage2: hash-stale + unrecognized tag expected STALE got '$s_unrecognized'"
  fi

  s_fresh_differ="$(deploy_freshness_status "$CONSUMER_STAGE2_FRESH_DIFFER" ext)"
  if [[ "$s_fresh_differ" == "FRESH" ]]; then
    echo "LIBPASS stage2: hash-fresh + differing digest -> FRESH (FRESH branch untouched by stage 2)"
  else
    echo "LIBFAIL stage2: hash-fresh + differing digest expected FRESH got '$s_fresh_differ'"
  fi

  # deploy_freshness_stale_names must agree with deploy_freshness_status on every case above,
  # since both funnel through the same _deploy_freshness_status_one helper.
  agree=true
  for pair in "$CONSUMER_STAGE2_MATCH:FRESH" "$CONSUMER_STAGE2_DIFFER:STALE" "$CONSUMER_STAGE2_ABSENT:STALE" "$CONSUMER_STAGE2_UNRECOGNIZED:STALE" "$CONSUMER_STAGE2_FRESH_DIFFER:FRESH"; do
    c="${pair%%:*}"
    expected="${pair##*:}"
    names_out="$(deploy_freshness_stale_names "$c")"
    if [[ "$expected" == "STALE" && "$names_out" != "ext" ]]; then
      agree=false
      echo "LIBFAIL stage2 agreement: $c expected stale_names to list 'ext', got '<<<$names_out>>>'"
    elif [[ "$expected" == "FRESH" && -n "$names_out" ]]; then
      agree=false
      echo "LIBFAIL stage2 agreement: $c expected stale_names to be empty, got '<<<$names_out>>>'"
    fi
  done
  if [[ "$agree" == "true" ]]; then
    echo "LIBPASS stage2: deploy_freshness_stale_names agrees with deploy_freshness_status on every stage-2 case"
  fi
) > "$WORKDIR/stage2-direct.out"

while IFS= read -r line; do
  case "$line" in
    LIBPASS*) common_test_pass "${line#LIBPASS }" ;;
    LIBFAIL*) common_test_fail "${line#LIBFAIL }" ;;
    *) : ;;
  esac
done < "$WORKDIR/stage2-direct.out"

# =====================================================================
# Library-direct cases: source deploy-freshness-lib.sh in a scratch shell and exercise its two
# exported functions against the SAME fixture consumers created above, pinning the
# STALE/FRESH/CANNOTVERIFY three-way distinction the blocking backstop (Phase 3) depends on --
# a distinction check-deploy-freshness.sh's own WARN-or-silence output deliberately collapses.
# =====================================================================
(
  # shellcheck disable=SC1090
  . "$WORKDIR/bin/lib/deploy-freshness-lib.sh"

  status_stale="$(deploy_freshness_status "$CONSUMER_STALE" ext)"
  if [[ "$status_stale" == "STALE" ]]; then
    echo "LIBPASS status(STALE)"
  else
    echo "LIBFAIL status(STALE) expected STALE got '$status_stale'"
  fi

  status_fresh="$(deploy_freshness_status "$CONSUMER_FRESH" ext)"
  if [[ "$status_fresh" == "FRESH" ]]; then
    echo "LIBPASS status(FRESH)"
  else
    echo "LIBFAIL status(FRESH) expected FRESH got '$status_fresh'"
  fi

  status_missing="$(deploy_freshness_status "$CONSUMER_MISSING" ext)"
  if [[ "$status_missing" == "CANNOTVERIFY" ]]; then
    echo "LIBPASS status(MISSING FIELD -> CANNOTVERIFY)"
  else
    echo "LIBFAIL status(MISSING FIELD) expected CANNOTVERIFY got '$status_missing'"
  fi

  status_nongit="$(deploy_freshness_status "$CONSUMER_NONGIT" ext)"
  if [[ "$status_nongit" == "CANNOTVERIFY" ]]; then
    echo "LIBPASS status(NON-GIT -> CANNOTVERIFY)"
  else
    echo "LIBFAIL status(NON-GIT) expected CANNOTVERIFY got '$status_nongit'"
  fi

  status_nopath="$(deploy_freshness_status "$CONSUMER_NOPATH" ext)"
  if [[ "$status_nopath" == "CANNOTVERIFY" ]]; then
    echo "LIBPASS status(NOPATH -> CANNOTVERIFY)"
  else
    echo "LIBFAIL status(NOPATH) expected CANNOTVERIFY got '$status_nopath'"
  fi

  status_unknown_ext="$(deploy_freshness_status "$CONSUMER_STALE" "no-such-extension")"
  if [[ "$status_unknown_ext" == "CANNOTVERIFY" ]]; then
    echo "LIBPASS status(UNKNOWN EXTENSION NAME -> CANNOTVERIFY)"
  else
    echo "LIBFAIL status(UNKNOWN EXTENSION NAME) expected CANNOTVERIFY got '$status_unknown_ext'"
  fi

  names_stale="$(deploy_freshness_stale_names "$CONSUMER_STALE")"
  if [[ "$names_stale" == "ext" ]]; then
    echo "LIBPASS stale_names(STALE consumer -> exactly 'ext')"
  else
    echo "LIBFAIL stale_names(STALE consumer) expected 'ext' got '<<<$names_stale>>>'"
  fi

  names_fresh="$(deploy_freshness_stale_names "$CONSUMER_FRESH")"
  if [[ -z "$names_fresh" ]]; then
    echo "LIBPASS stale_names(FRESH consumer -> empty)"
  else
    echo "LIBFAIL stale_names(FRESH consumer) expected empty got '<<<$names_fresh>>>'"
  fi
) > "$WORKDIR/lib-direct.out"

while IFS= read -r line; do
  case "$line" in
    LIBPASS*) common_test_pass "${line#LIBPASS }" ;;
    LIBFAIL*) common_test_fail "${line#LIBFAIL }" ;;
    *) : ;;
  esac
done < "$WORKDIR/lib-direct.out"

# =====================================================================
# Streak-counter cases: consecutive-ignore escalation (see check-deploy-freshness.sh's own
# header block for the full contract). Uses a dedicated consumer fixture and its own specs/
# directory so these cases never interact with the STALE/FRESH fixtures above.
# =====================================================================
CONSUMER_STREAK="$WORKDIR/consumer-streak"
mkdir -p "$CONSUMER_STREAK/specs"
STREAK_FILE="$CONSUMER_STREAK/specs/.freshness-warn-streak.json"
write_state "$CONSUMER_STREAK" "$EXT_DIR" "0000000000000000000000000000000000dead"

for i in 1 2 3 4; do
  run_checker "$CONSUMER_STREAK" > "$WORKDIR/streak-run-${i}.out" 2>&1
done
if [[ -f "$STREAK_FILE" ]] && [[ "$(jq -r '.streak' "$STREAK_FILE" 2>/dev/null)" == "4" ]]; then
  common_test_pass "streak counter: 4 consecutive stale runs -> streak=4, no escalated banner yet"
else
  common_test_fail "streak counter: expected streak=4 after 4 runs, got <<<$(cat "$STREAK_FILE" 2>/dev/null || echo MISSING)>>>"
fi
if ! grep -q "consecutive" "$WORKDIR/streak-run-4.out"; then
  common_test_pass "streak counter: no escalated banner below threshold (streak=4 < 5)"
else
  common_test_fail "streak counter: escalated banner appeared before threshold: <<<$(cat "$WORKDIR/streak-run-4.out")>>>"
fi

run_checker "$CONSUMER_STREAK" > "$WORKDIR/streak-run-5.out" 2>&1
if [[ "$(jq -r '.streak' "$STREAK_FILE" 2>/dev/null)" == "5" ]] && grep -q "5 consecutive" "$WORKDIR/streak-run-5.out"; then
  common_test_pass "streak counter: 5th consecutive stale run -> escalated banner naming the count"
else
  common_test_fail "streak counter: expected streak=5 and escalated banner on run 5, got <<<$(cat "$WORKDIR/streak-run-5.out")>>>"
fi

# Reset-on-fresh: switch the fixture to the recorded-matches-current (fresh) state.
write_state "$CONSUMER_STREAK" "$EXT_DIR" "$HEAD_V1"
run_checker "$CONSUMER_STREAK" > "$WORKDIR/streak-run-fresh.out" 2>&1
if [[ ! -f "$STREAK_FILE" ]]; then
  common_test_pass "streak counter: reset (file removed) on a fresh run"
else
  common_test_fail "streak counter: expected streak file removed after fresh run, still present: $(cat "$STREAK_FILE")"
fi

# Cap at 999: pre-seed the counter above the cap and confirm one more stale run clamps it.
write_state "$CONSUMER_STREAK" "$EXT_DIR" "0000000000000000000000000000000000dead"
mkdir -p "$CONSUMER_STREAK/specs"
echo '{"streak": 999, "extensions": ["ext"], "updated": "2020-01-01T00:00:00Z"}' > "$STREAK_FILE"
run_checker "$CONSUMER_STREAK" > /dev/null 2>&1
if [[ "$(jq -r '.streak' "$STREAK_FILE" 2>/dev/null)" == "999" ]]; then
  common_test_pass "streak counter: capped at 999, does not grow unbounded"
else
  common_test_fail "streak counter: expected cap held at 999, got <<<$(cat "$STREAK_FILE")>>>"
fi
rm -f "$STREAK_FILE"

# Silent skip when specs/ does not exist.
CONSUMER_STREAK_NOSPECS="$WORKDIR/consumer-streak-nospecs"
write_state "$CONSUMER_STREAK_NOSPECS" "$EXT_DIR" "0000000000000000000000000000000000dead"
run_checker "$CONSUMER_STREAK_NOSPECS" > /dev/null 2>&1
RC_NOSPECS=$?
if [[ "$RC_NOSPECS" -eq 0 ]] && [[ ! -d "$CONSUMER_STREAK_NOSPECS/specs" ]]; then
  common_test_pass "streak counter: silent skip when specs/ does not exist (no dir created, exit 0)"
else
  common_test_fail "streak counter: expected exit 0 and no specs/ dir created, got rc=$RC_NOSPECS dir_exists=$([[ -d "$CONSUMER_STREAK_NOSPECS/specs" ]] && echo yes || echo no)"
fi

# =====================================================================
# DIGEST cases: deploy_content_digest <source_dir>, the working-tree-content stage the
# commit-hash comparison above folds in (wiring itself lands in a later phase; these cases pin
# the exported primitive on its own). Dedicated fixture, independent of every consumer above.
# =====================================================================
DIGEST_REPO="$WORKDIR/digest-repo"
mkdir -p "$DIGEST_REPO/ext"
git init -q "$DIGEST_REPO"
git -C "$DIGEST_REPO" config user.email "test@example.com"
git -C "$DIGEST_REPO" config user.name "Test"
echo "*.ignoreme" > "$DIGEST_REPO/.gitignore"
echo "file1 v1" > "$DIGEST_REPO/ext/file1.txt"
echo "file2 v1" > "$DIGEST_REPO/ext/file2.txt"
git -C "$DIGEST_REPO" add .gitignore ext/file1.txt ext/file2.txt
git -C "$DIGEST_REPO" commit -q -m "initial digest fixture"
DIGEST_EXT_DIR="$DIGEST_REPO/ext"

(
  # shellcheck disable=SC1090
  . "$WORKDIR/bin/lib/deploy-freshness-lib.sh"

  # Determinism: two consecutive calls on an unmodified tree return an identical, non-empty,
  # v1:-tagged value.
  digest_1="$(deploy_content_digest "$DIGEST_EXT_DIR")"
  digest_2="$(deploy_content_digest "$DIGEST_EXT_DIR")"
  if [[ -n "$digest_1" && "$digest_1" == "$digest_2" ]]; then
    echo "LIBPASS digest: determinism holds across two consecutive calls"
  else
    echo "LIBFAIL digest: determinism expected equal non-empty values, got '$digest_1' vs '$digest_2'"
  fi
  if [[ "$digest_1" == v1:* ]]; then
    echo "LIBPASS digest: value carries the v1: algorithm tag"
  else
    echo "LIBFAIL digest: expected a v1:-tagged value, got '$digest_1'"
  fi

  # Sensitivity (content edit): editing a tracked file's content moves the digest.
  echo "file1 v2" > "$DIGEST_EXT_DIR/file1.txt"
  digest_content_edit="$(deploy_content_digest "$DIGEST_EXT_DIR")"
  if [[ -n "$digest_content_edit" && "$digest_content_edit" != "$digest_1" ]]; then
    echo "LIBPASS digest: a tracked-file content edit moves the digest"
  else
    echo "LIBFAIL digest: content edit expected a different value, got '$digest_content_edit' (base '$digest_1')"
  fi
  git -C "$DIGEST_REPO" checkout -q -- ext/file1.txt
  digest_reverted="$(deploy_content_digest "$DIGEST_EXT_DIR")"
  if [[ "$digest_reverted" == "$digest_1" ]]; then
    echo "LIBPASS digest: reverting the content edit restores the original digest"
  else
    echo "LIBFAIL digest: expected revert to restore '$digest_1', got '$digest_reverted'"
  fi

  # Sensitivity (subdirectory edit): adding a tracked file inside a subdirectory moves it.
  mkdir -p "$DIGEST_EXT_DIR/sub"
  echo "sub file v1" > "$DIGEST_EXT_DIR/sub/subfile.txt"
  git -C "$DIGEST_REPO" add ext/sub/subfile.txt
  digest_subdir="$(deploy_content_digest "$DIGEST_EXT_DIR")"
  if [[ -n "$digest_subdir" && "$digest_subdir" != "$digest_1" ]]; then
    echo "LIBPASS digest: a tracked addition inside a subdirectory moves the digest"
  else
    echo "LIBFAIL digest: subdirectory addition expected a different value, got '$digest_subdir' (base '$digest_1')"
  fi

  # Sensitivity (append): appending to an existing tracked file moves the digest again.
  echo "file2 v1 appended" >> "$DIGEST_EXT_DIR/file2.txt"
  digest_append="$(deploy_content_digest "$DIGEST_EXT_DIR")"
  if [[ -n "$digest_append" && "$digest_append" != "$digest_subdir" ]]; then
    echo "LIBPASS digest: an append to a tracked file moves the digest"
  else
    echo "LIBFAIL digest: append expected a different value, got '$digest_append' (prior '$digest_subdir')"
  fi

  # Ignored-churn blindness: a gitignored file appearing, disappearing, or changing never moves
  # the digest -- it covers only the git-tracked set.
  digest_before_ignored="$(deploy_content_digest "$DIGEST_EXT_DIR")"
  echo "churn 1" > "$DIGEST_EXT_DIR/cache.ignoreme"
  digest_with_ignored="$(deploy_content_digest "$DIGEST_EXT_DIR")"
  echo "churn 2 (different content)" > "$DIGEST_EXT_DIR/cache.ignoreme"
  digest_with_ignored_changed="$(deploy_content_digest "$DIGEST_EXT_DIR")"
  rm -f "$DIGEST_EXT_DIR/cache.ignoreme"
  if [[ "$digest_before_ignored" == "$digest_with_ignored" && "$digest_with_ignored" == "$digest_with_ignored_changed" ]]; then
    echo "LIBPASS digest: a gitignored file appearing or changing never moves the digest"
  else
    echo "LIBFAIL digest: expected ignored-churn blindness, got before='$digest_before_ignored' with='$digest_with_ignored' changed='$digest_with_ignored_changed'"
  fi

  # Failure modes: every one prints nothing and the function always returns 0.
  out_missing_arg="$(deploy_content_digest)"; rc_missing_arg=$?
  out_nonexistent="$(deploy_content_digest "$WORKDIR/does-not-exist-digest-xyz")"; rc_nonexistent=$?
  out_nongit="$(deploy_content_digest "$NONGIT_DIR")"; rc_nongit=$?
  if [[ -z "$out_missing_arg" && "$rc_missing_arg" -eq 0 ]]; then
    echo "LIBPASS digest: missing source_dir argument prints nothing, returns 0"
  else
    echo "LIBFAIL digest: missing argument expected empty output and rc=0, got output='$out_missing_arg' rc=$rc_missing_arg"
  fi
  if [[ -z "$out_nonexistent" && "$rc_nonexistent" -eq 0 ]]; then
    echo "LIBPASS digest: nonexistent source_dir prints nothing, returns 0"
  else
    echo "LIBFAIL digest: nonexistent source_dir expected empty output and rc=0, got output='$out_nonexistent' rc=$rc_nonexistent"
  fi
  if [[ -z "$out_nongit" && "$rc_nongit" -eq 0 ]]; then
    echo "LIBPASS digest: non-git source_dir prints nothing, returns 0"
  else
    echo "LIBFAIL digest: non-git source_dir expected empty output and rc=0, got output='$out_nongit' rc=$rc_nongit"
  fi
) > "$WORKDIR/digest-direct.out"

while IFS= read -r line; do
  case "$line" in
    LIBPASS*) common_test_pass "${line#LIBPASS }" ;;
    LIBFAIL*) common_test_fail "${line#LIBFAIL }" ;;
    *) : ;;
  esac
done < "$WORKDIR/digest-direct.out"

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

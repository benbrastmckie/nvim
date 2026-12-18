#!/usr/bin/env bash
# test-please-grant.sh - Fixture-driven regression suite for hooks/please-grant.sh (the
# UserPromptSubmit mint hook) and the forgery-rejection path in guard-git-push.sh.
#
# Same convention as test-guard-git-push.sh / test-guard-destructive-git.sh:
# pass()/fail()/info() helpers, PASSED/FAILED counters, mktemp -d workdirs, trap EXIT cleanup.
# PUSH_GRANT_KEY_PATH is overridden to a scratch location under this suite's own WORKDIR for
# every invocation -- this suite never touches the real key.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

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
  echo "ERROR: test-please-grant.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"
EXT_ROOT="$(common_test_ext_root "$REPO_ROOT")" || EXT_ROOT="$REPO_ROOT/agent-system/extensions"
# PHOOK is the moved subject (now owned by this same extension, git); GHOOK and LIB are the
# core-staying enforcement surfaces this suite reaches from its new home via the same
# deployed-path-first, $EXT_ROOT/core/... fallback shape.
PHOOK="$(common_test_resolve_subject "hooks/please-grant.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/hooks/please-grant.sh" \
  "$EXT_ROOT/git/hooks/please-grant.sh")" || exit 2
GHOOK="$(common_test_resolve_subject "hooks/guard-git-push.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/hooks/guard-git-push.sh" \
  "$EXT_ROOT/core/hooks/guard-git-push.sh")" || exit 2
LIB="$(common_test_resolve_subject "scripts/lib/push-grant-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/push-grant-lib.sh" \
  "$EXT_ROOT/core/scripts/lib/push-grant-lib.sh")" || exit 2

PASSED=0
FAILED=0


for f in "$PHOOK" "$GHOOK" "$LIB"; do
  [ -f "$f" ] || { echo "ERROR: expected file at $f" >&2; exit 1; }
done
command -v jq >/dev/null 2>&1 || { echo "ERROR: jq required" >&2; exit 1; }

common_test_workdir_init

export PUSH_GRANT_KEY_PATH="${WORKDIR}/push-grant.key"
export PUSH_GRANT_DIR="specs/.push-grant"

make_fixture() {
  local base repo bare
  base="$(mktemp -d -p "$WORKDIR")"
  repo="${base}/repo"
  bare="${base}/bare.git"
  git init -q --bare "$bare"
  git init -q "$repo"
  git -C "$repo" config user.email "test@example.com"
  git -C "$repo" config user.name "Test Suite"
  git -C "$repo" config init.defaultBranch master
  echo "line one" > "${repo}/tracked.txt"
  git -C "$repo" add tracked.txt
  git -C "$repo" commit -q -m "initial commit"
  git -C "$repo" remote add origin "$bare"
  git -C "$repo" checkout -q -b feature-x
  echo "$repo"
}

run_mint_in() {
  local repo="$1" prompt="$2" out
  out="$( cd "$repo" && jq -n --arg p "$prompt" '{prompt:$p}' | bash "$PHOOK" 2>&1 )"
  echo "$out"
}

grant_files_in() {
  find "${1}/specs/.push-grant" -maxdepth 1 -name "grant-*.kv" -type f 2>/dev/null
}

grant_count_in() {
  grant_files_in "$1" | wc -l | tr -d ' '
}

field_in() {
  local grant_file="$1" field="$2"
  grep -m1 "^${field}=" "$grant_file" 2>/dev/null | cut -d= -f2-
}

# =====================================================================
# Fixture self-check
# =====================================================================
self_repo="$(make_fixture)"
[ "$(git -C "$self_repo" rev-parse --abbrev-ref HEAD)" = "feature-x" ] \
  && common_test_pass "fixture self-check: non-default branch confirmed" \
  || common_test_fail "fixture self-check: expected feature-x"
rm -rf "$self_repo"

# =====================================================================
# Hook always exits 0 (never blocks the user's own prompt)
# =====================================================================
for prompt in "/please push origin feature-x" "/please gibberish nonsense" "unrelated text" "/please force push origin master" "what is git push"; do
  repo="$(make_fixture)"
  ( cd "$repo" && jq -n --arg p "$prompt" '{prompt:$p}' | bash "$PHOOK" ) >/dev/null 2>&1
  code=$?
  rm -rf "$repo"
  [ "$code" -eq 0 ] && common_test_pass "hook exit 0 for prompt: '$prompt'" || common_test_fail "hook exit 0 for prompt: '$prompt' -- got $code"
done

# =====================================================================
# Accepted push grammar forms mint exactly one grant with the right fields
# =====================================================================

assert_mint_fields() {
  local label="$1" prompt="$2" exp_action="$3" exp_remote="$4" exp_ref="$5" exp_force="$6"
  local repo grant_file n action remote ref force
  repo="$(make_fixture)"
  run_mint_in "$repo" "$prompt" >/dev/null
  n="$(grant_count_in "$repo")"
  if [ "$n" -ne 1 ]; then
    common_test_fail "$label: expected exactly 1 grant, got $n"
    rm -rf "$repo"
    return
  fi
  grant_file="$(grant_files_in "$repo" | head -n1)"
  action="$(field_in "$grant_file" ACTION_CLASS)"
  remote="$(field_in "$grant_file" REMOTE)"
  ref="$(field_in "$grant_file" REF)"
  force="$(field_in "$grant_file" FORCE)"
  rm -rf "$repo"
  if [ "$action" = "$exp_action" ] && [ "$remote" = "$exp_remote" ] && [ "$ref" = "$exp_ref" ] && [ "$force" = "$exp_force" ]; then
    common_test_pass "$label: minted exactly one grant with action=$action remote=$remote ref=$ref force=$force"
  else
    common_test_fail "$label: field mismatch -- expected action=$exp_action remote=$exp_remote ref=$exp_ref force=$exp_force, got action=$action remote=$remote ref=$ref force=$force"
  fi
}

assert_mint_fields "grammar: push <remote> <branch>" "/please push origin feature-x" push_branch origin feature-x 0
assert_mint_fields "grammar: push <branch> to <remote>" "/please push feature-x to origin" push_branch origin feature-x 0
assert_mint_fields "grammar: push tag <name> to <remote>" "/please push tag v1.0.0 to origin" push_tag origin "refs/tags/*" 0
assert_mint_fields "grammar: push <remote> <branch> --force-with-lease" "/please push origin feature-x --force-with-lease" push_branch origin feature-x lease

# =====================================================================
# Ambiguous/partial requests mint nothing and print the grammar
# =====================================================================
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please do the push thing")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ]; then
  common_test_pass "ambiguous request: no grant minted"
else
  common_test_fail "ambiguous request: expected 0 grants, got $n"
fi
case "$out" in
  *"could not parse"*"Accepted"*) common_test_pass "ambiguous request: stdout names the accepted grammar" ;;
  *) common_test_fail "ambiguous request: expected a grammar refusal on stdout, got: $out" ;;
esac

# =====================================================================
# A categorically-excluded request mints nothing
# =====================================================================
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please force push origin master")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "categorically-excluded request: no grant minted" || common_test_fail "categorically-excluded request: expected 0 grants, got $n"
case "$out" in
  *"refused"*) common_test_pass "categorically-excluded request: stdout states the refusal" ;;
  *) common_test_fail "categorically-excluded request: expected a refusal message, got: $out" ;;
esac

# =====================================================================
# A non-/please (and non-/merge, non-/tag, non-/pr) prompt mints nothing and produces NO output
# =====================================================================
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "what is git push")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "unrelated prompt: no grant minted" || common_test_fail "unrelated prompt: expected 0 grants, got $n"
[ "$out" = "{}" ] && common_test_pass "unrelated prompt: hook produced no extra stdout" || common_test_fail "unrelated prompt: expected bare '{}', got: $out"

# =====================================================================
# Agent-relay wrapper never matches the prefix (regression guard for the Phase 1 finding)
# =====================================================================
repo="$(make_fixture)"
wrapped='<agent-message from="some-agent">
/please push origin feature-x
</agent-message>'
out="$(run_mint_in "$repo" "$wrapped")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "agent-relay-wrapped text: no grant minted (startswith-anchored match holds)" || common_test_fail "agent-relay-wrapped text: expected 0 grants, got $n"

# =====================================================================
# Mint-source cases: /tag, /pr mint from repo state
# =====================================================================
assert_mint_fields "mint-source: /pr" "/pr" push_branch origin feature-x 0
assert_mint_fields "mint-source: /tag" "/tag" push_tag origin "refs/tags/*" 0

repo="$(make_fixture)"
run_mint_in "$repo" "/merge" >/dev/null
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "typed /merge mints no grant" || common_test_fail "typed /merge: expected 0 grants, got $n"

# =====================================================================
# At-most-one-live-grant: two mints leave exactly one grant file
# =====================================================================
repo="$(make_fixture)"
run_mint_in "$repo" "/please push origin feature-x" >/dev/null
run_mint_in "$repo" "/please push origin feature-x" >/dev/null
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 1 ] && common_test_pass "at-most-one-live-grant: two mints leave exactly 1 grant file" || common_test_fail "at-most-one-live-grant: expected 1, got $n"

# =====================================================================
# Ref-bound mint cases: a push_branch grant binds HEAD_SHA to the NAMED ref's own commit, not
# bare HEAD -- the mint-time half of the ref-bound-grant change.
# =====================================================================

# mint-side: an existing non-checked-out branch ("master", never checked out again after the
# fixture's initial checkout -b feature-x) binds to its OWN commit, not to feature-x's (HEAD).
# feature-x is advanced first so master's commit provably differs from HEAD's.
repo="$(make_fixture)"
echo "feature work" >> "${repo}/tracked.txt"
git -C "$repo" add tracked.txt
git -C "$repo" commit -q -m "feature-x advances past master"
master_sha="$(git -C "$repo" rev-parse refs/heads/master)"
head_sha="$(git -C "$repo" rev-parse HEAD)"
run_mint_in "$repo" "/please push origin master" >/dev/null
n="$(grant_count_in "$repo")"
grant_file="$(grant_files_in "$repo" | head -n1)"
bound_sha="$(field_in "$grant_file" HEAD_SHA)"
rm -rf "$repo"
if [ "$n" -eq 1 ] && [ "$bound_sha" = "$master_sha" ] && [ "$bound_sha" != "$head_sha" ]; then
  common_test_pass "ref-bound mint: /please push origin master (non-checked-out) binds HEAD_SHA to master's own commit, not HEAD"
else
  common_test_fail "ref-bound mint non-checked-out: expected exactly 1 grant bound to master=$master_sha (differs from HEAD=$head_sha), got n=$n bound=$bound_sha"
fi

# mint-side: a push_branch grant naming a branch that does not exist mints nothing (fail-closed
# -- refs/heads/<ref> does not resolve).
repo="$(make_fixture)"
run_mint_in "$repo" "/please push origin does-not-exist" >/dev/null
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "ref-bound mint: push_branch grant for a nonexistent branch mints nothing (fail-closed)" || common_test_fail "ref-bound mint nonexistent-branch: expected 0 grants, got $n"

# mint-side fail-closed: the pathological typed line naming the literal branch "HEAD" (the
# Risks table's detached-HEAD sentinel) mints nothing -- refs/heads/HEAD does not resolve.
repo="$(make_fixture)"
run_mint_in "$repo" "/please push HEAD to origin" >/dev/null
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "ref-bound mint: fail-closed -- a push_branch request naming the literal branch HEAD mints nothing" || common_test_fail "ref-bound mint REF=HEAD: expected 0 grants, got $n"

# mint-side regression: a grant for the checked-out branch still binds HEAD_SHA to HEAD
# (refs/heads/feature-x IS what HEAD resolves to while feature-x is checked out).
repo="$(make_fixture)"
head_sha2="$(git -C "$repo" rev-parse HEAD)"
run_mint_in "$repo" "/please push origin feature-x" >/dev/null
grant_file2="$(grant_files_in "$repo" | head -n1)"
bound_sha2="$(field_in "$grant_file2" HEAD_SHA)"
rm -rf "$repo"
[ "$bound_sha2" = "$head_sha2" ] && common_test_pass "ref-bound mint regression: a grant for the checked-out branch still binds HEAD_SHA to HEAD" || common_test_fail "ref-bound mint checked-out-branch regression: expected HEAD_SHA=$head_sha2, got $bound_sha2"

# =====================================================================
# Audit case: a mint appends exactly one push_grant_issued line with remote/ref/sha/force
# =====================================================================
repo="$(make_fixture)"
mkdir -p "${repo}/.claude/scripts/lib"
cp "$EXT_ROOT/core/scripts/events-append.sh" "${repo}/.claude/scripts/events-append.sh"
cp "$LIB" "${repo}/.claude/scripts/lib/push-grant-lib.sh"
cp "$EXT_ROOT/core/scripts/lib/common.sh" "${repo}/.claude/scripts/lib/common.sh"
cp "$EXT_ROOT/core/scripts/deploy-root-guard.sh" "${repo}/.claude/scripts/deploy-root-guard.sh"
chmod +x "${repo}/.claude/scripts/events-append.sh"
# please-grant.sh resolves its own lib path relative to its OWN location (hooks/../scripts/lib),
# so it still sources the real source-store lib, not the deployed copy above -- but
# pg_events_append_observable resolves events-append.sh via PG_SCRIPTS_DIR (also the source
# store). To exercise the real audit write without deploy-root-guard rejecting it, run the hook
# itself from a copy placed at a deployed-shaped path.
mkdir -p "${repo}/.claude/hooks"
cp "$PHOOK" "${repo}/.claude/hooks/please-grant.sh"
chmod +x "${repo}/.claude/hooks/please-grant.sh"
# The mint is now BUFFERED, not appended (see push-grant-lib.sh's pg_grant_mint): it must leave
# specs/ byte-identical (no specs/events.jsonl created, no new untracked path there) until a
# flush. Scoped to `-- specs` rather than the whole repo because the fixture scaffold above
# (.claude/scripts, .claude/hooks copies) is itself untracked and irrelevant to this assertion.
before_specs_status="$(cd "$repo" && git status --porcelain -- specs 2>/dev/null)"
( cd "$repo" && jq -n --arg p "/please push origin feature-x" '{prompt:$p}' | bash .claude/hooks/please-grant.sh ) >/dev/null 2>&1
after_specs_status="$(cd "$repo" && git status --porcelain -- specs 2>/dev/null)"
if [ "$before_specs_status" = "$after_specs_status" ]; then
  common_test_pass "audit: mint leaves specs/ git status unchanged (no synchronous events.jsonl dirt)"
else
  common_test_fail "audit: mint dirtied specs/ -- before=[$before_specs_status] after=[$after_specs_status]"
fi
# Drain the buffered record via the fixture's own deployed-shaped library copy (same copy
# please-grant.sh's deployed-shaped hook sourced above), so pg_audit_flush resolves
# events-append.sh the same way the mint itself did.
( cd "$repo" && bash -c 'source .claude/scripts/lib/push-grant-lib.sh && pg_audit_flush' ) >/dev/null 2>&1
events_line="$(tail -n1 "${repo}/specs/events.jsonl" 2>/dev/null)"
rm -rf "$repo"
case "$events_line" in
  *'"push_grant_issued"'*'"remote":"origin"'*'"ref":"feature-x"'*'"sha":"'*'"force":"0"'*)
    common_test_pass "audit: push_grant_issued event carries remote/ref/sha/force" ;;
  *)
    common_test_fail "audit: expected a push_grant_issued line with remote/ref/sha/force, got: $events_line" ;;
esac

# =====================================================================
# Regression: a /tag-shaped mint against a fixture whose specs/events.jsonl is ALREADY
# COMMITTED must leave the git tree byte-identical -- this is the direct pin for the originally
# reported failure (a /tag invocation in a repository that tracks specs/events.jsonl could
# never pass skill-tag's own clean-tree precondition, because the mint hook itself dirtied the
# tracked log ahead of the command body). Companion assertion from the SAME mint: the buffered
# record lands in the pending buffer, and specs/events.jsonl stays byte-identical to its
# committed state, until a flush.
# =====================================================================
repo="$(make_fixture)"
mkdir -p "${repo}/.claude/scripts/lib" "${repo}/.claude/hooks" "${repo}/specs"
cp "$EXT_ROOT/core/scripts/events-append.sh" "${repo}/.claude/scripts/events-append.sh"
cp "$LIB" "${repo}/.claude/scripts/lib/push-grant-lib.sh"
cp "$EXT_ROOT/core/scripts/lib/common.sh" "${repo}/.claude/scripts/lib/common.sh"
cp "$EXT_ROOT/core/scripts/deploy-root-guard.sh" "${repo}/.claude/scripts/deploy-root-guard.sh"
cp "$PHOOK" "${repo}/.claude/hooks/please-grant.sh"
chmod +x "${repo}/.claude/scripts/events-append.sh" "${repo}/.claude/hooks/please-grant.sh"
echo '{}' > "${repo}/specs/events.jsonl"
git -C "$repo" add .claude/scripts/events-append.sh .claude/scripts/lib/push-grant-lib.sh \
  .claude/scripts/lib/common.sh .claude/scripts/deploy-root-guard.sh \
  .claude/hooks/please-grant.sh specs/events.jsonl
git -C "$repo" commit -q -m "deployed-shaped scaffold with a committed specs/events.jsonl"
events_before="$(cat "${repo}/specs/events.jsonl")"
( cd "$repo" && jq -n --arg p "/tag --minor" '{prompt:$p}' | bash .claude/hooks/please-grant.sh ) >/dev/null 2>&1
porcelain_after="$(cd "$repo" && git status --porcelain)"
events_after="$(cat "${repo}/specs/events.jsonl")"
buffer_rel="$( ( cd "$repo" && bash -c 'source .claude/scripts/lib/push-grant-lib.sh && pg_audit_buffer_path' ) )"
buffer_abs="${repo}/${buffer_rel}"
if [ -z "$porcelain_after" ]; then
  common_test_pass "regression: /tag mint against a committed specs/events.jsonl leaves git status --porcelain empty"
else
  common_test_fail "regression: /tag mint dirtied the tree: $porcelain_after"
fi
if [ "$events_before" = "$events_after" ] && [ -s "$buffer_abs" ]; then
  common_test_pass "regression: buffered record lands in the pending buffer, specs/events.jsonl unchanged until flush"
else
  common_test_fail "regression: expected unchanged events.jsonl and a non-empty buffer, got events_before=[$events_before] events_after=[$events_after] buffer=[$buffer_abs]"
fi
rm -rf "$repo"

# =====================================================================
# Audit guarantee: a grant that is minted and then REVOKED still yields its push_grant_issued
# line after a flush -- the minted-but-unconsumed forensic case this task's audit guarantee
# depends on. pg_grant_revoke deletes only the live grant token; it must never touch the
# already-buffered audit record.
# =====================================================================
repo="$(make_fixture)"
mkdir -p "${repo}/.claude/scripts/lib" "${repo}/specs"
cp "$EXT_ROOT/core/scripts/events-append.sh" "${repo}/.claude/scripts/events-append.sh"
cp "$LIB" "${repo}/.claude/scripts/lib/push-grant-lib.sh"
cp "$EXT_ROOT/core/scripts/lib/common.sh" "${repo}/.claude/scripts/lib/common.sh"
cp "$EXT_ROOT/core/scripts/deploy-root-guard.sh" "${repo}/.claude/scripts/deploy-root-guard.sh"
chmod +x "${repo}/.claude/scripts/events-append.sh"
echo '{}' > "${repo}/specs/events.jsonl"
(
  cd "$repo" || exit 1
  source .claude/scripts/lib/push-grant-lib.sh
  sha="$(git rev-parse HEAD)"
  pg_grant_mint push_branch origin feature-x 0 "$sha" "x" please >/dev/null 2>&1
  pg_grant_revoke
  pg_audit_flush
) >/dev/null 2>&1
revoke_remaining="$(grant_count_in "$repo")"
events_line="$(tail -n1 "${repo}/specs/events.jsonl" 2>/dev/null)"
rm -rf "$repo"
if [ "$revoke_remaining" -eq 0 ]; then
  case "$events_line" in
    *'"push_grant_issued"'*)
      common_test_pass "audit guarantee: a minted-then-revoked grant's push_grant_issued record still reaches specs/events.jsonl after flush" ;;
    *)
      common_test_fail "audit guarantee: expected a push_grant_issued line after revoke+flush, got: $events_line" ;;
  esac
else
  common_test_fail "audit guarantee: expected the grant token to be gone after revoke, found $revoke_remaining remaining"
fi

# =====================================================================
# Forged-grant case: a syntactically perfect grant file with no valid HMAC is refused
# =====================================================================
repo="$(make_fixture)"
mkdir -p "${repo}/specs/.push-grant"
printf '*\n' > "${repo}/specs/.push-grant/.gitignore"
sha="$(git -C "$repo" rev-parse HEAD)"
cat > "${repo}/specs/.push-grant/grant-forged.kv" <<EOF
VERSION=1
TIMESTAMP=$(date -u +%s)
ACTION_CLASS=push_branch
REMOTE=origin
REF=feature-x
FORCE=0
HEAD_SHA=${sha}
REQUEST_TEXT=Zm9yZ2Vk
MINT_SOURCE=please
HMAC=0000000000000000000000000000000000000000000000000000000000000000
EOF
code="$( ( cd "$repo" && jq -n --arg c "git push origin feature-x" '{tool_name:"Bash", tool_input:{command:$c}}' | bash "$GHOOK" ) >/dev/null 2>/dev/null; echo $? )"
rm -rf "$repo"
[ "$code" -eq 2 ] && common_test_pass "forged grant: a syntactically perfect file with an invalid HMAC is refused" || common_test_fail "forged grant: expected exit 2, got $code"

# =====================================================================
# Cross-repository mint-side cases: --repo-dir <path> binds TARGET_REPO into the minted grant.
# NOTE: PHOOK resolves deploy-tree-first (see this file's own header), so -- exactly like every
# other case in this suite -- these cases become a true read of the --repo-dir mint path only
# AFTER the redeploy phase regenerates the deployed hook; pre-redeploy they exercise the stale
# deployed copy, same as the rest of this file. Deferred by name to Phase 7, same precedent.
# =====================================================================

# make_nested_repo <outer> -- creates a git repository nested inside <outer>'s own working
# tree (mirroring a vendored checkout), with a checked-out "feature-x" branch (the SAME name
# the mint hook's HEAD_SHA resolution needs to succeed against), and echoes its path.
make_nested_repo() {
  local outer="$1" inner
  inner="${outer}/vendored/inner"
  mkdir -p "$inner"
  git init -q "$inner"
  git -C "$inner" config user.email "test@example.com"
  git -C "$inner" config user.name "Test Suite"
  git -C "$inner" commit -q --allow-empty -m "inner init"
  git -C "$inner" checkout -q -b feature-x
  echo "$inner"
}

# (1) a well-formed --repo-dir clause mints exactly one grant whose TARGET_REPO is the resolved
# absolute toplevel of the named path.
repo="$(make_fixture)"
inner="$(make_nested_repo "$repo")"
run_mint_in "$repo" "/please push origin feature-x --repo-dir ${inner}" >/dev/null
n="$(grant_count_in "$repo")"
grant_file="$(grant_files_in "$repo" | head -n1)"
target_repo_field="$(field_in "$grant_file" TARGET_REPO)"
rm -rf "$repo"
if [ "$n" -eq 1 ] && [ "$target_repo_field" = "$inner" ]; then
  common_test_pass "cross-repo mint: a well-formed --repo-dir clause mints exactly one grant whose TARGET_REPO is the resolved absolute toplevel"
else
  common_test_fail "cross-repo mint: expected n=1 TARGET_REPO=$inner, got n=$n TARGET_REPO=$target_repo_field"
fi

# (2) --repo-dir naming a path that is NOT nested inside the invocation repository's working
# tree mints nothing.
repo="$(make_fixture)"
sibling="$(mktemp -d -p "$WORKDIR")"
git init -q "$sibling"
git -C "$sibling" config user.email "test@example.com"; git -C "$sibling" config user.name "Test Suite"
git -C "$sibling" commit -q --allow-empty -m "sibling init"
run_mint_in "$repo" "/please push origin feature-x --repo-dir ${sibling}" >/dev/null
n="$(grant_count_in "$repo")"
rm -rf "$repo" "$sibling"
[ "$n" -eq 0 ] && common_test_pass "cross-repo mint: --repo-dir naming a non-nested path mints nothing" \
  || common_test_fail "cross-repo mint: non-nested path expected 0 grants, got $n"

# (3) --repo-dir naming a non-repository mints nothing.
repo="$(make_fixture)"
run_mint_in "$repo" "/please push origin feature-x --repo-dir ${repo}/nonexistent-path-xyz" >/dev/null
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "cross-repo mint: --repo-dir naming a non-repository mints nothing" \
  || common_test_fail "cross-repo mint: non-repository path expected 0 grants, got $n"

# (4) the clause combined with push tag / review / a destructive form mints nothing.
repo="$(make_fixture)"
inner="$(make_nested_repo "$repo")"
run_mint_in "$repo" "/please push tag v1.0.0 to origin --repo-dir ${inner}" >/dev/null
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "cross-repo mint: --repo-dir combined with 'push tag' mints nothing" \
  || common_test_fail "cross-repo mint: push-tag+repo-dir expected 0 grants, got $n"

repo="$(make_fixture)"
inner="$(make_nested_repo "$repo")"
run_mint_in "$repo" "/please review foo/bar 1 --repo-dir ${inner}" >/dev/null
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "cross-repo mint: --repo-dir combined with 'review' mints nothing" \
  || common_test_fail "cross-repo mint: review+repo-dir expected 0 grants, got $n"

repo="$(make_fixture)"
inner="$(make_nested_repo "$repo")"
run_mint_in "$repo" "/please git reset --hard --repo-dir ${inner}" >/dev/null
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "cross-repo mint: --repo-dir combined with a destructive form mints nothing" \
  || common_test_fail "cross-repo mint: destructive+repo-dir expected 0 grants, got $n"

# (5) the clause given twice mints nothing (ambiguous).
repo="$(make_fixture)"
inner="$(make_nested_repo "$repo")"
run_mint_in "$repo" "/please push origin feature-x --repo-dir ${inner} --repo-dir ${inner}" >/dev/null
n="$(grant_count_in "$repo")"
rm -rf "$repo"
[ "$n" -eq 0 ] && common_test_pass "cross-repo mint: --repo-dir given twice mints nothing" \
  || common_test_fail "cross-repo mint: duplicate --repo-dir expected 0 grants, got $n"

# (6) the no-clause path still mints a (same-repo) sentinel grant -- regression against the
# default path.
repo="$(make_fixture)"
run_mint_in "$repo" "/please push origin feature-x" >/dev/null
n="$(grant_count_in "$repo")"
grant_file="$(grant_files_in "$repo" | head -n1)"
target_repo_field="$(field_in "$grant_file" TARGET_REPO)"
rm -rf "$repo"
if [ "$n" -eq 1 ] && [ "$target_repo_field" = "(same-repo)" ]; then
  common_test_pass "cross-repo mint: the no-clause path still mints a (same-repo) sentinel grant"
else
  common_test_fail "cross-repo mint: no-clause path expected n=1 TARGET_REPO=(same-repo), got n=$n TARGET_REPO=$target_repo_field"
fi

# =====================================================================
# Merge and remote-write forms: mint cases. --admin is deliberately NOT part of this grammar
# (an execution-time decision guard-gh-write.sh itself makes live, never a mint-time request).
# =====================================================================

# (1) merge: number + --repo mints exactly one merge grant, FORCE defaulting to "merge".
repo="$(make_fixture)"
run_mint_in "$repo" "/please merge 42 --repo acme/widgets" >/dev/null
n="$(grant_count_in "$repo")"
grant_file="$(grant_files_in "$repo" | head -n1)"
merge_class="$(field_in "$grant_file" ACTION_CLASS)"
merge_remote="$(field_in "$grant_file" REMOTE)"
merge_ref="$(field_in "$grant_file" REF)"
merge_force="$(field_in "$grant_file" FORCE)"
rm -rf "$repo"
if [ "$n" -eq 1 ] && [ "$merge_class" = "merge" ] && [ "$merge_remote" = "acme/widgets" ] && [ "$merge_ref" = "42" ] && [ "$merge_force" = "merge" ]; then
  common_test_pass "merge mint: 'merge <n> --repo <slug>' mints one merge grant, method defaulting to 'merge'"
else
  common_test_fail "merge mint: expected n=1 class=merge remote=acme/widgets ref=42 force=merge, got n=$n class=$merge_class remote=$merge_remote ref=$merge_ref force=$merge_force"
fi

# (2) merge: --method is honored.
repo="$(make_fixture)"
run_mint_in "$repo" "/please merge 42 --repo acme/widgets --method squash" >/dev/null
grant_file="$(grant_files_in "$repo" | head -n1)"
merge_force="$(field_in "$grant_file" FORCE)"
rm -rf "$repo"
[ "$merge_force" = "squash" ] && common_test_pass "merge mint: --method squash is honored in the grant's FORCE field" \
  || common_test_fail "merge mint: expected FORCE=squash, got $merge_force"

# (3) merge: --admin is not part of the grammar -- present or absent, the mint result is
#     unaffected (the grant carries no admin bit at all).
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please merge 42 --repo acme/widgets --admin")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ]; then
  common_test_pass "merge mint: an unrecognized trailing token ('--admin') is not part of this grammar and mints nothing"
else
  common_test_fail "merge mint: expected 0 grants for an unrecognized trailing token, got n=$n"
fi

# (4) base_retarget: composite REF encodes "<number>:<base-branch>".
repo="$(make_fixture)"
run_mint_in "$repo" "/please retarget 42 to develop --repo acme/widgets" >/dev/null
n="$(grant_count_in "$repo")"
grant_file="$(grant_files_in "$repo" | head -n1)"
retarget_class="$(field_in "$grant_file" ACTION_CLASS)"
retarget_ref="$(field_in "$grant_file" REF)"
rm -rf "$repo"
if [ "$n" -eq 1 ] && [ "$retarget_class" = "base_retarget" ] && [ "$retarget_ref" = "42:develop" ]; then
  common_test_pass "base_retarget mint: 'retarget <n> to <base> --repo <slug>' mints one grant with composite REF"
else
  common_test_fail "base_retarget mint: expected n=1 class=base_retarget ref=42:develop, got n=$n class=$retarget_class ref=$retarget_ref"
fi

# (5) delete_merged_branch: REF is the branch name itself, no PR number involved.
repo="$(make_fixture)"
run_mint_in "$repo" "/please delete remote branch feature-old --repo acme/widgets" >/dev/null
n="$(grant_count_in "$repo")"
grant_file="$(grant_files_in "$repo" | head -n1)"
delbr_class="$(field_in "$grant_file" ACTION_CLASS)"
delbr_ref="$(field_in "$grant_file" REF)"
rm -rf "$repo"
if [ "$n" -eq 1 ] && [ "$delbr_class" = "delete_merged_branch" ] && [ "$delbr_ref" = "feature-old" ]; then
  common_test_pass "delete_merged_branch mint: 'delete remote branch <name> --repo <slug>' mints one grant"
else
  common_test_fail "delete_merged_branch mint: expected n=1 class=delete_merged_branch ref=feature-old, got n=$n class=$delbr_class ref=$delbr_ref"
fi

# (6) close_without_merging.
repo="$(make_fixture)"
run_mint_in "$repo" "/please close 99 --repo acme/widgets" >/dev/null
n="$(grant_count_in "$repo")"
grant_file="$(grant_files_in "$repo" | head -n1)"
close_class="$(field_in "$grant_file" ACTION_CLASS)"
close_ref="$(field_in "$grant_file" REF)"
rm -rf "$repo"
if [ "$n" -eq 1 ] && [ "$close_class" = "close_without_merging" ] && [ "$close_ref" = "99" ]; then
  common_test_pass "close_without_merging mint: 'close <n> --repo <slug>' mints one grant"
else
  common_test_fail "close_without_merging mint: expected n=1 class=close_without_merging ref=99, got n=$n class=$close_class ref=$close_ref"
fi

# =====================================================================
# Open git_command class (Phase 2): reached only after every specific push/review/destructive
# form above has failed to match; requires the literal "git " prefix (narrower than every other
# form's bare-form tolerance, deliberately, since the open class is scoped to git subcommands
# only); the never-list is enforced mechanically before mint; ARGV is bound to the
# canonicalized request text.
# =====================================================================

# (1) an arbitrary git subcommand no other form recognises mints exactly one git_command grant,
#     with ARGV decoding to the canonicalized request text.
repo="$(make_fixture)"
run_mint_in "$repo" "/please git branch -D some-branch" >/dev/null
n="$(grant_count_in "$repo")"
grant_file="$(grant_files_in "$repo" | head -n1)"
open_action_class="$(field_in "$grant_file" ACTION_CLASS)"
open_argv_b64="$(field_in "$grant_file" ARGV)"
open_argv_decoded="$(printf '%s' "$open_argv_b64" | base64 -d 2>/dev/null)"
rm -rf "$repo"
if [ "$n" -eq 1 ] && [ "$open_action_class" = "git_command" ] && [ "$open_argv_decoded" = "branch -D some-branch" ]; then
  common_test_pass "open class: an arbitrary git subcommand mints one git_command grant with ARGV bound to the canonicalized text"
else
  common_test_fail "open class: expected n=1 ACTION_CLASS=git_command ARGV='branch -D some-branch', got n=$n ACTION_CLASS=$open_action_class ARGV='$open_argv_decoded'"
fi

# (2) the same request WITHOUT the literal "git " prefix does NOT match the open arm -- it falls
#     through to the unparseable refusal, deliberately narrower than every other form.
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please branch -D some-branch")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -q "could not parse"; then
  common_test_pass "open class: omitting the literal 'git ' prefix does not match the open arm (mints nothing, unparseable refusal)"
else
  common_test_fail "open class: expected 0 grants and an unparseable refusal, got n=$n out='$out'"
fi

# (3) never-list: credential/secret access mints nothing.
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please git show HEAD:.env")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -qi "credential or secret"; then
  common_test_pass "open class never-list: credential/secret access ('.env') mints nothing"
else
  common_test_fail "open class never-list: expected 0 grants and a credential/secret refusal, got n=$n out='$out'"
fi

# (4) never-list: .git internals mints nothing.
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please git log .git/hooks/pre-commit")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -qi "\.git internals"; then
  common_test_pass "open class never-list: a .git/ internals reference mints nothing"
else
  common_test_fail "open class never-list: expected 0 grants and a .git-internals refusal, got n=$n out='$out'"
fi

# (5) never-list: a reference to the push-grant store itself mints nothing.
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please git show HEAD:specs/.push-grant/foo")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -qi "push-grant store"; then
  common_test_pass "open class never-list: a reference to the push-grant store mints nothing"
else
  common_test_fail "open class never-list: expected 0 grants and a push-grant-store refusal, got n=$n out='$out'"
fi

# (6) never-list: an absolute path outside this repository's working tree mints nothing.
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please git add /etc/passwd")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -qi "outside this repository"; then
  common_test_pass "open class never-list: an absolute path outside this repository's working tree mints nothing"
else
  common_test_fail "open class never-list: expected 0 grants and an outside-repository refusal, got n=$n out='$out'"
fi

# (7) --repo-dir has no meaning for the open class and is refused, same as every destructive
#     form -- ACTION_CLASS=git_command is never push_branch.
repo="$(make_fixture)"
inner="$(make_nested_repo "$repo")"
out="$(run_mint_in "$repo" "/please git log --repo-dir ${inner}")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -q -- "--repo-dir is only meaningful for a push_branch request"; then
  common_test_pass "open class: --repo-dir is refused (no target-repository meaning for git_command)"
else
  common_test_fail "open class: expected 0 grants and the --repo-dir refusal, got n=$n out='$out'"
fi

# (8) the never-list runs BEFORE the open-class ARGV-canonicalization match would even occur --
#     a never-listed command whose canonicalized form would otherwise collide with case (1)'s
#     own bound ARGV still mints nothing (no accidental grant reuse across cases; each case
#     above uses its own fresh fixture, this case only re-confirms the ordering within one call).
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please git branch -D some-branch --repo-dir /not/contained")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ]; then
  common_test_pass "open class: --repo-dir clause on an open-class request is stripped by the shared --repo-dir parser and still refused for not being push_branch"
else
  common_test_fail "open class: expected 0 grants, got n=$n out='$out'"
fi

# =====================================================================
# Non-git open class: task_status_write (the privileged-operation grant class). The FIRST
# non-git PG_ACTION_CLASSES member: reached only after every specific push/review/destructive
# form AND the open git_command arm above have already failed to match (disjoint "task-status "
# prefix); bound to the exact update-task-status.sh invocation argv via the SAME
# pg_argv_canonicalize + base64 ARGV mechanism git_command already uses; the never-list is
# enforced mechanically before mint, identically to the open git_command arm.
# =====================================================================

# (1) a task-status invocation mints exactly one task_status_write grant, with ARGV decoding to
#     the canonicalized request text (no leading "git " strip applies here -- there is none).
repo="$(make_fixture)"
run_mint_in "$repo" "/please task-status update-task-status.sh postflight 845 implement sess_test123" >/dev/null
n="$(grant_count_in "$repo")"
grant_file="$(grant_files_in "$repo" | head -n1)"
tsw_action_class="$(field_in "$grant_file" ACTION_CLASS)"
tsw_argv_b64="$(field_in "$grant_file" ARGV)"
tsw_argv_decoded="$(printf '%s' "$tsw_argv_b64" | base64 -d 2>/dev/null)"
rm -rf "$repo"
if [ "$n" -eq 1 ] && [ "$tsw_action_class" = "task_status_write" ] && [ "$tsw_argv_decoded" = "update-task-status.sh postflight 845 implement sess_test123" ]; then
  common_test_pass "task_status_write: a task-status invocation mints one task_status_write grant with ARGV bound to the canonicalized text"
else
  common_test_fail "task_status_write: expected n=1 ACTION_CLASS=task_status_write ARGV='update-task-status.sh postflight 845 implement sess_test123', got n=$n ACTION_CLASS=$tsw_action_class ARGV='$tsw_argv_decoded'"
fi

# (2) the same request WITHOUT the literal "task-status " prefix does NOT match this arm (and
#     does not match the git_command arm either, since it has no "git " prefix) -- falls through
#     to the unparseable refusal.
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please update-task-status.sh postflight 845 implement sess_test123")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -q "could not parse"; then
  common_test_pass "task_status_write: omitting the literal 'task-status ' prefix does not match this arm (mints nothing, unparseable refusal)"
else
  common_test_fail "task_status_write: expected 0 grants and an unparseable refusal, got n=$n out='$out'"
fi

# (3) never-list: credential/secret access mints nothing.
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please task-status cat .env")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -qi "credential or secret"; then
  common_test_pass "task_status_write never-list: credential/secret access ('.env') mints nothing"
else
  common_test_fail "task_status_write never-list: expected 0 grants and a credential/secret refusal, got n=$n out='$out'"
fi

# (4) never-list: a reference to the push-grant store itself mints nothing.
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please task-status cat specs/.push-grant/foo")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -qi "push-grant store"; then
  common_test_pass "task_status_write never-list: a reference to the push-grant store mints nothing"
else
  common_test_fail "task_status_write never-list: expected 0 grants and a push-grant-store refusal, got n=$n out='$out'"
fi

# (5) never-list: an absolute path outside this repository's working tree mints nothing.
repo="$(make_fixture)"
out="$(run_mint_in "$repo" "/please task-status cat /etc/passwd")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -qi "outside this repository"; then
  common_test_pass "task_status_write never-list: an absolute path outside this repository's working tree mints nothing"
else
  common_test_fail "task_status_write never-list: expected 0 grants and an outside-repository refusal, got n=$n out='$out'"
fi

# (6) --repo-dir has no meaning for this class either and is refused, same as the open
#     git_command class -- ACTION_CLASS=task_status_write is never push_branch.
repo="$(make_fixture)"
inner="$(make_nested_repo "$repo")"
out="$(run_mint_in "$repo" "/please task-status update-task-status.sh postflight 845 implement sess_test123 --repo-dir ${inner}")"
n="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$n" -eq 0 ] && printf '%s' "$out" | grep -q -- "--repo-dir is only meaningful for a push_branch request"; then
  common_test_pass "task_status_write: --repo-dir is refused (no target-repository meaning for task_status_write)"
else
  common_test_fail "task_status_write: expected 0 grants and the --repo-dir refusal, got n=$n out='$out'"
fi

# (7) tamper guard unreachable: a minted task_status_write grant is never consumed by
#     guard-git-push.sh's own git_command check (which defaults pg_grant_consume_argv's action
#     class to "git_command") even when the executed text happens to equal the bound ARGV
#     byte-for-byte -- ACTION_CLASS mismatch, no cross-class consumption. guard-git-push.sh exits
#     0 regardless (the command has no push-shaped segments, so it short-circuits before any
#     grant lookup at all -- see its own `[ -n "$PUSH_SEGMENTS" ] || exit 0` line); the real
#     assertion is that the grant count is UNCHANGED (still 1, not deleted-on-use) afterward.
repo="$(make_fixture)"
run_mint_in "$repo" "/please task-status update-task-status.sh postflight 845 implement sess_test123" >/dev/null
tg_before="$(grant_count_in "$repo")"
( cd "$repo" && jq -n --arg c "update-task-status.sh postflight 845 implement sess_test123" '{tool_name:"Bash", tool_input:{command:$c}}' | bash "$GHOOK" ) >/dev/null 2>&1
tg_after="$(grant_count_in "$repo")"
rm -rf "$repo"
if [ "$tg_before" -eq 1 ] && [ "$tg_after" -eq 1 ]; then
  common_test_pass "task_status_write: guard-git-push.sh's own git_command-default consume path never cross-consumes a task_status_write grant (grant count unchanged)"
else
  common_test_fail "task_status_write: expected before=1 after=1 (grant count unchanged), got before=$tg_before after=$tg_after"
fi

# =====================================================================
# Single-root grant-store resolution (Phase 1): pg_grant_dir()'s DEFAULT now anchors on a
# single root (push-grant-lib.sh's pg_project_root, resolved from the library's own file
# location, never CWD). deployify_hook_fixture copies please-grant.sh + guard-git-push.sh +
# push-grant-lib.sh + common.sh into the OUTER fixture's own .claude/ tree, mirroring how the
# real deployed .claude/ tree never moves even when the invoking shell's CWD does -- so minting
# with CWD=outer and consuming with CWD=inner (a nested package repository created via
# make_nested_repo, its own git work tree) still resolve PG_LIB_DIR to the SAME absolute
# ${outer}/.claude/scripts/lib, and the single root agrees either way. PUSH_GRANT_DIR is
# unset only inside each subshell below -- this suite's own global override
# (`export PUSH_GRANT_DIR="specs/.push-grant"`, set near the top of this file) is left
# untouched for every other case.
# =====================================================================
deployify_hook_fixture() {
  local repo="$1"
  mkdir -p "${repo}/.claude/hooks" "${repo}/.claude/scripts/lib"
  cp "$PHOOK" "${repo}/.claude/hooks/please-grant.sh"
  cp "$GHOOK" "${repo}/.claude/hooks/guard-git-push.sh"
  cp "$LIB" "${repo}/.claude/scripts/lib/push-grant-lib.sh"
  cp "$COMMON_SH" "${repo}/.claude/scripts/lib/common.sh"
  chmod +x "${repo}/.claude/hooks/please-grant.sh" "${repo}/.claude/hooks/guard-git-push.sh"
}

# make_nested_repo_same_sha <outer> -- like make_nested_repo, but the inner repository's
# feature-x is fetched from <outer> so it resolves to the EXACT same commit object (not merely
# an equal-looking one) -- required here because guard-git-push.sh's consume path re-resolves
# HEAD_SHA from ITS OWN cwd (the inner repository) and must match the HEAD_SHA please-grant.sh
# bound at mint time from the outer repository's own feature-x. Mirrors
# test-guard-git-push.sh's make_nested_fixture same_sha=1 branch.
make_nested_repo_same_sha() {
  local outer="$1" inner same_commit
  inner="${outer}/vendored/inner"
  mkdir -p "$inner"
  git init -q "$inner"
  git -C "$inner" config user.email "test@example.com"
  git -C "$inner" config user.name "Test Suite"
  git -C "$inner" fetch -q "$outer" "feature-x:refs/heads/__outer_copy__" 2>/dev/null
  same_commit="$(git -C "$inner" rev-parse refs/heads/__outer_copy__)"
  git -C "$inner" update-ref refs/heads/feature-x "$same_commit"
  git -C "$inner" branch -D __outer_copy__ >/dev/null 2>&1
  git -C "$inner" checkout -q feature-x
  echo "$inner"
}

# (default) mint with CWD=outer via the fixture-local please-grant.sh copy, consume with
# CWD=inner via the fixture-local guard-git-push.sh copy, PUSH_GRANT_DIR unset throughout.
sr_repo="$(make_fixture)"
sr_inner="$(make_nested_repo_same_sha "$sr_repo")"
deployify_hook_fixture "$sr_repo"
( cd "$sr_repo" && unset PUSH_GRANT_DIR && jq -n --arg p "/please push origin feature-x" '{prompt:$p}' | bash "${sr_repo}/.claude/hooks/please-grant.sh" ) >/dev/null 2>&1
sr_mint_count="$(grant_files_in "$sr_repo" | wc -l | tr -d ' ')"
sr_consume_code="$( ( cd "$sr_inner" && unset PUSH_GRANT_DIR && jq -n --arg c "git push origin feature-x" '{tool_name:"Bash", tool_input:{command:$c}}' | bash "${sr_repo}/.claude/hooks/guard-git-push.sh" ) >/dev/null 2>&1; echo $? )"
sr_remaining="$(grant_files_in "$sr_repo" | wc -l | tr -d ' ')"
rm -rf "$sr_repo"
if [ "$sr_mint_count" -eq 1 ] && [ "$sr_consume_code" -eq 0 ] && [ "$sr_remaining" -eq 0 ]; then
  common_test_pass "single-root (default): mint from the invocation root and consume from a nested package repository agree on the same grant store"
else
  common_test_fail "single-root (default): expected mint_count=1 consume_code=0 remaining=0, got mint_count=$sr_mint_count consume_code=$sr_consume_code remaining=$sr_remaining"
fi

# (override still wins) PUSH_GRANT_DIR explicitly set to the pre-existing CWD-relative
# override -- mint-in-outer and consume-in-inner correctly DISAGREE (different directories),
# exactly the pre-existing precedent behavior.
sr2_repo="$(make_fixture)"
sr2_inner="$(make_nested_repo_same_sha "$sr2_repo")"
deployify_hook_fixture "$sr2_repo"
( cd "$sr2_repo" && export PUSH_GRANT_DIR="specs/.push-grant" && jq -n --arg p "/please push origin feature-x" '{prompt:$p}' | bash "${sr2_repo}/.claude/hooks/please-grant.sh" ) >/dev/null 2>&1
sr2_mint_count="$(grant_files_in "$sr2_repo" | wc -l | tr -d ' ')"
sr2_consume_code="$( ( cd "$sr2_inner" && export PUSH_GRANT_DIR="specs/.push-grant" && jq -n --arg c "git push origin feature-x" '{tool_name:"Bash", tool_input:{command:$c}}' | bash "${sr2_repo}/.claude/hooks/guard-git-push.sh" ) >/dev/null 2>&1; echo $? )"
rm -rf "$sr2_repo"
if [ "$sr2_mint_count" -eq 1 ] && [ "$sr2_consume_code" -eq 2 ]; then
  common_test_pass "single-root (override still wins): the CWD-relative PUSH_GRANT_DIR override still disagrees between outer mint and inner consume"
else
  common_test_fail "single-root (override still wins): expected mint_count=1 consume_code=2, got mint_count=$sr2_mint_count consume_code=$sr2_consume_code"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi

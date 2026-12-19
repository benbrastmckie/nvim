#!/usr/bin/env bash
# test-recap-session-stop.sh - Regression suite for hooks/recap-session-stop.sh, the Stop hook
# that files a NON-orchestration recap at the end of an ordinary Claude Code turn that changed
# files, so /recap and the Neovim <C-q> keymap have something current to say in a session that
# was never an /orchestrate run.
#
# Structural model: test-orchestrate-recap.sh's isolated-sandbox shape (common_test_repo_root,
# common_test_resolve_subject/common_test_declare_subject source-store-first resolution, a fresh
# <scratch>/.claude/scripts/{...} deploy-shaped tree per case so deploy-root-guard.sh's
# structural check passes without a real deploy), plus test-orchestrate-conclusion-backstop.sh's
# synthetic-Stop-payload-on-stdin technique.
#
# DIVERGENCE from both precedents: each sandbox is a REAL git repository (git init + one empty
# commit). The hook's change gate is a tree fingerprint built from `git rev-parse HEAD` and
# `git status --porcelain`, so a non-git scratch dir would make every case's fingerprint the
# same constant and the "tree changed between stops" case untestable.
#
# ISOLATION CONTRACT: every case builds a fresh scratch sandbox under mktemp -d with its own
# .claude/{scripts,hooks}/ and specs/ tree, and runs the hook with cwd and CLAUDE_PROJECT_DIR
# both set to that sandbox. No case reads or writes the real specs/ directory.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (the
# SUT or a hard dependency was not found).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

DEPLOY_SCRIPTS_SRC="$REPO_ROOT/.claude/scripts"
SOURCE_STORE_SCRIPTS="$REPO_ROOT/agent-system/extensions/core/scripts"
DEPLOY_HOOKS_SRC="$REPO_ROOT/.claude/hooks"
SOURCE_STORE_HOOKS="$REPO_ROOT/agent-system/extensions/core/hooks"

resolve_script() {
  common_test_resolve_subject "$1" "deploy-tree-first" "$DEPLOY_SCRIPTS_SRC/$2" "$SOURCE_STORE_SCRIPTS/$2"
}

SUT="$(common_test_resolve_subject "recap-session-stop.sh" "deploy-tree-first" \
  "$DEPLOY_HOOKS_SRC/recap-session-stop.sh" "$SOURCE_STORE_HOOKS/recap-session-stop.sh")" || exit 2
common_test_declare_subject "$SUT"
RECAP_SRC="$(resolve_script "orchestrate-recap.sh" "orchestrate-recap.sh")" || exit 2
common_test_declare_subject "$RECAP_SRC"
GUARD_SRC="$(resolve_script "deploy-root-guard.sh" "deploy-root-guard.sh")" || exit 2
common_test_declare_subject "$GUARD_SRC"
COMMON_SRC="$(resolve_script "lib/common.sh" "lib/common.sh")" || exit 2
common_test_declare_subject "$COMMON_SRC"
RUNTIME_PATTERNS_SRC="$(resolve_script "lib/runtime-file-patterns.sh" "lib/runtime-file-patterns.sh")" || exit 2
common_test_declare_subject "$RUNTIME_PATTERNS_SRC"

for dep in jq git; do
  if ! command -v "$dep" >/dev/null 2>&1; then
    echo "ERROR: $dep is required by this suite and is not on PATH" >&2
    exit 2
  fi
done

PASSED=0
FAILED=0

TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# Transcripts live OUTSIDE every sandbox, mirroring reality (Claude Code keeps them under
# ~/.claude/projects/, never in the repository). Writing a fixture transcript inside the sandbox
# would itself dirty the working tree and so defeat the very unchanged-tree gate Case 3 asserts.
T_DIR="$TOP_WORKDIR/transcripts"
mkdir -p "$T_DIR"

# ─── Harness helpers ────────────────────────────────────────────────────────────────────────

# build_sandbox -- an isolated deploy-shaped tree that is also a real git repo. Echoes its root.
build_sandbox() {
  local scratch
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" "$scratch/.claude/hooks" "$scratch/specs/.orchestration"
  cp "$RECAP_SRC" "$scratch/.claude/scripts/orchestrate-recap.sh"
  cp "$GUARD_SRC" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$COMMON_SRC" "$scratch/.claude/scripts/lib/common.sh"
  cp "$RUNTIME_PATTERNS_SRC" "$scratch/.claude/scripts/lib/runtime-file-patterns.sh"
  cp "$SUT" "$scratch/.claude/hooks/recap-session-stop.sh"
  chmod +x "$scratch"/.claude/scripts/*.sh "$scratch"/.claude/hooks/*.sh
  git -C "$scratch" init -q 2>/dev/null
  git -C "$scratch" -c user.email=t@example.invalid -c user.name=t \
    commit -q --allow-empty -m init 2>/dev/null
  echo "$scratch"
}

# write_transcript <path> <mutating:true|false> <final assistant text>
# Builds a two-turn JSONL transcript whose LAST turn is: a user prompt, optionally an
# assistant Bash tool_use plus its tool_result, then a final assistant text block.
write_transcript() {
  local path="$1" mutating="$2" text="$3"
  : > "$path"
  jq -cn '{type: "user", message: {role: "user", content: "do the thing"}}' >> "$path"
  if [ "$mutating" = "true" ]; then
    jq -cn '{type: "assistant", message: {role: "assistant", content: [
      {type: "text", text: "Working."},
      {type: "tool_use", name: "Bash", id: "t1", input: {command: "sed -i s/a/b/ f.txt"}}]}}' >> "$path"
    jq -cn '{type: "user", message: {role: "user", content: [
      {type: "tool_result", tool_use_id: "t1", content: "ok"}]}}' >> "$path"
  fi
  jq -cn --arg t "$text" '{type: "assistant", message: {role: "assistant", content: [
    {type: "text", text: $t}]}}' >> "$path"
}

# run_hook <scratch> <cc_session_id> <transcript_path> [stop_hook_active]
# Runs the hook as a real subprocess with cwd AND CLAUDE_PROJECT_DIR set to the sandbox.
# Echoes stdout; the caller reads $? for the exit status.
run_hook() {
  local scratch="$1" cc_sid="$2" transcript="$3" sha="${4:-false}"
  ( cd "$scratch" && jq -n --arg sid "$cc_sid" --arg tp "$transcript" --argjson sha "$sha" \
      '{session_id: $sid, transcript_path: $tp, stop_hook_active: $sha}' \
    | CLAUDE_PROJECT_DIR="$scratch" bash "$scratch/.claude/hooks/recap-session-stop.sh" 2>/dev/null )
}

recap_file() { echo "$1/specs/.orchestration/.session-recap-$2.json"; }

# =====================================================================
# Case 1: happy path -- a mutating turn files a recap whose text is the final assistant message
# stripped of fenced code and markdown, with a tree_fingerprint recorded, and prints {} exit 0.
# =====================================================================
S1="$(build_sandbox)"
write_transcript "$T_DIR/c1.jsonl" true 'Fixed the resolver in `lua/x.lua`.

```lua
local M = {}
```

- Added **a guard** for the nil case, and [a link](http://example.invalid) too.'
OUT1="$(run_hook "$S1" "cc_case1" "$T_DIR/c1.jsonl")"
RC1=$?
F1="$(recap_file "$S1" "cc_case1")"
TEXT1="$(jq -r '.text' "$F1" 2>/dev/null)"
if [ "$RC1" -eq 0 ] && [ "$OUT1" = "{}" ] && [ -f "$F1" ] \
  && [ "$(jq -r '.tree_fingerprint // empty' "$F1")" != "" ] \
  && [ "${TEXT1#*local M}" = "$TEXT1" ] \
  && [ "${TEXT1#*\`}" = "$TEXT1" ] \
  && [ "${TEXT1#*\*\*}" = "$TEXT1" ] \
  && [ "${TEXT1#*http}" = "$TEXT1" ] \
  && [ "${TEXT1#*a guard}" != "$TEXT1" ]; then
  common_test_pass "Case 1: a mutating turn files a sanitized recap with a fingerprint, {} exit 0"
else
  common_test_fail "Case 1: expected a sanitized recap file, got rc=$RC1 out=$OUT1 text=$TEXT1"
fi
rm -rf "$S1"

# =====================================================================
# Case 2: a read-only first turn (no mutating tool use anywhere in the turn) files nothing.
# =====================================================================
S2="$(build_sandbox)"
write_transcript "$T_DIR/c2.jsonl" false "It resolves the cwd from the buffer name."
OUT2="$(run_hook "$S2" "cc_case2" "$T_DIR/c2.jsonl")"
RC2=$?
if [ "$RC2" -eq 0 ] && [ "$OUT2" = "{}" ] && [ ! -f "$(recap_file "$S2" "cc_case2")" ]; then
  common_test_pass "Case 2: a read-only first turn files nothing"
else
  common_test_fail "Case 2: expected no recap file, got rc=$RC2 out=$OUT2"
fi
rm -rf "$S2"

# =====================================================================
# Case 3: a second stop with an UNCHANGED tree does not overwrite the existing recap -- the
# gate that keeps a follow-up question from replacing the recap of the work before it.
# =====================================================================
S3="$(build_sandbox)"
write_transcript "$T_DIR/c3.jsonl" true "First recap sentence."
run_hook "$S3" "cc_case3" "$T_DIR/c3.jsonl" >/dev/null
F3="$(recap_file "$S3" "cc_case3")"
BEFORE3="$(cat "$F3" 2>/dev/null)"
write_transcript "$T_DIR/c3b.jsonl" true "Second recap sentence."
run_hook "$S3" "cc_case3" "$T_DIR/c3b.jsonl" >/dev/null
AFTER3="$(cat "$F3" 2>/dev/null)"
if [ -n "$BEFORE3" ] && [ "$BEFORE3" = "$AFTER3" ]; then
  common_test_pass "Case 3: an unchanged tree does not overwrite the session's existing recap"
else
  common_test_fail "Case 3: expected the recap to be left untouched on an unchanged tree"
fi
rm -rf "$S3"

# =====================================================================
# Case 4: the converse -- a tree that CHANGED between stops does get a fresh recap.
# =====================================================================
S4="$(build_sandbox)"
write_transcript "$T_DIR/c4.jsonl" true "First recap sentence."
run_hook "$S4" "cc_case4" "$T_DIR/c4.jsonl" >/dev/null
F4="$(recap_file "$S4" "cc_case4")"
echo "new content" > "$S4/changed.txt"
write_transcript "$T_DIR/c4b.jsonl" true "Second recap sentence."
run_hook "$S4" "cc_case4" "$T_DIR/c4b.jsonl" >/dev/null
if [ "$(jq -r '.text' "$F4" 2>/dev/null)" = "Second recap sentence." ]; then
  common_test_pass "Case 4: a tree that changed between stops gets a fresh recap"
else
  common_test_fail "Case 4: expected the second recap's text, got: $(jq -r '.text' "$F4" 2>/dev/null)"
fi
rm -rf "$S4"

# =====================================================================
# Case 5: stop_hook_active true is inert -- hooks must not re-enter on a Stop event that is
# itself the result of a previous Stop hook's block decision.
# =====================================================================
S5="$(build_sandbox)"
write_transcript "$T_DIR/c5.jsonl" true "Would have been a recap."
OUT5="$(run_hook "$S5" "cc_case5" "$T_DIR/c5.jsonl" true)"
if [ "$OUT5" = "{}" ] && [ ! -f "$(recap_file "$S5" "cc_case5")" ]; then
  common_test_pass "Case 5: stop_hook_active true is inert"
else
  common_test_fail "Case 5: expected no recap file under stop_hook_active"
fi
rm -rf "$S5"

# =====================================================================
# Case 6: a conclusion-pending marker CORRELATED to this stopping session suppresses the write
# -- the run is mid-conclusion, and its own composed recap must not be shadowed.
# =====================================================================
S6="$(build_sandbox)"
write_transcript "$T_DIR/c6.jsonl" true "Would have been a recap."
jq -n '{session_id: "sess_x", cc_session_id: "cc_case6", continuation_count: 0}' \
  > "$S6/specs/.orchestration/.conclusion-pending-sess_x.json"
OUT6="$(run_hook "$S6" "cc_case6" "$T_DIR/c6.jsonl")"
if [ "$OUT6" = "{}" ] && [ ! -f "$(recap_file "$S6" "cc_case6")" ]; then
  common_test_pass "Case 6: a correlated conclusion-pending marker suppresses the write"
else
  common_test_fail "Case 6: expected no recap file with a correlated pending marker"
fi
rm -rf "$S6"

# =====================================================================
# Case 7: an UNCORRELATED marker (another session's run) does NOT suppress -- suppression is
# session-scoped by design, never repository-global.
# =====================================================================
S7="$(build_sandbox)"
write_transcript "$T_DIR/c7.jsonl" true "A plain session's own recap."
jq -n '{session_id: "sess_y", cc_session_id: "cc_someone_else", continuation_count: 0}' \
  > "$S7/specs/.orchestration/.conclusion-pending-sess_y.json"
run_hook "$S7" "cc_case7" "$T_DIR/c7.jsonl" >/dev/null
if [ -f "$(recap_file "$S7" "cc_case7")" ]; then
  common_test_pass "Case 7: another session's pending marker does not suppress this session's recap"
else
  common_test_fail "Case 7: expected a recap file despite an uncorrelated pending marker"
fi
rm -rf "$S7"

# =====================================================================
# Case 8: a transcript showing this session already filed an ORCHESTRATION recap suppresses the
# write -- the hazard window after Move 5 Step 6 deletes the pending marker, which Case 6's
# check can no longer see.
# =====================================================================
S8="$(build_sandbox)"
write_transcript "$T_DIR/c8.jsonl" true "Run complete, recap already filed."
jq -cn '{type: "assistant", message: {role: "assistant", content: [
  {type: "tool_use", name: "Bash", id: "t9",
   input: {command: "printf x | .claude/scripts/orchestrate-recap.sh --write --session sess_z"}}]}}' \
  >> "$T_DIR/c8.jsonl"
OUT8="$(run_hook "$S8" "cc_case8" "$T_DIR/c8.jsonl")"
if [ "$OUT8" = "{}" ] && [ ! -f "$(recap_file "$S8" "cc_case8")" ]; then
  common_test_pass "Case 8: a session that already filed an orchestration recap is suppressed"
else
  common_test_fail "Case 8: expected no recap file for an orchestrating session"
fi
rm -rf "$S8"

# =====================================================================
# Case 9: a final message that is ALL fenced code reduces to empty after sanitizing and files
# nothing -- an empty recap must never be stored, and never spoken.
# =====================================================================
S9="$(build_sandbox)"
write_transcript "$T_DIR/c9.jsonl" true '```lua
local M = {}
return M
```'
OUT9="$(run_hook "$S9" "cc_case9" "$T_DIR/c9.jsonl")"
if [ "$OUT9" = "{}" ] && [ ! -f "$(recap_file "$S9" "cc_case9")" ]; then
  common_test_pass "Case 9: an all-code final message files nothing"
else
  common_test_fail "Case 9: expected no recap file for an all-code final message"
fi
rm -rf "$S9"

# =====================================================================
# Case 10: a long final message is bounded to the 60-word write bound and trimmed back to its
# last sentence boundary, so the stored text is both accepted by the writer and speakable.
# =====================================================================
S10="$(build_sandbox)"
LONG10="The resolver now walks upward to find the script. $(for i in $(seq 1 80); do printf 'padding '; done)"
write_transcript "$T_DIR/c10.jsonl" true "$LONG10"
run_hook "$S10" "cc_case10" "$T_DIR/c10.jsonl" >/dev/null
F10="$(recap_file "$S10" "cc_case10")"
TEXT10="$(jq -r '.text' "$F10" 2>/dev/null)"
WORDS10="$(printf '%s' "$TEXT10" | wc -w | tr -d '[:space:]')"
if [ -f "$F10" ] && [ "${WORDS10:-999}" -le 60 ] \
  && [ "$TEXT10" = "The resolver now walks upward to find the script." ]; then
  common_test_pass "Case 10: a long message is word-bounded and trimmed to its last sentence"
else
  common_test_fail "Case 10: expected the bounded, sentence-trimmed text, got ($WORDS10 words): $TEXT10"
fi
rm -rf "$S10"

# =====================================================================
# Case 11: a repository with no specs/ directory at all is inert -- the hook never creates a
# specs/ tree in a repo that has none.
# =====================================================================
S11="$(build_sandbox)"
rm -rf "$S11/specs"
write_transcript "$T_DIR/c11.jsonl" true "Would have been a recap."
OUT11="$(run_hook "$S11" "cc_case11" "$T_DIR/c11.jsonl")"
if [ "$OUT11" = "{}" ] && [ ! -d "$S11/specs" ]; then
  common_test_pass "Case 11: a repository with no specs/ directory is inert and none is created"
else
  common_test_fail "Case 11: expected inert with no specs/ created"
fi
rm -rf "$S11"

# =====================================================================
echo ""
echo "Results: $PASSED passed, $FAILED failed"
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

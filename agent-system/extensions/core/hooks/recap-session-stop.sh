#!/usr/bin/env bash
# recap-session-stop.sh - Stop hook: files a NON-orchestration recap at the end of an ordinary
# Claude Code turn that changed files, so the `/recap` command and the Neovim <C-q> keymap have
# something current to say when the session was never an /orchestrate run.
#
# Problem it solves: specs/.orchestration/.recap-*.json is written at exactly one place,
# /orchestrate's Move 5 Step 6 conclusion stage. Outside an orchestration run nothing writes a
# recap at all, so the speak path reads back whichever run last finished -- in another
# repository, days earlier -- or falls through to its generic sentence. This hook supplies the
# missing writer for ordinary work.
#
# Structural model: hooks/orchestrate-conclusion-backstop.sh's Stop-hook shape (bounded stdin
# read, `.session_id` correlation, `stop_hook_active` read from hook stdin rather than from a
# marker, `{}` + exit 0 on every inert path). It differs from that precedent in being purely
# additive: this hook never returns a block decision, only `{}`.
#
# ---------------------------------------------------------------------------
# Orchestration suppression -- the writer half of the no-clash contract
# ---------------------------------------------------------------------------
# The two recap stores cannot collide on disk: `.session-recap-<id>.json` cannot match
# orchestrate-recap.sh's `.recap-*.json` glob (see lib/runtime-file-patterns.sh's
# runtime_session_recap_path). What remains is a SHADOWING hazard, not a clobbering one -- the
# reader takes the newer of the two by mtime, so a session recap filed seconds after a run's own
# composed recap would outrank it and the user would hear the wrong thing at the one moment the
# orchestration recap matters most.
#
# This hook therefore stays inert for any session that is itself orchestrating, detected two
# independent ways, either of which alone suffices:
#   1. A conclusion-stage pending marker under specs/.orchestration/ carries this stopping
#      session's own `cc_session_id` -- the run is mid-conclusion right now.
#   2. This session's own transcript shows it invoked `orchestrate-recap.sh --write` (or
#      `--write-session`) during the session -- the run already filed its recap, and the
#      conclusion marker it used has since been deleted, so check (1) can no longer see it.
# Check (2) is what covers the exact hazard window: /orchestrate's final turn, after Step 6 has
# deleted the marker. Suppression is deliberately session-scoped, never global -- a plain
# session working in a repository where some OTHER session is orchestrating is still entitled to
# file its own recap.
#
# ---------------------------------------------------------------------------
# "Only turns that changed files"
# ---------------------------------------------------------------------------
# Two gates, in order of strength:
#   - Tree fingerprint (exact, used from the second recap of a session onward): HEAD sha plus a
#     hash of `git status --porcelain`. When it equals the `tree_fingerprint` recorded in this
#     session's existing recap file, nothing has changed since that recap was filed and the hook
#     stays inert -- so a read-only follow-up question never overwrites the recap of the work
#     that preceded it.
#   - Transcript tool-use evidence (used for a session's FIRST recap, where there is no prior
#     fingerprint to compare against): the turn must contain at least one Edit/Write/MultiEdit/
#     NotebookEdit/Bash tool use. Bash is included deliberately -- under this repository's
#     bypass-permissions guidance ordinary file edits are made with sed/heredocs through Bash,
#     so excluding it would suppress the common case. The cost is a possible first-recap
#     over-trigger on a read-only Bash turn, which the fingerprint gate then corrects from the
#     next stop onward.
#
# Text source: the LAST assistant text block of the stopping turn, stripped of fenced code
# blocks and markdown and bounded to the same RECAP_WORD_BOUND the write path enforces, trimmed
# back to its last sentence boundary so the spoken result does not end mid-clause. A turn whose
# final message is all code or all markup reduces to empty and files nothing.
#
# Override: a session with something better to say than this mechanical extraction can simply
# call `orchestrate-recap.sh --write-session --session <cc_session_id>` itself. That writes the
# same file; this hook's fingerprint gate then suppresses its own overwrite for the rest of the
# turn, because no files changed in between.
#
# Returns (stdout, exit 0 on every path): {}
#
# Registered in root-files/settings.json's `Stop` array as
# `bash "$CLAUDE_PROJECT_DIR"/.claude/hooks/recap-session-stop.sh 2>/dev/null || echo '{}'`.

set -uo pipefail

inert() { echo '{}'; exit 0; }

log_debug() {
  local LOG_DIR=".agent-logs"
  mkdir -p "$LOG_DIR" 2>/dev/null
  echo "[$(date -Iseconds)] $1" >> "$LOG_DIR/recap-session-stop.log" 2>/dev/null
}

# --- Hook stdin (bounded; never blocks on an absent or terminal stdin) ---------------------
# The `|| [ -n "$line" ]` arm is load-bearing, not defensive noise: `read` returns non-zero on
# a final line with no trailing newline, which is exactly the shape a one-line JSON payload
# arrives in. Without it the whole payload is read and then discarded, and the hook is silently
# inert on every invocation.
STDIN_JSON=""
line=""
while IFS= read -t 0.1 -r line || [ -n "$line" ]; do
  STDIN_JSON="${STDIN_JSON}${line}"
  line=""
done
[ -n "$STDIN_JSON" ] || inert

command -v jq >/dev/null 2>&1 || inert

CC_SESSION_ID="$(printf '%s' "$STDIN_JSON" | jq -r '.session_id // empty' 2>/dev/null)"
TRANSCRIPT="$(printf '%s' "$STDIN_JSON" | jq -r '.transcript_path // empty' 2>/dev/null)"
STOP_HOOK_ACTIVE="$(printf '%s' "$STDIN_JSON" | jq -r '.stop_hook_active // false' 2>/dev/null)"

[ -n "$CC_SESSION_ID" ] || inert
[ "$STOP_HOOK_ACTIVE" = "true" ] && inert
[ -n "$TRANSCRIPT" ] && [ -f "$TRANSCRIPT" ] || inert

# --- Repository resolution -----------------------------------------------------------------
PROJECT_ROOT="${CLAUDE_PROJECT_DIR:-}"
if [ -z "$PROJECT_ROOT" ]; then
  PROJECT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || inert
fi
[ -n "$PROJECT_ROOT" ] && [ -d "$PROJECT_ROOT" ] || inert

RECAP_SCRIPT="${PROJECT_ROOT}/.claude/scripts/orchestrate-recap.sh"
SPECS_DIR="${PROJECT_ROOT}/specs"
ORCH_DIR="${SPECS_DIR}/.orchestration"
[ -x "$RECAP_SCRIPT" ] || inert
[ -d "$SPECS_DIR" ] || inert

RECAP_PATH="${ORCH_DIR}/.session-recap-${CC_SESSION_ID}.json"
RECAP_WORD_BOUND=60

# --- Orchestration suppression, check 1: a correlated conclusion-pending marker --------------
if [ -d "$ORCH_DIR" ]; then
  while IFS= read -r marker; do
    [ -n "$marker" ] || continue
    if [ "$(jq -r '.cc_session_id // empty' "$marker" 2>/dev/null)" = "$CC_SESSION_ID" ]; then
      log_debug "inert: correlated conclusion-pending marker ${marker}"
      inert
    fi
  done < <(find "$ORCH_DIR" -maxdepth 1 -name '.conclusion-pending-*.json' 2>/dev/null)
fi

# --- Orchestration suppression, check 2: this session filed an orchestration recap -----------
if grep -q -- 'orchestrate-recap\.sh[^"]*--write' "$TRANSCRIPT" 2>/dev/null; then
  log_debug "inert: transcript shows this session already filed a recap"
  inert
fi

# --- Last-turn extraction (one jq pass over a bounded tail of the transcript) -----------------
TURN_JSON="$(tail -n 800 "$TRANSCRIPT" 2>/dev/null | jq -c -n '
  [inputs] as $all
  | ( $all
      | to_entries
      | map(select(
          .value.type == "user"
          and ( ((.value.message.content | type) == "string")
                or (((.value.message.content // []) | map(select(.type == "tool_result")) | length) == 0) )
        ))
      | (last // {key: -1}) | .key ) as $start
  | ($all[($start + 1):] | map(select(.type == "assistant"))) as $turn
  | {
      mutated: ( $turn
                 | map((.message.content // []) | map(select(
                     .type == "tool_use"
                     and ((.name // "") | test("^(Edit|Write|MultiEdit|NotebookEdit|Bash)$"))
                   )))
                 | flatten | length ) > 0,
      text: ( $turn
              | map((.message.content // []) | map(select(.type == "text")) | map(.text // ""))
              | flatten | map(select(length > 0)) | (last // "") )
    }
' 2>/dev/null)"
[ -n "$TURN_JSON" ] || inert

MUTATED="$(printf '%s' "$TURN_JSON" | jq -r '.mutated' 2>/dev/null)"
RAW_TEXT="$(printf '%s' "$TURN_JSON" | jq -r '.text' 2>/dev/null)"
[ -n "$RAW_TEXT" ] || inert

# --- Change gates ----------------------------------------------------------------------------
# fingerprint - HEAD sha plus a hash of the working-tree status, EXCLUDING this hook's own
# outputs. The exclusions are load-bearing, not tidiness: specs/.orchestration/ is where the
# recap file itself lands and .agent-logs/ is where this hook's debug log lands, so in a
# repository that does not gitignore them an unexcluded fingerprint would differ on every single
# stop purely because the previous stop wrote a recap -- defeating the unchanged-tree gate
# entirely and rewriting the recap on every read-only follow-up. The leading `.` is required:
# git matches nothing when given only negative pathspecs.
fingerprint() {
  local head_sha status_hash
  head_sha="$(git -C "$PROJECT_ROOT" rev-parse HEAD 2>/dev/null || echo none)"
  status_hash="$(git -C "$PROJECT_ROOT" status --porcelain \
    -- . ':(exclude)specs/.orchestration' ':(exclude).agent-logs' 2>/dev/null \
    | sha1sum | cut -d' ' -f1)"
  echo "${head_sha}:${status_hash}"
}
FP="$(fingerprint)"

if [ -f "$RECAP_PATH" ]; then
  PRIOR_FP="$(jq -r '.tree_fingerprint // empty' "$RECAP_PATH" 2>/dev/null)"
  if [ -n "$PRIOR_FP" ] && [ "$PRIOR_FP" = "$FP" ]; then
    log_debug "inert: tree unchanged since this session's last recap"
    inert
  fi
elif [ "$MUTATED" != "true" ]; then
  log_debug "inert: first recap of session and no mutating tool use in this turn"
  inert
fi

# --- Sanitize the extracted text into speakable prose -----------------------------------------
TEXT="$(printf '%s\n' "$RAW_TEXT" \
  | sed -e '/^[[:space:]]*```/,/^[[:space:]]*```/d' \
  | sed -e 's/!\?\[\([^]]*\)\](\([^)]*\))/\1/g' \
        -e 's/^[[:space:]]*[-*+][[:space:]]\+/ /' \
        -e 's/^[[:space:]]*[0-9]\+\.[[:space:]]\+/ /' \
        -e 's/^[[:space:]]*#\+[[:space:]]*//' \
        -e 's/^[[:space:]]*>[[:space:]]*//' \
        -e 's/|/ /g' \
        -e 's/[`*_~]//g' \
  | tr '\n' ' ' \
  | tr -s ' ' \
  | sed -e 's/^ *//' -e 's/ *$//')"

# Bound to RECAP_WORD_BOUND words, then trim back to the last sentence boundary so the spoken
# result never ends mid-clause. A text with no sentence boundary inside the bound is kept as-is.
TEXT="$(printf '%s' "$TEXT" | awk -v n="$RECAP_WORD_BOUND" '{
  out = ""
  for (i = 1; i <= NF && i <= n; i++) out = out (i > 1 ? " " : "") $i
  print out
}')"
TRIMMED="$(printf '%s' "$TEXT" | sed -e 's/\(.*[.!?]\).*/\1/')"
[ -n "$TRIMMED" ] && TEXT="$TRIMMED"
TEXT="$(printf '%s' "$TEXT" | sed -e 's/^ *//' -e 's/ *$//')"

[ -n "$TEXT" ] || inert

# --- Write, then record the fingerprint alongside it -------------------------------------------
if ! printf '%s' "$TEXT" | TTS_ENABLED=0 "$RECAP_SCRIPT" --write-session --session "$CC_SESSION_ID" >/dev/null 2>&1; then
  log_debug "write refused by orchestrate-recap.sh (word bound or empty); nothing stored"
  inert
fi

if [ -f "$RECAP_PATH" ]; then
  tmp="${RECAP_PATH}.fp.$$"
  if jq --arg fp "$FP" '. + {tree_fingerprint: $fp}' "$RECAP_PATH" > "$tmp" 2>/dev/null; then
    mv "$tmp" "$RECAP_PATH"
  else
    rm -f "$tmp"
  fi
fi

log_debug "filed session recap for ${CC_SESSION_ID}"
echo '{}'
exit 0

#!/usr/bin/env bash
# orchestrate-recap.sh - Two-mode script for the spoken orchestration recap: `--write` persists
# a prose recap composed by the orchestrate lead at Move 5 Step 6 (see
# context/contracts/conclusion-stage.md); the default (no-args) speak mode reads the latest
# recap back, prints it, and speaks it through piper. Mirrors the existing one-script-two-modes
# shape of orchestrate-suggest-next-batch.sh.
#
# BINDING CONSTRAINT: this script is invoked by (a) the conclusion stage's `--write` call
# (non-fatal: a failure there warns on stderr and the stage proceeds unchanged), (b) the
# user-only `/recap` command's default speak-mode call, and (c) the Neovim `<C-q>` terminal-mode
# keymap scoped to Claude Code terminals (lua/neotex/config/keymaps.lua), which invokes this
# script's default mode with `TTS_ENABLED=0` -- text-only, audio suppressed -- so the resolved
# recap text can be spoken through Neovim's own tts.lua pipeline instead. Nothing on the
# orchestration path ever reaches the speak branch below -- speaking is always one of these
# separate, directly-invoked callers, never anything the orchestration itself triggers.
#
# Modes:
#   orchestrate-recap.sh --write --session <session_id>
#     Reads the recap text from STDIN (never a --text argument -- the text is free-form prose
#     and must never travel through argument quoting). Writes
#     {session_id, created_ts, text} JSON to the per-session recap path
#     (lib/runtime-file-patterns.sh's runtime_recap_path). Empty stdin is a loud, non-zero
#     refusal. Creates specs/.orchestration/ if needed.
#
#   orchestrate-recap.sh --write-session --session <cc_session_id>
#     Identical contract to --write (stdin-only text, empty refusal, word bound, atomic
#     write), but persists to the DISJOINT `.session-recap-<id>.json` namespace
#     (lib/runtime-file-patterns.sh's runtime_session_recap_path). This is the
#     non-orchestration recap: hooks/recap-session-stop.sh writes it at the end of an ordinary
#     Claude Code turn that changed files, and a session with something better to say than that
#     hook's mechanical extraction may overwrite its own file by calling this mode directly.
#
#   orchestrate-recap.sh
#     Default speak mode. Resolution order:
#       1. The newer of the newest `.recap-*.json` (orchestration) and the newest
#          `.session-recap-*.json` (non-orchestration) under specs/.orchestration/, by mtime,
#          when it parses and its `text` field is non-empty; an exact tie resolves to the
#          orchestration recap. If the chosen one is unusable the other is tried before
#          falling through.
#       2. Otherwise, the newest `.return-meta-multi-*.json` under specs/.orchestration/ by
#          mtime: when it parses and carries `.status` and `.metadata.tasks_completed`/
#          `.metadata.tasks_failed`, a short mechanical sentence is composed from those fields.
#       3. Otherwise (no file, unparseable, or missing those keys), one fixed generic sentence.
#     Every branch prints the resolved text to stdout and exits 0 -- recompose never fails.
#
#     Playback: the resolved text is always printed first. Audio is then skipped (exit 0, text
#     already printed) when TTS_ENABLED=0, when `piper` is not on PATH, when `paplay` is not on
#     PATH, or when the resolved PIPER_VOICE model file does not exist. Otherwise the text is
#     written to a `mktemp` file and a backgrounded, timeout-bounded
#     `piper ... < tmpfile | paplay` pipeline is launched, the temp file removed once it exits.
#     The recap text is NEVER interpolated into a shell string (no nested `bash -c` holding the
#     message, unlike hooks/tts-notify.sh's speak() helper) -- it only ever reaches piper via
#     file redirection on stdin. No espeak-ng branch, no second TTS engine, anywhere in this file.
#
# Environment:
#   TTS_ENABLED  - "0" disables audio on every path (default: 1). Printed text is unaffected.
#   PIPER_VOICE  - Path to the piper .onnx voice model
#                  (default: $HOME/.local/share/piper/en_US-lessac-medium.onnx)
#
# Exit codes:
#   0 - ran to completion (every speak-mode branch, including every fallback)
#   1 - --write usage error or empty stdin refusal
#   2 - usage error (unrecognized arguments)
#   3 - --write refused: the recap text exceeds the word bound

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=deploy-root-guard.sh
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1

# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/runtime-file-patterns.sh"

PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
SPECS_DIR="${PROJECT_ROOT}/specs"

TTS_ENABLED="${TTS_ENABLED:-1}"
PIPER_VOICE="${PIPER_VOICE:-$HOME/.local/share/piper/en_US-lessac-medium.onnx}"

GENERIC_SENTENCE="No recap is available yet."

# RECAP_WORD_BOUND - the single home for the --write word bound (see cmd_write()'s guard below
# and context/contracts/conclusion-stage.md Step 6, which states this same number).
RECAP_WORD_BOUND=60

usage() {
  cat <<'USAGE'
Usage:
  orchestrate-recap.sh --write --session <session_id>   Persist a recap (text on stdin)
  orchestrate-recap.sh --write-session --session <id>   Persist a non-orchestration recap
  orchestrate-recap.sh                                  Speak the latest recap (default mode)
  orchestrate-recap.sh --help                            Show this help

--write / --write-session modes:
  Reads the recap text from STDIN and writes it, with the session id and a creation
  timestamp, to the per-session recap file under specs/.orchestration/. Refuses (exit 3,
  nothing stored) when the text exceeds the RECAP_WORD_BOUND-word bound. Non-fatal caller
  contract: the conclusion stage warns on stderr and proceeds on a non-zero exit here.

Default (speak) mode:
  Prints the latest recap's text, then speaks it through piper unless TTS_ENABLED=0, piper
  or paplay is unavailable, or the configured voice model is missing -- in every one of those
  cases this still prints and exits 0. Recomposes a short recap from durable orchestration
  metadata when no recap file exists, rather than failing. No second TTS engine on any path.

Environment:
  TTS_ENABLED   "0" disables audio on every path (default: 1)
  PIPER_VOICE   Path to the piper .onnx voice model
                (default: $HOME/.local/share/piper/en_US-lessac-medium.onnx)
USAGE
}

# find_newest <dir> <glob-name-pattern> - echoes the newest matching path by mtime, or nothing.
# Uses find (not a bare glob) so a zero-match directory never trips `set -e`. Guarded on
# directory existence FIRST: unlike a zero-match glob inside an existing directory (which find
# handles fine, exit 0, no output), `find` on a directory that was never created at all (e.g. a
# fresh session with no prior --write and no runtime metadata written yet) exits non-zero before
# ever reaching the pipe -- that non-zero would otherwise propagate through `pipefail` and abort
# the whole script under `set -e`.
find_newest() {
  local dir="$1" pattern="$2"
  [ -d "$dir" ] || return 0
  find "$dir" -maxdepth 1 -name "$pattern" -printf '%T@ %p\n' 2>/dev/null \
    | sort -rn \
    | head -n1 \
    | cut -d' ' -f2-
}

# cmd_write <scope> [args...] - shared writer for both write modes.
#   scope "orchestration" -> runtime_recap_path       (.recap-<id>.json)
#   scope "session"       -> runtime_session_recap_path (.session-recap-<id>.json)
# Everything else -- the stdin-only text contract, the empty refusal, the RECAP_WORD_BOUND
# guard, the atomic temp-then-mv write, the JSON field set -- is identical for both, which is
# the whole reason the two modes share one function rather than forking a near-copy.
cmd_write() {
  local scope="$1"
  shift
  local flag="--write"
  [ "$scope" = "session" ] && flag="--write-session"

  local session_id=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --session)
        session_id="${2:-}"
        shift 2
        ;;
      *)
        echo "orchestrate-recap.sh ${flag}: unrecognized argument '$1'" >&2
        exit 2
        ;;
    esac
  done

  if [ -z "$session_id" ]; then
    echo "orchestrate-recap.sh ${flag}: --session <session_id> is required" >&2
    exit 1
  fi

  local text
  text="$(cat)"
  if [ -z "$text" ]; then
    echo "orchestrate-recap.sh ${flag}: refused -- stdin was empty; the recap text must be piped in on stdin" >&2
    exit 1
  fi

  # Word-bound guard. This is distinct from, and additive to, disposition D3 in
  # context/contracts/conclusion-stage.md: D3 refused a mechanical check on the on-screen
  # why-account paragraph precisely because that paragraph is composed fresh at Move 4 and never
  # persisted. This recap `text` is different -- it IS durably persisted, as the `text` field of
  # specs/.orchestration/.recap-*.json, and it passes through exactly this one chokepoint on
  # stdin -- so a mechanical check here is not a reversal of D3. Refusal is deliberate
  # (warn-and-refuse-to-store, decision D-B): it writes no file and creates no directory, so the
  # over-bound text never reaches the recap store. The conclusion stage's own non-fatal caller
  # contract is unchanged by this -- it still warns on stderr and proceeds on any non-zero exit.
  local word_count
  word_count="$(printf '%s' "$text" | wc -w | tr -d '[:space:]')"
  if [ "$word_count" -gt "$RECAP_WORD_BOUND" ]; then
    echo "orchestrate-recap.sh ${flag}: refused -- recap text is ${word_count} words, over the ${RECAP_WORD_BOUND}-word bound; nothing was stored" >&2
    exit 3
  fi

  local recap_path
  if [ "$scope" = "session" ]; then
    recap_path="$(runtime_session_recap_path "$SPECS_DIR" "$session_id")"
  else
    recap_path="$(runtime_recap_path "$SPECS_DIR" "$session_id")"
  fi
  mkdir -p "$(dirname "$recap_path")"

  local created_ts tmp_path
  created_ts="$(date +%s)"
  tmp_path="${recap_path}.tmp.$$"
  jq -n --arg sid "$session_id" --argjson ts "$created_ts" --arg text "$text" \
    '{session_id: $sid, created_ts: $ts, text: $text}' > "$tmp_path"
  mv "$tmp_path" "$recap_path"
  echo "orchestrate-recap.sh ${flag}: recap persisted to ${recap_path}"
}

# recap_text_from_recap_file <file> - echoes usable text, or nothing if unusable.
recap_text_from_recap_file() {
  local file="$1"
  [ -n "$file" ] && [ -f "$file" ] || return 0
  if jq -e '(.text != null) and ((.text | type) == "string") and ((.text | length) > 0)' "$file" >/dev/null 2>&1; then
    jq -r '.text' "$file"
  fi
}

# recap_text_from_multi_meta <file> - echoes a mechanically composed sentence, or nothing if the
# file is absent, unparseable, or missing the expected keys.
#
# NO-WHY-BY-CONSTRUCTION (decision D-D): this branch reads only `.return-meta-multi-*.json`,
# whose schema carries no `task_summaries` key anywhere -- the only source the recap's "why"
# element is composed from (see context/contracts/conclusion-stage.md Step 6, decision D-C). A
# mechanically recomposed recap is therefore accomplished-and-next only, by construction, not by
# oversight: it never attempts a "why" clause, because the one input it has access to cannot
# carry one.
recap_text_from_multi_meta() {
  local file="$1"
  [ -n "$file" ] && [ -f "$file" ] || return 0
  if ! jq -e '(.status != null) and (.metadata.tasks_completed != null) and (.metadata.tasks_failed != null)' "$file" >/dev/null 2>&1; then
    return 0
  fi
  local completed_n failed_n
  completed_n="$(jq -r '.metadata.tasks_completed | length' "$file")"
  failed_n="$(jq -r '.metadata.tasks_failed | length' "$file")"
  if [ "$failed_n" = "0" ]; then
    echo "Completed ${completed_n} tasks, no failures. Run /orchestrate again to continue."
  else
    echo "Completed ${completed_n} tasks, ${failed_n} failed. Review the failures, then run /orchestrate again."
  fi
}

# mtime_of <file> - echoes the file's mtime as an integer, or 0 when absent/unstatable. Used
# only to order the two recap namespaces against each other in cmd_speak below.
mtime_of() {
  local file="$1"
  [ -n "$file" ] && [ -f "$file" ] || { echo 0; return 0; }
  stat -c %Y "$file" 2>/dev/null || echo 0
}

cmd_speak() {
  local recap_dir="${SPECS_DIR}/.orchestration"
  local text=""

  # TWO-NAMESPACE PRECEDENCE -- the single place the orchestration and non-orchestration
  # recap stores are ordered against each other. The two writers can never target the same
  # path (see runtime_session_recap_path's disjoint-namespace note), so the only question is
  # which to read, and the answer is the plain one: whichever recap was written most recently
  # describes what most recently happened. An exact mtime tie resolves to the ORCHESTRATION
  # recap, because the far more likely cause of a tie is an /orchestrate run and an ordinary
  # turn landing in the same second at the very end of that run, where the run's own composed
  # recap is the better of the two.
  #
  # The complementary half of the no-clash contract lives in the WRITER, not here:
  # hooks/recap-session-stop.sh stays inert for any session that is itself orchestrating, so
  # an /orchestrate run's final turn never files a session recap that would outrank the
  # run's own. See that hook's "Orchestration suppression" header section.
  local latest_recap latest_session_recap
  latest_recap="$(find_newest "$recap_dir" ".recap-*.json")"
  latest_session_recap="$(find_newest "$recap_dir" ".session-recap-*.json")"
  if [ "$(mtime_of "$latest_session_recap")" -gt "$(mtime_of "$latest_recap")" ]; then
    text="$(recap_text_from_recap_file "$latest_session_recap")"
  fi
  if [ -z "$text" ]; then
    text="$(recap_text_from_recap_file "$latest_recap")"
  fi
  if [ -z "$text" ]; then
    text="$(recap_text_from_recap_file "$latest_session_recap")"
  fi

  if [ -z "$text" ]; then
    local latest_meta
    latest_meta="$(find_newest "$recap_dir" ".return-meta-multi-*.json")"
    text="$(recap_text_from_multi_meta "$latest_meta")"
  fi

  if [ -z "$text" ]; then
    text="$GENERIC_SENTENCE"
  fi

  echo "$text"

  if [ "$TTS_ENABLED" != "1" ]; then
    exit 0
  fi
  if ! command -v piper >/dev/null 2>&1; then
    exit 0
  fi
  if ! command -v paplay >/dev/null 2>&1; then
    exit 0
  fi
  if [ ! -f "$PIPER_VOICE" ]; then
    exit 0
  fi

  local tmp_text
  tmp_text="$(mktemp)"
  printf '%s' "$text" > "$tmp_text"
  (
    timeout 30 piper --model "$PIPER_VOICE" --output_file - --quiet < "$tmp_text" 2>/dev/null \
      | paplay >/dev/null 2>&1
    rm -f "$tmp_text"
  ) &
  disown 2>/dev/null || true
  exit 0
}

case "${1:-}" in
  --help|-h)
    usage
    exit 0
    ;;
  --write)
    shift
    cmd_write orchestration "$@"
    ;;
  --write-session)
    shift
    cmd_write session "$@"
    ;;
  "")
    cmd_speak
    ;;
  *)
    echo "orchestrate-recap.sh: unrecognized argument '$1'" >&2
    usage >&2
    exit 2
    ;;
esac

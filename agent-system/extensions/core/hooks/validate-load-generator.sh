#!/usr/bin/env bash
# validate-load-generator.sh
# PreToolUse hook (matcher "Bash"): BLOCKS a synthetic CPU load generator (a backgrounded spin
# loop) that carries no guaranteed cleanup -- the "leaked hog" shape forbidden by
# context/patterns/self-cleaning-load-generator.md.
#
# Motivating incident (recorded, not re-derived): a research dispatch investigating a
# load-dependent test flake ran, with run_in_background: true,
#   for i in $(seq 1 22); do node -e "while(true){}" & done; echo ...; sleep 2; cat /proc/loadavg
# on a 24-core workstation. The wrapper shell exited 0 within three seconds; the 22 `&` children
# did not. They were reparented to `systemd --user`, outlived the dispatch that started them, and
# spun at ~74% CPU each for 16+ minutes -- host load average 30+ -- until an operator killed them
# by hand. The same dispatch later abandoned the synthetic-load approach entirely (it reproduced
# the flake under organic load) and never revisited the hogs it had already started.
#
# The second, worse cost was not the CPU. A SIBLING dispatch calibrating a load ceiling in the
# same session measured the leaked hogs as ambient load, filed an `unexpected-concurrent-activity`
# issue naming their exact PIDs, and had one of its own readings confounded. A leaked load
# generator corrupts concurrent measurement, so this is a correctness hazard, not only a resource
# one -- which is why it earns mechanical teeth instead of a prose reminder.
#
# Structural model: hooks/validate-bounded-waiter.sh, its closest sibling in both subject (a Bash
# command shape whose damage is only visible after the fact) and mechanics. PreToolUse, matcher
# "Bash", blocks via exit code 2 + a stderr message -- NEVER `permissionDecision: deny`, which is
# documented-buggy for allow-listed Bash tool calls -- and fails OPEN on every internal error: a
# broken guard that blocks every Bash call in the repo is worse than no guard at all. Must be
# registered BARE (no `2>/dev/null || echo '{}'` wrapper): that wrapper converts exit 2 into
# exit 0 and silently disables the block.
#
# --- What counts as a spinner (leg a) ---
# A backgrounded busy-work construct: the `&` token must be present, AND one of
#   * an infinite loop in an inline interpreter string: `while(true)`, `while (true)`, `for(;;)`,
#     `while True:` (covers `node -e`, `python -c`, `perl -e`, and friends);
#   * a shell infinite loop: `while true` / `until false`, with `:` or `true` as its body;
#   * a canonical shell CPU hog: `yes >`/`yes 2>` redirected to a sink, `dd if=/dev/zero`,
#     or `sha1sum|sha256sum|md5sum /dev/zero|/dev/urandom`.
# A spin loop that is NOT backgrounded blocks the calling shell and cannot orphan, so it is never
# this hook's business. `stress`/`stress-ng` are deliberately NOT matched: they terminate on their
# own `--timeout`, which is already a cleanup guarantee.
#
# --- The two blocking rules ---
# RULE 1 -- spinner + `run_in_background: true` -> ALWAYS BLOCK.
#   This combination is incoherent, not merely risky, and no `trap` can rescue it: a `trap ... EXIT`
#   fires when the wrapper shell exits, which under run_in_background is immediately, killing the
#   hogs before they can load anything; without the trap the children orphan to pid 1. There is no
#   third outcome. The load a backgrounded wrapper is asked to produce must instead be produced by
#   a script that stays in the foreground for the whole measurement window.
# RULE 2 -- foreground spinner with no `trap` -> BLOCK.
#   An inline `kill "${pids[@]}"` at the end of the command is NOT accepted as cleanup: it runs
#   only on the success path. A `timeout` that fires, a Ctrl-C, a dispatch that is cancelled, or a
#   non-zero exit anywhere upstream all skip it and leak every hog. `trap cleanup EXIT INT TERM`
#   is the only construct that survives all four, so the presence of a `trap` is the leg this rule
#   tests. A spinner launched from an already-written script file (`bash probe.sh`) carries no
#   spinner tokens in the Bash command string and is therefore never seen here -- that is the
#   intended escape hatch, and the pattern doc directs the trap into that script.
#
# --- Fail-open surface ---
# Exits 0 (never a crash) on: `jq` absent, stdin absent/empty, an unparseable payload, a
# missing/empty `tool_input.command`, or ANY heredoc-like construct in the command. The heredoc
# bail-out is deliberate and is a superset of validate-bounded-waiter.sh's parser: a command whose
# heredoc body merely DESCRIBES a spinner (documentation, a test fixture, this very file) must
# never be blocked, and this hook declines to guess which it is. Authoring a document that contains
# these shapes is done with the Write or Edit tool, where no Bash matcher applies.
# Every `jq` call is guarded with `|| true` under `set -euo pipefail`: `jq` exits 2 on a
# usage/system error, and an unguarded failure would abort this hook with exit 2, which PreToolUse
# reads as BLOCK -- inverting fail-open into fail-closed for every matching Bash call in the repo.

set -euo pipefail

# ─── Fail-open guards ─────────────────────────────────────────────────────────────────────────

if ! command -v jq >/dev/null 2>&1; then
  exit 0
fi

INPUT=$(cat) || INPUT=""
if [ -z "$INPUT" ]; then
  exit 0
fi

COMMAND=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null) || COMMAND=""
if [ -z "$COMMAND" ]; then
  exit 0
fi

# Any heredoc-like construct: bail out rather than guess whether the body is code or prose.
if printf '%s' "$COMMAND" | grep -qE '<<-?[[:space:]]*['"'"'"]?[A-Za-z_][A-Za-z0-9_]*'; then
  exit 0
fi

BACKGROUND_FLAG=$(printf '%s' "$INPUT" | jq -r '.tool_input.run_in_background // false' 2>/dev/null) || BACKGROUND_FLAG="false"

# ─── Leg (a): is a backgrounded spinner present? ──────────────────────────────────────────────

# The `&` token must be present and must not be `&&` or `2>&1`-style redirection. Testing for a
# lone `&` is enough: every leaked-hog shape backgrounds each spinner individually.
HAS_BACKGROUND=0
if printf '%s' "$COMMAND" | grep -qE '(^|[^&>])&([^&>]|$)'; then
  HAS_BACKGROUND=1
fi

SPINNER=0
if printf '%s' "$COMMAND" | grep -qE 'while[[:space:]]*\([[:space:]]*true[[:space:]]*\)|for[[:space:]]*\([[:space:]]*;[[:space:]]*;[[:space:]]*\)|while[[:space:]]+True[[:space:]]*:'; then
  SPINNER=1
elif printf '%s' "$COMMAND" | grep -qE '\b(while[[:space:]]+true|until[[:space:]]+false)\b[[:space:]]*;?[[:space:]]*do[[:space:]]*(:|true)[[:space:]]*;'; then
  SPINNER=1
elif printf '%s' "$COMMAND" | grep -qE '\byes\b[[:space:]]*[12]?>'; then
  SPINNER=1
elif printf '%s' "$COMMAND" | grep -qE '\bdd\b[[:space:]]+if=/dev/zero'; then
  SPINNER=1
elif printf '%s' "$COMMAND" | grep -qE '\b(sha1sum|sha256sum|md5sum)\b[[:space:]]+/dev/(zero|urandom)'; then
  SPINNER=1
fi

if [ "$SPINNER" -eq 0 ] || [ "$HAS_BACKGROUND" -eq 0 ]; then
  exit 0
fi

# ─── Leg (b): cleanup guarantee ───────────────────────────────────────────────────────────────

HAS_TRAP=0
if printf '%s' "$COMMAND" | grep -qE '\btrap\b'; then
  HAS_TRAP=1
fi

emit_remedy() {
  echo "A synthetic load generator must clean up on EVERY exit path, including a timeout, a" >&2
  echo "cancelled dispatch and a Ctrl-C. Put the hogs in a script that traps, and run it in the" >&2
  echo "FOREGROUND for the whole measurement window:" >&2
  echo "" >&2
  echo "  # probe.sh" >&2
  echo "  PIDS=()" >&2
  echo "  cleanup() { for p in \"\${PIDS[@]:-}\"; do kill \"\$p\" >/dev/null 2>&1 || true; done; }" >&2
  echo "  trap cleanup EXIT INT TERM" >&2
  echo "  for ((i = 0; i < N; i++)); do ( while true; do :; done ) & PIDS+=(\"\$!\"); done" >&2
  echo "  sleep \"\$SETTLE\"; <run the measurement>" >&2
  echo "" >&2
  echo "Then invoke it as a plain foreground call: bash probe.sh N SETTLE" >&2
  echo "See context/patterns/self-cleaning-load-generator.md." >&2
}

if [ "$BACKGROUND_FLAG" = "true" ]; then
  echo "BLOCKED: this command backgrounds CPU spin loops AND sets run_in_background: true." >&2
  echo "That combination cannot be made safe. The wrapper shell exits as soon as its own last" >&2
  echo "statement returns, so either a trap fires immediately and kills the hogs before they load" >&2
  echo "anything, or -- with no trap -- every child is reparented to pid 1 and spins until an" >&2
  echo "operator kills it by hand. A leaked hog also corrupts any concurrent measurement on this" >&2
  echo "host, which is the more expensive half of the failure." >&2
  emit_remedy
  exit 2
fi

if [ "$HAS_TRAP" -eq 0 ]; then
  echo "BLOCKED: this command backgrounds CPU spin loops with no trap-based cleanup." >&2
  echo "An inline 'kill' after the measurement is not sufficient: it runs only on the success path," >&2
  echo "and a firing timeout, a cancelled dispatch, a Ctrl-C or any upstream non-zero exit skips it" >&2
  echo "and leaks every hog to pid 1. A leaked hog also corrupts any concurrent measurement on this" >&2
  echo "host, which is the more expensive half of the failure." >&2
  emit_remedy
  exit 2
fi

exit 0

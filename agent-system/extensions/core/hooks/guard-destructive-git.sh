#!/usr/bin/env bash
# guard-destructive-git.sh
# PreToolUse Bash hook guarding THREE INDEPENDENT hazard classes:
#
#   1. Destructive commands that discard UNCOMMITTED working-tree changes. This class is
#      scoped by DIRTINESS OF THE TREE: a clean tree has nothing to lose, so these predicates
#      exempt it, and a fresh git-snapshot.sh marker exempts a dirty tree too (see
#      .claude/scripts/git-snapshot.sh for the marker contract).
#   2. History rewrites (bare `git commit --amend`, a HEAD-moving `git reset`) that can
#      silently rewrite a commit made by a DIFFERENT dispatched writer. This class is scoped by
#      CONCURRENCY OF WRITERS, not tree state -- both gated commands are non-destructive to the
#      working tree, so class 1's dirty-tree design would wave them through on a dirty tree or a
#      clean one alike. This predicate therefore runs BEFORE the clean-tree exemption below and
#      consults live task-lock/session-registry evidence instead of `git status --porcelain`; it
#      has no snapshot-marker exemption (a snapshot makes discarded working-tree state
#      recoverable; it does nothing for a commit another writer already made). See
#      .claude/rules/git-workflow.md's "No History Rewrites While Another Writer Is Live" section
#      for the motivating incident and the full rationale.
#   3. `git stash pop`/`apply` (bare, or naming an entry) of a stash entry this SESSION did not
#      create. This class is scoped by SESSION IDENTITY, not tree state and not writer
#      concurrency: a pop/apply with nothing of the caller's own on the stack still succeeds and
#      silently DROPS whatever foreign entry sits at the named (or default stash@{0}) position --
#      on a CLEAN tree exactly as on a dirty one, since an empty tree is precisely the case where
#      nothing conflicts and the drop proceeds silently. This predicate therefore also runs
#      BEFORE the clean-tree exemption below, consulting a per-session stash-provenance ledger
#      (`scripts/lib/stash-provenance-lib.sh`, populated by a pre-call snapshot taken earlier in
#      THIS hook plus a PostToolUse diff in `hooks/record-stash-provenance.sh`) instead of
#      `git status --porcelain`; it has no snapshot-marker exemption (a snapshot of OUR tree does
#      nothing to make someone else's stash entry recoverable). See
#      .claude/rules/git-workflow.md's "Not blocked" list and
#      context/standards/git-workflow-narrative.md's "Bare git stash Incident and Full Detail"
#      section (the wrong-identity paragraph) for the motivating incident and the full rationale.
#
# Predicate-composition note: a grant check (see "Grant check" further down) sits between
# hazard class 1's MATCHED/REASON determination and its pre-existing snapshot-marker freshness
# check -- after the clean-tree early exit and after hazard class 2's concurrency-gated
# history-rewrite predicate (both unchanged by this note). A matching grant authorizes the one
# already-matched destructive action (reset_hard/clean_fd/checkout_discard/restore_discard/
# stash_drop/stash_revert) and is consumed on use; it has NO bearing on the over-staging
# detectors below, which exit 2 unconditionally before this point is ever reached, so a
# destructive grant can never exempt over-staging by construction, not merely by convention.
# Hazard class 3 (foreign stash pop/apply) has its OWN, SEPARATE inline grant check for the
# `stash_pop_foreign` class -- it cannot reuse the grant check referenced above, because that
# one sits structurally AFTER the clean-tree exit and class 3 must refuse on a clean tree too.
# See the class-3 predicate itself, further up (before the clean-tree exit), for that check.
#
# Blocks via exit code 2 + a stderr message (NOT permissionDecision: deny, which is
# documented-buggy for allow-listed Bash(git:*) commands -- see the rationale two sections below
# ("Response is binary exit 2 + stderr...") for the GH issue numbers and full detail.
#
# Guarded patterns (all git operations that discard uncommitted working-tree changes):
#   - git reset --hard
#   - git checkout -- <path>            (pathspec discard form)
#   - git restore <path>                (without --staged; --staged only unstages, safe)
#   - git clean  -f -d (any flag order/clustering, e.g. -fd, -df, -f -d, -xfd)
#   - git stash drop / git stash clear
#   - git stash / git stash push, whole-tree OR pathspec-scoped (incl. implicit-push spellings,
#     -u/--include-untracked, and --keep-index) -- discards working-tree content for the
#     affected path(s); --keep-index does not change that for an unstaged edit
#     (DESTRUCTIVE_ACTION_CLASS="stash_revert")
#   - forced git checkout / git switch  (-f / --force; can silently overwrite changes)
#
# Exemptions (never blocked):
#   - working tree is already clean (git status --porcelain is empty) -- this also
#     auto-exempts the /todo safety-commit + reset --hard/clean -fd rollback flow
#     (.claude/context/standards/git-safety.md), since the safety commit makes the
#     tree clean before the destructive step runs.
#   - a fresh (<=120s old) .git-snapshot-marker exists under specs/**/ (written by
#     .claude/scripts/git-snapshot.sh); the marker is consumed (deleted) on use so it
#     only authorizes the ONE destructive command it was taken for.
#   - non-Bash tool calls / empty command (parse failure) -- never block.
#
# Over-staging patterns (blocked independently of the snapshot-marker exemption):
#   - git add -A / git add --all         (stages the entire working tree)
#   - git add .                          (bare dot pathspec; stages the entire cwd tree)
#   - git add <dir>/ (or a no-slash on-disk directory) / git add <glob>
#                                         (a directory or glob pathspec stages every modified
#                                          file it expands to, the same over-staging harm as
#                                          -A/--all/bare-dot in a narrower disguise; an explicit
#                                          multi-file list, e.g. `git add -- a.lean b.lean`, is
#                                          the sanctioned form and is NOT matched by this check)
#   - git commit -a / -am / --all        (implicitly stages all tracked-file modifications)
#
# This guard has NO exemption mechanism for over-staging -- unlike the destructive-command
# chain above, a fresh snapshot marker does NOT and must NEVER exempt these four forms.
# A snapshot makes a *destructive* command recoverable (data-loss problem); over-staging is
# a scope-pollution problem that a snapshot does not make acceptable. See
# .claude/context/standards/git-staging-scope.md for the scoped-staging contract these
# patterns enforce.
#
# Directory/glob pathspec detector -- accepted, pre-existing-shaped limitation: like the bare
# `.` check above, this reads $COMMAND_SCAN, whose upfront quote-strip erases quoted spans. A
# QUOTED over-broad pathspec (e.g. `git add -- "some/dir/"`) is therefore invisible to this
# check, exactly as `git add "."` is already invisible to the bare-dot check. This is a known,
# symmetric blind spot, not an oversight, and is not closed here -- see the quote-strip note
# above for why a second, non-quote-stripped scan variable is deliberately not introduced.
#
# git-snapshot.sh's own sanctioned `git add -A` (scripts/git-snapshot.sh, --branch mode
# only, against a throwaway wip-snapshot branch) needs no exemption here: this hook only
# ever observes the literal top-level tool_input.command string of the Bash call actually
# invoked, e.g. `bash .claude/scripts/git-snapshot.sh --branch 884`. The `git add -A` that
# runs as a subprocess *inside* that script is structurally invisible at this observation
# boundary -- it never appears in tool_input.command. Any future legitimate need to bypass
# these detectors must be wrapped in a script the same way, never special-cased in this file.
#
# Concurrency-gated history-rewrite predicate (hazard class 2, see top-of-file header) --
# design summary:
#   - Gates (syntactic, cheap, checked first so no filesystem scan is paid unless the command
#     actually matches): Gate A is `git commit --amend` as a real argv token; Gate B is a
#     HEAD-moving `git reset` (a non-flag commit-ish token before any `--` pathspec separator;
#     bare `HEAD`/`@` are exempt since neither moves HEAD). This deliberately also covers
#     `git reset --hard <commit-ish>`, which the dirty-tree predicate below exempts on a clean
#     tree for an unrelated reason (nothing to lose, not "no history was rewritten"). Both
#     gates read $COMMAND_SCAN only, inheriting the false-positive closure for a commit message
#     that merely contains the text "--amend".
#   - `git-commit-scoped.sh` needs no special case: the same subprocess-invisibility argument
#     above applies unchanged -- its internal git invocations never appear in tool_input.command.
#   - Liveness signal, once a gate matches: a live entry in either specs/{NNN}_{SLUG}/.lock/
#     holder.json (per-task locks) or specs/.sessions/*.json (the session registry), read
#     directly and cwd-relatively -- NEVER via `task-lock.sh`, which sources
#     deploy-root-guard.sh (exit 1 from the source store) and anchors PROJECT_ROOT to its own
#     SCRIPT_DIR rather than the caller's cwd, both fatal for a hermetically testable hook.
#     "Live" means a numeric `pid` for which `kill -0` succeeds AND a `heartbeat_at` within
#     HISTORY_REWRITE_LIVE_MIN minutes (default 30, matching TASK_LOCK_STALE_MIN's semantics).
#   - Threshold is ONE OR MORE live records, with no attempt to exclude "self": this hook
#     cannot correlate its own native Claude Code session UUID to an agent-system `sess_*`
#     identity, and a dispatched agent's own live lock is itself proof it is running under
#     orchestration, where the rule forbids bare rewrites outright. A genuinely solo interactive
#     operator has no live lock and no live session-registry entry.
#   - Fails OPEN (treats as "no live writer", i.e. permits) on any missing specs/, missing jq,
#     unreadable record, or unparseable timestamp -- the file's established
#     `2>/dev/null || true` posture, deliberate for a net layered over a documented rule rather
#     than the rule's sole enforcement.
#   - Response is binary `exit 2` + stderr (no warn tier), naming the matched form, the
#     concurrency (not dirtiness) rationale, `git-commit-scoped.sh` as the sanctioned path, and
#     git-workflow.md's section for the incident. A documented, auditable operator-only override,
#     `GUARD_ALLOW_HISTORY_REWRITE=1` prefixed onto the command, is detected in $COMMAND_SCAN
#     only (never the hook's own environment) so any use stays visible in the transcript --
#     agents MUST NOT use it.

set -euo pipefail

FRESHNESS_WINDOW=120
HISTORY_REWRITE_LIVE_MIN="${HISTORY_REWRITE_LIVE_MIN:-30}"

INPUT=$(cat) || true
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null) || true

# --- Stash-provenance pre-call snapshot (hazard class 3 support) ---
# Read .session_id and, when it validates, source stash-provenance-lib.sh and snapshot the
# CURRENT stash-sha set BEFORE this command runs -- entirely best-effort; no failure here can
# break this guard (every step below is individually guarded). A missing/invalid session_id, a
# missing library, or a non-git cwd all degrade silently to "no provenance tracked for this
# call," which the class-3 predicate further down treats as "not owned" -- i.e. fail-closed,
# never a crash and never a false "owned." SP_LIB_LOADED records whether the source actually
# succeeded, so the class-3 predicate never calls an undefined sp_is_owned.
SP_SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty' 2>/dev/null) || SP_SESSION_ID=""
SP_LIB_LOADED=0
SP_LIB_CANDIDATE="$(dirname "${BASH_SOURCE[0]}")/../scripts/lib/stash-provenance-lib.sh"
if [ -n "$SP_SESSION_ID" ] && [ -r "$SP_LIB_CANDIDATE" ]; then
  # shellcheck source=../scripts/lib/stash-provenance-lib.sh
  if source "$SP_LIB_CANDIDATE" 2>/dev/null; then
    SP_LIB_LOADED=1
    sp_snapshot_pre "$SP_SESSION_ID" || true
  fi
fi

# Allow through if command is empty (non-Bash tool or parse failure).
if [ -z "$COMMAND" ]; then
  exit 0
fi

# --- Argv-anchoring scan string ---
# Strip quoted spans, then bash comments, from the ENTIRE (possibly multi-line) $COMMAND ONCE,
# up front, before any segment extraction or flag-scanning runs. Every detector below reads
# $COMMAND_SCAN instead of raw $COMMAND, so free-text commit-message content (or a comment) can
# never be mistaken for a real argv flag or subcommand.
#
# The quote-strip MUST run in slurp mode (all input treated as one unit) rather than line mode.
# A line-based strip silently fails whenever a quoted span itself contains a newline (a
# multi-paragraph -m message): `grep`/line-mode `sed` never match across a newline, so the
# opening quote is never seen as closed and nothing is stripped -- the message's first line
# (typically the commit subject) then reaches the flag-scanning regexes as if it were argv.
#
# Uses `sed -z` (NUL-delimited "lines") rather than the more commonly cited `:a;N;$!ba` N-loop
# idiom: that idiom has a well-known GNU sed gotcha where `N` on an already-last line (i.e. ANY
# genuinely single-line command, which is the common case here) finds no next line to append,
# auto-prints the pattern space unmodified, and terminates the script WITHOUT ever reaching the
# substitution -- verified by direct reproduction while implementing this fix: it left
# single-line commands like `git commit -m "fix -a bug"` completely unstripped. `sed -z` has no
# such gotcha: with no NUL byte in the input, the entire (possibly multi-line) command is one
# NUL-terminated record regardless of how many embedded newlines it contains, so the
# substitution runs exactly once over the whole thing in a single pass, for both single- and
# multi-line commands alike.
#
# The comment-strip runs strictly AFTER the quote-strip, on a second, ordinary line-mode `sed`
# pass (correct here, since a bash `#` comment runs only to end of its own line; `sed -z`'s
# NUL-delimited "line" is intentionally NOT reused for this pass -- doing so would make `$` match
# only the end of the entire command instead of the end of each real line, wrongly stripping
# everything after the first `#` in the whole command instead of just to end of its own line).
# Ordering matters: a `#` character that is itself inside a quoted string has already been
# neutralized to `""`/`''` by the first pass, so it can never be mistaken for a real comment
# marker by the second. This closes the `--staged` false-exemption inverse in its comment form (a
# bash comment sharing a segment with a real `git restore <path>`, e.g. `git restore foo.txt #
# use --staged next time`) -- the quote-strip alone closes only the quoted form of that bypass.
#
# Out of scope (deliberate, not an oversight): the `[^;&|]*` segment-splitting regexes used by
# every detector below are not themselves quote-aware -- an unquoted `;`, `&`, or `|` character
# still splits a segment early. This upfront strip confines that risk to genuinely *unquoted*
# occurrences of those characters (any that were inside quotes are already gone by this point),
# which is rare and not implicated in any known false positive. Making the splitting itself
# quote-aware would need a real tokenizer applied consistently across all seven detectors -- a
# materially larger, separately-reviewable change -- and is not addressed here.
COMMAND_SCAN=$(printf '%s' "$COMMAND" \
  | sed -z -e 's/"[^"]*"/""/g' -e "s/'[^']*'/''/g" \
  | sed -e 's/\(^\|[[:space:]]\)#.*$//')

# --- Git-token precondition (git-token short-circuit, see latency-baseline.md) ---
# Every detector in this file from this point on matches ONLY a literal `git[[:space:]]+
# <subcommand>` token in $COMMAND_SCAN -- confirmed by an exhaustive read-through of every
# $COMMAND_SCAN-matching call site in this file (Gate A/B above, the stash-pop identity
# predicate, line 447's own clean-tree exemption call, and every over-staging/destructive-
# command detector below it; the one nested env-var check, `GUARD_ALLOW_HISTORY_REWRITE=1`, only
# runs after a `git commit`/`git reset` token has already matched, so it is covered too). A
# command carrying no such token cannot fire ANY of them, so short-circuit here -- strictly
# BEFORE line 447's unconditional `git status --porcelain` call, measured as this hook's
# dominant cost (see specs/923_hook_and_dispatch_latency_programme/records/latency-baseline.md
# Section 4: ~194ms of a ~220ms total for a no-git command). This is a pure reordering with an
# IDENTICAL verdict set for every command shape -- nothing below this line could have matched a
# no-git-token command anyway. `sp_snapshot_pre` above stays unconditional and ahead of this
# check: it is session/task-lock state, not command-text-driven, and must run regardless of
# command shape (see its own header comment above).
if ! echo "$COMMAND_SCAN" | grep -qE '(^|[;&|][[:space:]]*)git[[:space:]]+'; then
  exit 0
fi

# --- Concurrency-gated history-rewrite predicate (hazard class 2) ---
# Runs BEFORE the clean-tree exemption below, deliberately: it is tree-state-blind and must not
# be silent dead code on a clean tree. See the top-of-file header and the design-summary comment
# above `set -euo pipefail` for the full rationale; this is the implementation.

# history_rewrite_live_writer: returns 0 (true) if a live dispatched writer exists in this repo,
# 1 (false, and FAILS OPEN on any read/parse problem) otherwise. Reads both record families
# directly and cwd-relatively -- never via task-lock.sh, see the header note on why.
history_rewrite_live_writer() {
  command -v jq >/dev/null 2>&1 || return 1

  local now then_epoch age pid heartbeat f
  local lock_records session_records records

  now=$(date -u +%s 2>/dev/null) || return 1

  lock_records=$(find specs -maxdepth 3 -name "holder.json" -type f 2>/dev/null) || true
  session_records=$(find specs/.sessions -maxdepth 1 -name "*.json" -type f 2>/dev/null) || true
  records="${lock_records}
${session_records}"

  while IFS= read -r f; do
    [ -z "$f" ] && continue
    pid=$(jq -r '.pid // empty' "$f" 2>/dev/null) || continue
    heartbeat=$(jq -r '.heartbeat_at // empty' "$f" 2>/dev/null) || continue
    [ -z "$pid" ] && continue
    [ -z "$heartbeat" ] && continue
    case "$pid" in
      ''|*[!0-9]*) continue ;;
    esac
    kill -0 "$pid" 2>/dev/null || continue
    then_epoch=$(date -u -d "$heartbeat" +%s 2>/dev/null \
      || date -u -j -f "%Y-%m-%dT%H:%M:%SZ" "$heartbeat" +%s 2>/dev/null) || true
    [ -z "$then_epoch" ] && continue
    age=$(( (now - then_epoch) / 60 ))
    if [ "$age" -ge 0 ] && [ "$age" -le "$HISTORY_REWRITE_LIVE_MIN" ]; then
      return 0
    fi
  done <<< "$records"

  return 1
}

HISTORY_REWRITE_MATCHED=0
HISTORY_REWRITE_REASON=""

# Gate A: bare `git commit --amend` (a real argv token, never message text -- $COMMAND_SCAN has
# already had quoted/commented spans stripped above).
AMEND_SEGMENTS=$(echo "$COMMAND_SCAN" | grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+commit[^;&|]*') || true
if [ -n "$AMEND_SEGMENTS" ]; then
  while IFS= read -r seg; do
    [ -z "$seg" ] && continue || true
    if echo "$seg" | grep -qE -- '(^|[[:space:]])--amend([[:space:]]|$)'; then
      HISTORY_REWRITE_MATCHED=1
      HISTORY_REWRITE_REASON="git commit --amend rewrites an already-committed commit"
      break
    fi
  done <<< "$AMEND_SEGMENTS"
fi

# Gate B: a HEAD-moving `git reset` -- a non-flag commit-ish token appearing before any `--`
# pathspec separator; bare `HEAD` and bare `@` are explicitly exempt since neither moves HEAD.
# This deliberately also matches `git reset --hard <commit-ish>`, which the dirty-tree predicate
# below exempts on a clean tree for an unrelated reason (nothing to lose, not "no history was
# rewritten"). `read -ra` walks real argv tokens rather than relying on word-splitting, mirroring
# the directory/glob `git add` detector's own per-token idiom below.
if [ "$HISTORY_REWRITE_MATCHED" = "0" ]; then
  RESET_SEGMENTS=$(echo "$COMMAND_SCAN" | grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+reset[^;&|]*') || true
  if [ -n "$RESET_SEGMENTS" ]; then
    while IFS= read -r seg; do
      [ -z "$seg" ] && continue || true
      seg_rest=$(echo "$seg" | sed -E 's/^[;&|]*[[:space:]]*git[[:space:]]+reset[[:space:]]*//')
      read -ra RESET_TOKENS <<< "$seg_rest" || true
      for tok in "${RESET_TOKENS[@]:-}"; do
        [ -z "$tok" ] && continue || true
        if [ "$tok" = "--" ]; then
          break
        fi
        case "$tok" in
          -*) continue ;;
        esac
        if [ "$tok" != "HEAD" ] && [ "$tok" != "@" ]; then
          HISTORY_REWRITE_MATCHED=1
          HISTORY_REWRITE_REASON="git reset $tok moves HEAD, rewriting which commit this branch points at"
          break
        fi
      done
      if [ "$HISTORY_REWRITE_MATCHED" = "1" ]; then
        break
      fi
    done <<< "$RESET_SEGMENTS"
  fi
fi

if [ "$HISTORY_REWRITE_MATCHED" = "1" ]; then
  # Documented, auditable operator-only override -- detected in the scan string only, NEVER from
  # the hook's own environment (the caller's inline env assignment does not reach this process),
  # so any use stays visible in the transcript. Agents MUST NOT use this override.
  if echo "$COMMAND_SCAN" | grep -q 'GUARD_ALLOW_HISTORY_REWRITE=1'; then
    HISTORY_REWRITE_MATCHED=0
  fi
fi

if [ "$HISTORY_REWRITE_MATCHED" = "1" ] && history_rewrite_live_writer; then
  echo "BLOCKED: $HISTORY_REWRITE_REASON" >&2
  echo "A live concurrent writer exists in this repo (a dispatched task lock or session-registry" >&2
  echo "entry with a fresh heartbeat) -- this refusal is due to CONCURRENCY, not tree state; it" >&2
  echo "fires on a clean tree exactly as on a dirty one." >&2
  echo "Route this commit through .claude/scripts/git-commit-scoped.sh instead, which serializes" >&2
  echo "on the commit mutex and path-scopes staging." >&2
  echo "See .claude/rules/git-workflow.md's 'No History Rewrites While Another Writer Is Live'" >&2
  echo "section for the incident and full rationale." >&2
  echo "Operator-only override (agents MUST NOT use this): prefix the command with" >&2
  echo "GUARD_ALLOW_HISTORY_REWRITE=1 if you are a human operator working this branch solo." >&2
  exit 2
fi

# --- Tree-state-blind foreign-pop ownership predicate (hazard class 3) ---
# Runs BEFORE the clean-tree exemption below, deliberately: the most dangerous case is a pop on
# a CLEAN tree, where nothing conflicts so the drop proceeds silently. See the top-of-file
# header for the full rationale; this is the implementation.
#
# Extracts `git stash` segments from $COMMAND_SCAN with the same per-segment idiom every other
# detector in this file uses, resolves the subcommand with a per-token walk (skipping flags,
# honouring -h/--help fall-through -- mirroring the existing stash_revert detector further
# down), and acts only on `pop`/`apply`. The target ref is the first non-flag token after the
# subcommand (skipping -q/--quiet/--index and any other flag), defaulting to stash@{0} when
# none is given. An unresolvable ref falls through unblocked (git itself will error; no silent
# data loss is possible). A resolvable ref this session owns (per
# scripts/lib/stash-provenance-lib.sh's sp_is_owned) falls through unblocked. A resolvable ref
# this session does NOT own is refused, pending a `stash_pop_foreign` grant.
STASH_POP_MATCHED=0
STASH_POP_REASON=""
STASH_POP_REF=""
STASH_POP_SHA=""

STASH_POP_SEGMENTS=$(echo "$COMMAND_SCAN" | grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+stash[^;&|]*') || true
if [ -n "$STASH_POP_SEGMENTS" ]; then
  while IFS= read -r seg; do
    [ -z "$seg" ] && continue || true
    # -h/--help anywhere in the segment: help output touches nothing, fall through entirely.
    if echo "$seg" | grep -qE -- '(^|[[:space:]])(-h|--help)([[:space:]]|$)'; then
      continue
    fi
    seg_rest=$(echo "$seg" | sed -E 's/^[;&|]*[[:space:]]*git[[:space:]]+stash[[:space:]]*//')
    read -ra SPOP_TOKENS <<< "$seg_rest" || true
    SPOP_SUBCMD=""
    SPOP_REF=""
    for tok in "${SPOP_TOKENS[@]:-}"; do
      [ -z "$tok" ] && continue || true
      if [ -z "$SPOP_SUBCMD" ]; then
        case "$tok" in
          -*) continue ;;
        esac
        SPOP_SUBCMD="$tok"
        continue
      fi
      case "$tok" in
        -q|--quiet|--index) continue ;;
        -*) continue ;;
      esac
      SPOP_REF="$tok"
      break
    done
    case "$SPOP_SUBCMD" in
      pop|apply)
        [ -n "$SPOP_REF" ] || SPOP_REF="stash@{0}"
        SPOP_SHA=$(git rev-parse --verify --quiet "${SPOP_REF}^{commit}" 2>/dev/null) || SPOP_SHA=""
        if [ -z "$SPOP_SHA" ]; then
          # Unresolvable ref -- fall through; git itself will error on the bad ref.
          continue
        fi
        if [ "$SP_LIB_LOADED" = "1" ] && sp_is_owned "$SP_SESSION_ID" "$SPOP_SHA"; then
          # Owned by this session -- fall through unblocked.
          continue
        fi
        STASH_POP_MATCHED=1
        STASH_POP_REF="$SPOP_REF"
        STASH_POP_SHA="$SPOP_SHA"
        STASH_POP_REASON="git stash $SPOP_SUBCMD targets ${SPOP_REF} (${SPOP_SHA}), an entry this session did not create"
        break
        ;;
      *)
        continue
        ;;
    esac
  done <<< "$STASH_POP_SEGMENTS"
fi

if [ "$STASH_POP_MATCHED" = "1" ]; then
  # Grant check: a matching, fresh, verifying stash_pop_foreign grant authorizes exactly this
  # one pop/apply and is consumed on use. Same GRANT_REF derivation as the downstream grant
  # check further below (REMOTE="local", REF=current branch or "HEAD" if detached, FORCE="0").
  PG_LIB_CANDIDATE_SPOP="$(dirname "${BASH_SOURCE[0]}")/../scripts/lib/push-grant-lib.sh"
  SPOP_GRANTED=0
  if [ -r "$PG_LIB_CANDIDATE_SPOP" ]; then
    # shellcheck source=../scripts/lib/push-grant-lib.sh
    if source "$PG_LIB_CANDIDATE_SPOP" 2>/dev/null; then
      SPOP_GRANT_REF="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" || SPOP_GRANT_REF=""
      [ -n "$SPOP_GRANT_REF" ] && [ "$SPOP_GRANT_REF" != "HEAD" ] || SPOP_GRANT_REF="HEAD"
      if pg_grant_consume "stash_pop_foreign" "local" "$SPOP_GRANT_REF" "0" "guard-destructive-git.sh"; then
        SPOP_GRANTED=1
      elif pg_grant_consume_argv "$COMMAND" "guard-destructive-git.sh"; then
        # Open-class fallback, same as the downstream destructive-class grant check's own
        # fallback further below in this file -- see that block's predicate-composition
        # comment for the full verdict table this is one row of.
        SPOP_GRANTED=1
      fi
    fi
  fi
  if [ "$SPOP_GRANTED" = "1" ]; then
    exit 0
  fi
  echo "BLOCKED: $STASH_POP_REASON" >&2
  echo "This entry was created by another session or by the user -- popping/applying it would" >&2
  echo "succeed and silently DROP it if nothing in your tree conflicts (the exact 'push saved" >&2
  echo "nothing, then pop' incident shape: a no-op push followed by a pop that drops a foreign" >&2
  echo "entry)." >&2
  echo "Inspect it first:  git stash show -p ${STASH_POP_REF}  (resolves to ${STASH_POP_SHA})" >&2
  echo "If it is already gone, the only recovery path is:  git fsck --unreachable" >&2
  echo "To authorize popping/applying this foreign entry, run '/please stash pop' (or" >&2
  echo "'/please stash apply') first, then retry the exact same command." >&2
  echo "No snapshot marker exempts this class: a snapshot of YOUR OWN tree does nothing to make" >&2
  echo "someone else's stash entry recoverable, unlike the destructive-command classes below." >&2
  exit 2
fi

# Clean tree -> nothing to lose. Also exempts /todo's post-safety-commit reset --hard
# and git clean -fd (git-safety.md), since the safety commit makes the tree clean first.
if [ -z "$(git status --porcelain 2>/dev/null)" ]; then
  exit 0
fi

# --- Over-staging detectors ---
# Independent of the destructive-command MATCHED chain below: these block directly via their
# own exit 2 and never set MATCHED/REASON, so a fresh snapshot marker can NEVER exempt
# over-staging (see header comment for the data-loss vs. scope-pollution rationale). Both read
# $COMMAND_SCAN (quoted/commented spans already stripped above), so free-text commit messages
# (e.g. -m "fix -a bug") never false-positive, including when the message spans multiple lines.
OVERSTAGE_REASON=""

# git add -A / --all / bare "." pathspec
ADD_SEGMENTS=$(echo "$COMMAND_SCAN" | grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+add[^;&|]*') || true
if [ -n "$ADD_SEGMENTS" ]; then
  while IFS= read -r seg; do
    [ -z "$seg" ] && continue || true
    if echo "$seg" | grep -qE -- '(^|[^-])-[a-zA-Z]*A[a-zA-Z]*([[:space:]]|$)|--all([[:space:]]|$)'; then
      OVERSTAGE_REASON="git add -A (or --all) stages the entire working tree; stage explicit task-scoped paths instead"
      break
    fi
    if echo "$seg" | grep -qE -- '(^|[[:space:]])\.([[:space:]]|$)'; then
      OVERSTAGE_REASON="git add . stages the entire current directory tree; stage explicit task-scoped paths instead"
      break
    fi
    # Per-token directory/glob pathspec check (see header note above for the quoted-pathspec
    # blind spot). Strip the leading "git add" (and any leading ;/&/| separator this segment's
    # extraction regex may have captured), then skip any flag token (starts with "-", including
    # the bare "--" separator) and test each remaining pathspec token for directory-or-glob
    # shape. `read -ra` (not unquoted word-splitting) is used deliberately so the shell's own
    # pathname expansion never silently consumes a literal glob token before it can be inspected.
    seg_rest=$(echo "$seg" | sed -E 's/^[;&|]*[[:space:]]*git[[:space:]]+add[[:space:]]*//')
    read -ra ADD_TOKENS <<< "$seg_rest" || true
    for tok in "${ADD_TOKENS[@]:-}"; do
      [ -z "$tok" ] && continue || true
      case "$tok" in
        -*) continue ;;
      esac
      if [[ "$tok" == */ ]] || [ -d "$tok" ]; then
        OVERSTAGE_REASON="git add with a directory pathspec ('$tok') stages every modified file under it; stage explicit task-scoped paths instead"
        break
      fi
      if echo "$tok" | grep -q '[*?[]'; then
        OVERSTAGE_REASON="git add with a glob pathspec ('$tok') stages every matching modified file; stage explicit task-scoped paths instead"
        break
      fi
    done
    if [ -n "$OVERSTAGE_REASON" ]; then
      break
    fi
  done <<< "$ADD_SEGMENTS"
fi

# git commit -a / -am / --all (bare -a is as hazardous as -am: both implicitly stage all
# tracked modifications, per git-staging-scope.md)
if [ -z "$OVERSTAGE_REASON" ]; then
  COMMIT_SEGMENTS=$(echo "$COMMAND_SCAN" | grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+commit[^;&|]*') || true
  if [ -n "$COMMIT_SEGMENTS" ]; then
    while IFS= read -r seg; do
      [ -z "$seg" ] && continue || true
      if echo "$seg" | grep -qE -- '(^|[^-])-[a-zA-Z]*a[a-zA-Z]*([[:space:]]|$)|--all([[:space:]]|$)'; then
        OVERSTAGE_REASON="git commit -a/-am (or --all) implicitly stages all tracked-file modifications; stage explicit paths and commit without -a"
        break
      fi
    done <<< "$COMMIT_SEGMENTS"
  fi
fi

if [ -n "$OVERSTAGE_REASON" ]; then
  echo "BLOCKED: $OVERSTAGE_REASON" >&2
  echo "Stage explicit, task-scoped paths per .claude/context/standards/git-staging-scope.md" >&2
  echo "(this guard has no snapshot-marker exemption for over-staging -- a snapshot does not" >&2
  echo "make scope pollution acceptable)." >&2
  exit 2
fi

MATCHED=0
REASON=""
DESTRUCTIVE_ACTION_CLASS=""

# git reset --hard
if echo "$COMMAND_SCAN" | grep -qE '(^|[;&|][[:space:]]*)git[[:space:]]+reset[^;&|]*--hard\b'; then
  MATCHED=1
  REASON="git reset --hard discards uncommitted working-tree changes"
  DESTRUCTIVE_ACTION_CLASS="reset_hard"
fi

# git checkout -- <path>  (pathspec discard form)
if [ "$MATCHED" = "0" ] && echo "$COMMAND_SCAN" | grep -qE '(^|[;&|][[:space:]]*)git[[:space:]]+checkout[^;&|]*[[:space:]]--([[:space:]]|$)'; then
  MATCHED=1
  REASON="git checkout -- <path> discards uncommitted changes to that path"
  DESTRUCTIVE_ACTION_CLASS="checkout_discard"
fi

# git restore <path>  (without --staged; --staged only unstages and is safe)
if [ "$MATCHED" = "0" ]; then
  RESTORE_SEGMENTS=$(echo "$COMMAND_SCAN" | grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+restore[^;&|]*') || true
  if [ -n "$RESTORE_SEGMENTS" ]; then
    while IFS= read -r seg; do
      [ -z "$seg" ] && continue || true
      if ! echo "$seg" | grep -q -- '--staged'; then
        MATCHED=1
        REASON="git restore <path> (without --staged) discards uncommitted working-tree changes"
        DESTRUCTIVE_ACTION_CLASS="restore_discard"
        break
      fi
    done <<< "$RESTORE_SEGMENTS"
  fi
fi

# git clean -f -d (any order/clustering, e.g. -fd, -df, -f -d, -xfd)
if [ "$MATCHED" = "0" ]; then
  CLEAN_SEGMENTS=$(echo "$COMMAND_SCAN" | grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+clean[^;&|]*') || true
  if [ -n "$CLEAN_SEGMENTS" ]; then
    while IFS= read -r seg; do
      [ -z "$seg" ] && continue || true
      HAS_F=0
      HAS_D=0
      echo "$seg" | grep -qE -- '(^|[^-])-[a-zA-Z]*f[a-zA-Z]*([[:space:]]|$)|--force' && HAS_F=1 || true
      echo "$seg" | grep -qE -- '(^|[^-])-[a-zA-Z]*d[a-zA-Z]*([[:space:]]|$)' && HAS_D=1 || true
      if [ "$HAS_F" = "1" ] && [ "$HAS_D" = "1" ]; then
        MATCHED=1
        REASON="git clean -f -d permanently deletes untracked files and directories"
        DESTRUCTIVE_ACTION_CLASS="clean_fd"
        break
      fi
    done <<< "$CLEAN_SEGMENTS"
  fi
fi

# git stash drop / git stash clear
if [ "$MATCHED" = "0" ] && echo "$COMMAND_SCAN" | grep -qE '(^|[;&|][[:space:]]*)git[[:space:]]+stash[[:space:]]+(drop|clear)\b'; then
  MATCHED=1
  REASON="git stash drop/clear permanently discards stashed changes"
  DESTRUCTIVE_ACTION_CLASS="stash_drop"
fi

# bare git stash / git stash push, whole-tree OR pathspec-scoped -- reverts the working tree
# (or, for the pathspec form, the named path(s)) to HEAD. Under a solo tree this is reversible
# (a later `git stash pop` restores it); under CONCURRENT WRITERS sharing one tree it is not
# reliably reversible, because a sibling can write the same path while the stash is outstanding,
# causing the later `pop` to abort ("local changes would be overwritten") and strand the changes
# inside the stash entry. The hazard is the push itself, not the tree's extent: a pathspec push
# reverts fewer paths, not zero. See rules/git-workflow.md's "Forbidden on a dirty tree" list and
# context/standards/git-workflow-narrative.md's "Bare git stash Incident and Full Detail" section
# for the full rationale and the measured incident (a pathspec `--keep-index` push that reverted
# one file's working-tree content mid-phase; the agent noticed and popped the stash, but nothing
# in the guard would have caught it had the agent not noticed).
#
# `--keep-index` does not change this verdict: for a path with only UNSTAGED edits -- the
# measured incident's shape -- `--keep-index` and the flagless form both revert the path to
# HEAD. It is protective only for an already-STAGED path, which is not this detector's blast
# radius to distinguish (it would need pathspec resolution plus a `git diff` call on every Bash
# call); that narrower case remains reachable through the snapshot exemption below.
#
# `git stash pop`/`apply`/`list`/`show`/`branch`/`drop`/`clear`/`create`/`store` and
# `-h`/`--help` all fall through to another detector (drop/clear) or out of this detector
# entirely (git itself refuses rather than silently discarding on a conflicting pop/apply --
# Item 8 -- and list/show/branch/create/store/help touch nothing).
#
# Per-segment extraction follows the established idiom used by every other detector in this
# chain; per-token walk follows the directory/glob `git add` detector's `read -ra` approach
# rather than a full tokenizer. `-m`/`--message` is treated as a value-taking flag so its
# argument is never mistaken for a subcommand or for a pathspec-after-`--` token.
if [ "$MATCHED" = "0" ]; then
  STASH_SEGMENTS=$(echo "$COMMAND_SCAN" | grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+stash[^;&|]*') || true
  if [ -n "$STASH_SEGMENTS" ]; then
    while IFS= read -r seg; do
      [ -z "$seg" ] && continue || true
      # -h/--help anywhere in the segment: help output touches nothing, fall through entirely.
      if echo "$seg" | grep -qE -- '(^|[[:space:]])(-h|--help)([[:space:]]|$)'; then
        continue
      fi
      seg_rest=$(echo "$seg" | sed -E 's/^[;&|]*[[:space:]]*git[[:space:]]+stash[[:space:]]*//')
      read -ra STASH_TOKENS <<< "$seg_rest" || true
      STASH_SUBCMD=""
      stash_skip_next=0
      for tok in "${STASH_TOKENS[@]:-}"; do
        [ -z "$tok" ] && continue || true
        if [ "$stash_skip_next" = "1" ]; then
          stash_skip_next=0
          continue
        fi
        case "$tok" in
          -m|--message) stash_skip_next=1; continue ;;
          -*) continue ;;
        esac
        STASH_SUBCMD="$tok"
        break
      done
      case "$STASH_SUBCMD" in
        list|show|pop|apply|branch|drop|clear|create|store)
          # Not this detector's business: read-only/recovery/misc forms, or already handled
          # above (drop/clear). Fall through to the next segment or detector.
          continue
          ;;
        push)
          # Inspect for a `--` separator followed by at least one non-flag token (a real
          # pathspec). An empty separator (nothing after `--`) still blocks, per the
          # over-permissive-exemption risk. A pathspec match blocks too (see the rationale
          # comment above this detector): the hazard is the push itself, not the tree's extent.
          stash_has_path_after_sep=0
          stash_seen_sep=0
          for tok in "${STASH_TOKENS[@]:-}"; do
            [ -z "$tok" ] && continue || true
            if [ "$stash_seen_sep" = "0" ]; then
              [ "$tok" = "--" ] && stash_seen_sep=1
              continue
            fi
            case "$tok" in
              -*) continue ;;
              *) stash_has_path_after_sep=1; break ;;
            esac
          done
          MATCHED=1
          if [ "$stash_has_path_after_sep" = "1" ]; then
            REASON="git stash push with a pathspec discards the working-tree content for the named path(s); --keep-index does not change that for an unstaged edit; under concurrent writers a later git stash pop can be refused, stranding the changes inside a stash entry"
          else
            REASON="git stash push (whole-tree, no pathspec) reverts the working tree; under concurrent writers a later git stash pop can be refused, stranding the changes inside a stash entry"
          fi
          DESTRUCTIVE_ACTION_CLASS="stash_revert"
          break
          ;;
        "")
          # Bare `git stash`, or flag-only forms (-u / --include-untracked / -k / -m <msg>):
          # implicit push, whole-tree, no pathspec -- same hazard as the explicit push form.
          MATCHED=1
          REASON="bare/whole-tree git stash reverts the working tree; under concurrent writers a later git stash pop can be refused, stranding the changes inside a stash entry"
          DESTRUCTIVE_ACTION_CLASS="stash_revert"
          break
          ;;
        *)
          # Unrecognized subcommand (e.g. the deprecated `save`) -- not this detector's
          # business; fall through rather than guess.
          continue
          ;;
      esac
    done <<< "$STASH_SEGMENTS"
  fi
fi

# forced git checkout / git switch (-f / --force) -- can silently overwrite local changes
if [ "$MATCHED" = "0" ]; then
  FORCED_SEGMENTS=$(echo "$COMMAND_SCAN" | grep -oE '(^|[;&|][[:space:]]*)git[[:space:]]+(checkout|switch)[^;&|]*') || true
  if [ -n "$FORCED_SEGMENTS" ]; then
    while IFS= read -r seg; do
      [ -z "$seg" ] && continue || true
      if echo "$seg" | grep -qE -- '(^|[^-])-[a-zA-Z]*f[a-zA-Z]*([[:space:]]|$)|--force'; then
        MATCHED=1
        REASON="forced git checkout/switch (-f/--force) can silently overwrite uncommitted changes"
        DESTRUCTIVE_ACTION_CLASS="checkout_discard"
        break
      fi
    done <<< "$FORCED_SEGMENTS"
  fi
fi

if [ "$MATCHED" = "0" ]; then
  exit 0
fi

# --- Grant check (consent-gated push/destructive-action enforcement) --------------------------
# Inserted at exactly this point: AFTER the clean-tree early exit, AFTER the concurrency-gated
# history-rewrite predicate (which keeps its own exit 2 and GUARD_ALLOW_HISTORY_REWRITE=1
# override, untouched above), and at the SAME structural point the pre-existing snapshot-marker
# freshness check below already occupies -- i.e. only once the hook has already decided this
# command would otherwise be blocked. A matching, fresh, verifying grant authorizes exactly the
# ONE already-matched destructive action (reset_hard | clean_fd | checkout_discard |
# restore_discard | stash_drop | stash_revert, set alongside REASON/MATCHED above) and is
# consumed on use.
# Grant REMOTE/REF/FORCE have no meaning for a local destructive action (there is no remote);
# the fixed sentinel REMOTE="local", REF=<current branch, or "HEAD" if detached>, FORCE="0" is
# used uniformly so the grant KV format's required fields stay satisfied without inventing a
# second schema. This check is UNREACHABLE from the over-staging block above (which already
# exited 2 unconditionally, with no snapshot-marker OR grant exemption of any kind) -- so a
# destructive grant can never exempt over-staging by construction, not merely by convention.
#
# Open-class fallback (PREDICATE-COMPOSITION VERDICT, settled form by form; see the task's Phase
# 2 "guard-destructive-git.sh interaction" obligation): a live git_command grant whose
# canonicalized ARGV equals this exact $COMMAND ALSO authorizes it, tried only AFTER the
# class-specific lookup above fails -- the open class reaching exactly the six classes below
# (reset_hard, clean_fd, checkout_discard, restore_discard, stash_drop, stash_revert), plus the
# separate stash_pop_foreign check further up, by construction, never by widening what MATCHED
# already decided. Verdicts for the hook's remaining refusal surfaces, stated once here rather
# than re-derived at each:
#   - The six destructive classes above: REACHES. A matching open-class grant consumes exactly
#     like a matching named-class one; see pg_grant_consume_argv's own header.
#   - stash_pop_foreign (the tree-state-blind foreign-pop predicate, further up this file):
#     REACHES, via the identical fallback added at that predicate's own grant-check site.
#   - The over-staging detectors (git add -A/./dir/glob, git commit -a/-am/--all): NEVER
#     REACHES. Those detectors exit 2 unconditionally, before MATCHED is even set and before any
#     grant of any kind is looked up -- this fallback sits structurally AFTER that point and is
#     unreachable from it by construction, not merely by convention (same property the
#     pre-existing comment above already states for the named-class check).
#   - The concurrency-gated history-rewrite predicate (bare `git commit --amend`, a HEAD-moving
#     `git reset`): NEVER REACHES, deliberately. A grant of any class -- named or open --
#     represents the REQUESTING USER's own intent; it says nothing about whether a DIFFERENT
#     dispatched writer is live in this same repository right now. Wiring either grant check
#     into that predicate would let a correctly-authorized solo action silently rewrite a commit
#     a concurrent session just made. The owner ruling is fully open on WHICH commands are
#     mintable, not on whether a grant substitutes for the concurrency check this predicate
#     performs -- the sole override for that predicate stays the existing operator-only
#     GUARD_ALLOW_HISTORY_REWRITE=1 prefix, never a grant.
if [ -n "${DESTRUCTIVE_ACTION_CLASS:-}" ]; then
  PG_LIB_CANDIDATE="$(dirname "${BASH_SOURCE[0]}")/../scripts/lib/push-grant-lib.sh"
  if [ -r "$PG_LIB_CANDIDATE" ]; then
    # shellcheck source=../scripts/lib/push-grant-lib.sh
    if source "$PG_LIB_CANDIDATE" 2>/dev/null; then
      GRANT_REF="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" || GRANT_REF=""
      [ -n "$GRANT_REF" ] && [ "$GRANT_REF" != "HEAD" ] || GRANT_REF="HEAD"
      if pg_grant_consume "$DESTRUCTIVE_ACTION_CLASS" "local" "$GRANT_REF" "0" "guard-destructive-git.sh"; then
        exit 0
      fi
      if pg_grant_consume_argv "$COMMAND" "guard-destructive-git.sh"; then
        exit 0
      fi
    fi
  fi
fi

# Destructive pattern matched on a dirty tree: check for a fresh, unconsumed snapshot marker.
NOW=$(date +%s)
BEST_MARKER=""
BEST_TS=0
MARKERS=$(find specs -maxdepth 3 -name ".git-snapshot-marker" -type f 2>/dev/null) || true
if [ -n "$MARKERS" ]; then
  while IFS= read -r m; do
    [ -z "$m" ] && continue || true
    ts=$(grep -m1 '^TIMESTAMP=' "$m" 2>/dev/null | cut -d= -f2) || true
    if [[ "$ts" =~ ^[0-9]+$ ]] && [ "$ts" -gt "$BEST_TS" ]; then
      BEST_TS="$ts"
      BEST_MARKER="$m"
    fi
  done <<< "$MARKERS"
fi

if [ -n "$BEST_MARKER" ]; then
  AGE=$(( NOW - BEST_TS ))
  if [ "$AGE" -ge 0 ] && [ "$AGE" -le "$FRESHNESS_WINDOW" ]; then
    rm -f "$BEST_MARKER"
    exit 0
  fi
fi

echo "BLOCKED: $REASON" >&2
echo "The working tree has uncommitted changes and this command would discard them." >&2
if [ "${DESTRUCTIVE_ACTION_CLASS:-}" = "stash_revert" ]; then
  echo "A git stash (whole-tree OR pathspec-scoped) is refused on a shared tree: a sibling" >&2
  echo "writer may land a commit on the same path while the stash is outstanding, so the" >&2
  echo "eventual 'git stash pop' can abort and strand your changes inside the stash entry." >&2
  echo "--keep-index does not change this for a path with only unstaged edits." >&2
  echo "Non-destructive alternatives that need no stash at all:" >&2
  echo "  - git show HEAD:<path>        (read the committed version, tree untouched)" >&2
  echo "  - git diff HEAD -- <path>     (read the uncommitted diff, tree untouched)" >&2
  echo "  - copy the file(s) of interest to your scratchpad directory before proceeding" >&2
  echo "If you genuinely need to stash, take a snapshot first:" >&2
  echo "  bash .claude/scripts/git-snapshot.sh <task-number>" >&2
  echo "If a destructive or tree-wide git action already ran this session, run the post-" >&2
  echo "incident checklist at context/standards/post-incident-verification-checklist.md --" >&2
  echo "it checks pre-session uncommitted tree state FIRST, because a reverted file matches" >&2
  echo "HEAD and reads as clean, and that state has no other recovery path once the stash" >&2
  echo "entry is gone." >&2
fi
echo "Run 'bash .claude/scripts/git-snapshot.sh <task-number>' first to take a recoverable" >&2
echo "snapshot (writes a .patch under the task directory + a stash backup), then retry." >&2
echo "Pass the task number explicitly: the no-argument form only resolves when exactly one" >&2
echo "task in specs/state.json is 'implementing', which does not hold with several in flight." >&2
echo "The default mode REVERTS the working tree -- intended here, immediately before a" >&2
echo "destructive command. Use --no-revert only if you intend to keep working afterwards." >&2
exit 2

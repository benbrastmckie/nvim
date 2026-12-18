#!/usr/bin/env bash
# push-grant-lib.sh — single source of truth for the consent-gated git-push grant primitives.
#
# Sourced (never executed) by: hooks/please-grant.sh (the mint path), hooks/guard-git-push.sh
# (the push guard), scripts/git-push-granted.sh (the sanctioned wrapper), and
# hooks/guard-destructive-git.sh (the destructive-action grant check). There is exactly ONE
# implementation of mint/verify/consume so the security-critical logic is never duplicated.
#
# CONTRACT (mirrors scripts/lib/common.sh's own contract):
#   - Sets no shell options (no `set -e`, no `set -u`, no `set -o pipefail`) -- sourcing this
#     file must never change the calling shell's error-handling behavior.
#   - The grant store (pg_grant_dir, default specs/.push-grant) resolves against a SINGLE ROOT,
#     not the caller's bare CWD: pg_project_root (below) anchors on this library's OWN file
#     location (PG_LIB_DIR), via `git -C "$PG_LIB_DIR" rev-parse --show-toplevel`, so a mint
#     performed in the invocation repository and a consume attempted while CWD has moved into a
#     nested package repository (a vendored dependency checkout, a submodule -- itself its own
#     git work tree) still resolve the SAME store, because the anchor is the library's own
#     location, never the caller's current directory. This replaced a bare CWD-relative default
#     that silently disagreed across the two call sites whenever CWD differed between mint and
#     consume (see the task's MEASURED FACTS: "A grant minted in one root was not found from a
#     nested package repository"). PUSH_GRANT_DIR remains the escape-hatch override, used
#     verbatim (CWD-relative exactly as before this change) by the three fixture suites for
#     per-test isolation -- fixture isolation is a PROPERTY OF THE OVERRIDE PATH, never of the
#     default, so widening the default's anchor does not disturb it. PUSH_GRANT_PROJECT_ROOT is a
#     second, narrower override consulted only by pg_project_root itself (not by pg_grant_dir
#     directly), letting a test pin pg_project_root's answer without needing to fabricate a
#     second on-disk git repository -- see pg_project_root's own header for why the single-use
#     grant store's path resolution otherwise cannot be test-isolated AND exercise the real
#     default-resolution code path at once. The one exception to single-root anchoring is the
#     HMAC key, which is intentionally OUTSIDE the repo (see below) and is therefore resolved via
#     XDG_STATE_HOME, not cwd or PG_LIB_DIR.
#   - FAIL-CLOSED EVERYWHERE: every verification function returns non-zero ("no grant" / "not
#     authorized") on any missing field, unreadable file, bad HMAC, expired timestamp, mismatched
#     target, or undeterminable default branch. This is a deliberate DIVERGENCE from
#     git-commit-scoped.sh's mutex, which fails OPEN (proceeds unserialized) on lock-acquire
#     failure because the worst residual case there is a safe index.lock race. A push grant has
#     no such safe residual: an unverifiable grant must never be read as "grant present."
#   - The guarantee this library provides is grant PROVENANCE ("this was minted by a literal
#     human prompt submission"), NOT key confidentiality. A same-user shell process can read
#     anything a hook can read; the HMAC raises the bar against a model-authored forgery, it does
#     not make the grant store a secret. State this honestly wherever the guarantee is described.
#
# Grant file format (KEY=VALUE, one field per line, extending the .git-snapshot-marker
# precedent in scripts/git-snapshot.sh): VERSION, TIMESTAMP, ACTION_CLASS, REMOTE, REF, FORCE,
# HEAD_SHA, REQUEST_TEXT (base64 -- the one field with unconstrained free-text input, so it
# cannot inject a newline and desynchronize line-based parsing), MINT_SOURCE, then HMAC last.
# HEAD_SHA holds the named ref's own commit (resolved via refs/heads/<REF>) for ACTION_CLASS
# push_branch, and HEAD's commit for every other action class -- the field name is retained
# unchanged across that split; see pg_grant_mint's and pg_grant_find_match's own binding sites.
# HMAC-SHA256 is computed with the key from pg_key_path() over every PRECEDING line verbatim
# (the file's own bytes before the HMAC line is appended) -- recomputed at verify time by
# `grep -v '^HMAC='` against the file directly, never via a command-substitution round trip,
# which would silently strip trailing newlines and desynchronize the digest.
#
# ACTION_CLASS vocabulary (PG_ACTION_CLASSES below) starts at push_branch|push_tag (Phase 2) and
# is extended by Phase 5 to add the destructive-guard classes (reset_hard, clean_fd,
# checkout_discard, restore_discard, stash_drop, stash_revert) -- this is the single place that
# list is defined for VALIDATION: guard-destructive-git.sh's grant check reads it from here, and
# pg_grant_mint/verify fail closed on any name not in it. It is NOT the single place for
# MINTABILITY, though: a class also needs its own recognition arm in please-grant.sh's
# `case "$TEXT"` grammar (and its accepted-forms error text) before a user can actually mint a
# grant for it via /please -- see that file's own cross-reference comment near its `case` block.
# A new class is registered at BOTH places, or the grant route silently can't produce it even
# though the snapshot-marker route still works.
#
# Key storage: ${XDG_STATE_HOME:-$HOME/.local/state}/claude-agent-system/push-grant.key, mode
# 0600, OUTSIDE the repo -- because .claude/ is wipe-and-regenerate disposable (see
# rules/source-store-deploy-boundary.md) and a key living there would need its own ignore rule
# in every consumer repo. PUSH_GRANT_KEY_PATH overrides this for test isolation (never used in
# production call sites); PUSH_GRANT_DIR overrides the grant directory for the same reason.
#
# Audit: buffer-then-flush, NOT a direct append. pg_grant_mint and pg_grant_consume each call
# pg_audit_buffer (not pg_events_append_observable) to write their push_grant_issued /
# push_grant_consumed record into a pending-audit file inside the grant directory -- never
# straight into the tracked specs/events.jsonl. The reason: pg_grant_mint is called from a
# UserPromptSubmit hook (please-grant.sh) and pg_grant_consume from a PreToolUse hook
# (guard-git-push.sh), both of which run BEFORE the command body they fire for. A direct,
# synchronous append there would dirty a tracked file ahead of that command's own precondition
# read -- concretely, it made skill-tag's clean-tree check in its "Validate Git State" step
# unsatisfiable in any repository that tracks specs/events.jsonl, since the mint hook itself
# was the thing dirtying the tree the check then refused on. pg_audit_flush drains the buffer,
# and is called unconditionally from hooks/events-log-lifecycle.sh's Stop/SubagentStop
# handling -- the one pipeline point guaranteed to run after the WHOLE current turn's command
# body and strictly before the next turn's UserPromptSubmit (see that hook's own header
# "ORDERING INVARIANT" paragraph). pg_grant_revoke deliberately does NOT touch the buffer or
# flush it: a grant that is minted and then revoked (or otherwise abandoned, refused, or
# expired) still has its push_grant_issued record flushed unconditionally on the next flush,
# exactly like a consumed one -- the minted-but-unused case is the forensically interesting one
# and must never be special-cased away. A flushed event's own `timestamp` field is FLUSH time
# (the one real append, never backdated); the true mint/consume moment is carried in the
# event's `detail.recorded_at` field (see context/formats/events-format.md's buffer-then-flush
# subsection for the full pattern and this timestamp-semantics statement).
#
# pg_events_append_observable itself (below) is unchanged and still the ONE real writer to
# specs/events.jsonl -- used directly by pg_audit_flush's drain loop, never by pg_grant_mint or
# pg_grant_consume. It still carries its own non-fatal contract (identical to
# hooks/events-log-lifecycle.sh's own helper): a missing/failing events-append.sh (e.g. a flat
# test fixture with no nested .claude/scripts/ tree, or a direct source-store invocation where
# events-append.sh's own deploy-root-guard would reject it) never blocks anything. Tests that
# assert the audit record build a nested fixture (.claude/scripts/{events-append.sh,
# lib/common.sh,deploy-root-guard.sh}) the way scripts/tests/test-subagent-postflight-marker.sh
# already does, rather than relying on the flat single-hook fixture style, and flush the buffer
# through that same deployed-shaped library copy before reading specs/events.jsonl.

PG_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PG_SCRIPTS_DIR="$(cd "${PG_LIB_DIR}/.." && pwd)"
PG_EVENTS_APPEND="${PG_SCRIPTS_DIR}/events-append.sh"

# Sourced unconditionally (never executed) so common_session_id is always available to
# pg_session_id below, even from a hook (please-grant.sh, guard-git-push.sh) that has no
# session_id of its own and does not otherwise source lib/common.sh. This is the single-source
# session-ID generator every *.sh file must use -- see common.sh's own header; a second inline
# inline duplicate session-id generator here would trip test-common-lib.sh's single-source
# assertion (that lint greps for the literal pattern this comment deliberately avoids spelling).
# shellcheck source=./common.sh
source "${PG_LIB_DIR}/common.sh" 2>/dev/null || true

PG_EXPIRY_WINDOW="${PG_EXPIRY_WINDOW:-600}"
# gh_review is the one class that is not a git action: it authorizes exactly one outward
# GitHub submission (a pull-request review, a pull-request comment or an issue comment), and is
# consumed by hooks/guard-gh-write.sh. Its fields are reused, not reinterpreted: REMOTE holds
# the repo slug (owner/name), REF the pull-request or issue number, FORCE always "0". HEAD_SHA
# binds the grant to the local HEAD at mint time exactly as every non-push_branch class does.
PG_ACTION_CLASSES="push_branch push_tag reset_hard clean_fd checkout_discard restore_discard stash_drop stash_revert stash_pop_foreign gh_review"

# PG_TARGET_REPO_SAME -- the sentinel TARGET_REPO value written whenever no explicit
# cross-repository target was named at mint or match time. An empty TARGET_REPO value is never
# written to a grant body: every grant carries either this sentinel or a resolved absolute
# toplevel path, so the field's presence/absence is never itself a signal.
PG_TARGET_REPO_SAME="(same-repo)"

# --- Path resolution ---------------------------------------------------------------------

# pg_project_root -- echoes the single root pg_grant_dir()'s DEFAULT anchors against, never
# CWD-dependent. Resolution order:
#   1. PUSH_GRANT_PROJECT_ROOT, if set -- a TEST-ONLY override (never used in production call
#      sites) that lets a fixture pin the answer directly, because $PHOOK/$LIB in the three
#      grant suites always resolve to THIS repository's real deployed-or-source-store files
#      (common_test_resolve_subject), never a fixture-local copy -- so the git-toplevel-of-
#      PG_LIB_DIR strategy below would otherwise always answer with the real dev repository's
#      own root, defeating per-test fixture isolation for exactly the one new case (Phase 1's
#      nested-repository mint-then-consume test) that needs to exercise the DEFAULT resolution
#      path without touching the real repository's specs/.push-grant.
#   2. `git -C "$PG_LIB_DIR" rev-parse --show-toplevel` -- anchors on the directory containing
#      THIS library file (not the caller's CWD), which in production is always this library's
#      one real deployed (.claude/scripts/lib/) or source-store
#      (agent-system/extensions/core/scripts/lib/) location inside the invocation repository's
#      own git work tree. A nested package repository has its own .git boundary and is never
#      where this library file itself lives, so this answer is stable across every CWD depth.
#   3. common_repo_root "$PG_LIB_DIR" 3 -- non-git fallback (common_repo_root is sourced above
#      via common.sh); the "3" assumes the deployed depth (scripts/lib -> scripts -> .claude ->
#      root) since a non-git tree is overwhelmingly the deployed case, not a direct source-store
#      invocation (the latter is always itself inside this repository's git work tree, so tier 2
#      above resolves it first).
# Echoes empty string on total failure (never a non-zero-exit without stdout caught by a
# caller that doesn't check it) -- pg_grant_dir falls back to the pre-existing bare CWD-relative
# default in that case, i.e. no worse than before this change.
pg_project_root() {
  if [ -n "${PUSH_GRANT_PROJECT_ROOT:-}" ]; then
    echo "$PUSH_GRANT_PROJECT_ROOT"
    return 0
  fi
  local root
  root="$(cd "$PG_LIB_DIR" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null)"
  if [ -z "$root" ] && command -v common_repo_root >/dev/null 2>&1; then
    root="$(common_repo_root "$PG_LIB_DIR" 3)"
  fi
  echo "$root"
}

# pg_grant_dir -- see this file's CONTRACT header "single root" paragraph. PUSH_GRANT_DIR,
# when set, is echoed verbatim (CWD-relative exactly as before this change -- every existing
# fixture-isolation call site relies on this). Otherwise anchors on pg_project_root's single
# root; falls back to the bare CWD-relative default (pre-existing behavior) only if that root
# cannot be resolved at all.
pg_grant_dir() {
  if [ -n "${PUSH_GRANT_DIR:-}" ]; then
    echo "$PUSH_GRANT_DIR"
    return 0
  fi
  local root
  root="$(pg_project_root)"
  if [ -n "$root" ]; then
    echo "${root}/specs/.push-grant"
  else
    echo "specs/.push-grant"
  fi
}

pg_key_path() {
  echo "${PUSH_GRANT_KEY_PATH:-${XDG_STATE_HOME:-$HOME/.local/state}/claude-agent-system/push-grant.key}"
}

# pg_repo_contained <candidate_toplevel> <invocation_toplevel> -- 0 (true) iff candidate is a
# strict descendant of invocation after trailing-slash normalization. Purpose-built and
# deliberately FAIL-CLOSED: this is a security boundary (which repositories --repo-dir may ever
# name), not the file_scope Containment rule's deliberately fail-OPEN posture
# (containment-predicate-lib.sh). Do not reuse that predicate here or source that library from
# this one. Returns non-zero on: either argument empty, either argument not absolute, candidate
# equal to invocation (equality is never containment), or candidate not nested under invocation.
pg_repo_contained() {
  local candidate="$1" invocation="$2"
  [ -n "$candidate" ] && [ -n "$invocation" ] || return 1
  case "$candidate" in /*) ;; *) return 1 ;; esac
  case "$invocation" in /*) ;; *) return 1 ;; esac
  candidate="${candidate%/}"
  invocation="${invocation%/}"
  [ "$candidate" != "$invocation" ] || return 1
  case "$candidate" in
    "${invocation}/"*) return 0 ;;
    *) return 1 ;;
  esac
}

# pg_target_repo_resolve <path> -- echoes `git -C "<path>" rev-parse --show-toplevel`'s output
# and returns 0 on success; echoes nothing and returns non-zero on any failure (not a git
# repository, unreadable, nonexistent). Never trusts the raw argument itself as a path to
# store -- only this function's own resolved, absolute toplevel output is ever written into a
# grant.
pg_target_repo_resolve() {
  local path="$1" toplevel
  [ -n "$path" ] || return 1
  toplevel="$(git -C "$path" rev-parse --show-toplevel 2>/dev/null)" || return 1
  [ -n "$toplevel" ] || return 1
  echo "$toplevel"
  return 0
}

# --- Key lifecycle -------------------------------------------------------------------------

# pg_key_mode_ok <path> -- 0 iff the file exists and its permission mode is exactly 600.
pg_key_mode_ok() {
  local key="$1" mode
  [ -f "$key" ] || return 1
  mode="$(stat -c '%a' "$key" 2>/dev/null)" || mode="$(stat -f '%Lp' "$key" 2>/dev/null)" || return 1
  [ "$mode" = "600" ]
}

# pg_key_ensure -- create the key directory (0700) and the key itself (0600, 32 random bytes
# hex-encoded) on first use. Refuses (returns non-zero) if the key already exists with a
# looser-than-0600 mode, rather than silently trusting or re-tightening it.
pg_key_ensure() {
  local key_path key_dir
  key_path="$(pg_key_path)"
  key_dir="$(dirname "$key_path")"
  mkdir -p "$key_dir" 2>/dev/null || return 1
  chmod 700 "$key_dir" 2>/dev/null || true
  if [ -f "$key_path" ]; then
    pg_key_mode_ok "$key_path"
    return $?
  fi
  local tmp
  tmp="$(mktemp "${key_dir}/.push-grant.key.XXXXXX" 2>/dev/null)" || return 1
  if ! od -An -N32 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n' > "$tmp" 2>/dev/null; then
    rm -f "$tmp"
    return 1
  fi
  chmod 600 "$tmp" 2>/dev/null || { rm -f "$tmp"; return 1; }
  mv "$tmp" "$key_path" 2>/dev/null || { rm -f "$tmp"; return 1; }
  return 0
}

# --- Grant directory lifecycle ---------------------------------------------------------------

# pg_dir_ensure -- create specs/.push-grant/ (0700) and a self-contained ".gitignore" (content
# "*") on first use, so the directory is self-ignoring in every consumer repo with no edit to
# any top-level .gitignore anywhere (root-files/.gitignore is itself deployed to .claude/
# .gitignore and only covers paths inside it -- verified during planning).
pg_dir_ensure() {
  local dir
  dir="$(pg_grant_dir)"
  mkdir -p "$dir" 2>/dev/null || return 1
  chmod 700 "$dir" 2>/dev/null || true
  if [ ! -f "${dir}/.gitignore" ]; then
    printf '*\n' > "${dir}/.gitignore" 2>/dev/null || return 1
  fi
  return 0
}

pg_consumed_ledger_path() {
  echo "$(pg_grant_dir)/.consumed"
}

# pg_audit_buffer_path / pg_audit_buffer_lock_path -- the deferred-audit pending buffer and its
# sibling lock file, both inside the grant directory (so the buffer inherits pg_dir_ensure's
# self-ignoring ".gitignore" of literal "*" with no new ignore rule anywhere). The lock is a
# SEPARATE path from specs/.events.lock (the real log's own lock) so a buffer append/flush never
# contends with an unrelated events-append.sh call elsewhere in the system. See pg_audit_buffer
# and pg_audit_flush below for the buffer-then-flush design this pair supports.
pg_audit_buffer_path() {
  echo "$(pg_grant_dir)/.pending-audit.jsonl"
}

pg_audit_buffer_lock_path() {
  echo "$(pg_grant_dir)/.pending-audit.lock"
}

# pg_hmac_already_consumed <hmac> -- 0 (true) iff this exact HMAC value has already been
# recorded as consumed. This closes the gap that delete-on-use alone does NOT: deletion
# prevents a grant from being found via the normal directory glob, but it does nothing if the
# exact same bytes are ever written back to disk (e.g. a stray backup, a restore, a race) --
# the file would then be byte-identical to a legitimate unconsumed grant and would re-verify
# and re-match perfectly. The ledger is independent of the file's existence: once an HMAC has
# been consumed, it can never authorize again, no matter how the file reappears. A missing
# ledger is the normal starting state (nothing has ever been consumed yet) and correctly means
# "not consumed" -- this is not a fail-open gap, it is the correct empty-set answer.
pg_hmac_already_consumed() {
  local hmac="$1" ledger
  [ -n "$hmac" ] || return 1
  ledger="$(pg_consumed_ledger_path)"
  [ -f "$ledger" ] || return 1
  grep -qxF "$hmac" "$ledger" 2>/dev/null
}

# pg_hmac_record_consumed <hmac> -- appends <hmac> to the consumed ledger. Append-only,
# never truncated or rewritten; the ledger lives under specs/.push-grant/, already covered by
# that directory's self-ignoring ".gitignore" (content "*").
pg_hmac_record_consumed() {
  local hmac="$1" ledger
  [ -n "$hmac" ] || return 1
  pg_dir_ensure || return 1
  ledger="$(pg_consumed_ledger_path)"
  printf '%s\n' "$hmac" >> "$ledger" 2>/dev/null
}

pg_new_grant_path() {
  local dir ts rand
  dir="$(pg_grant_dir)"
  ts="$(date -u +%s)" || ts="0"
  rand="$(od -An -N4 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')"
  [ -n "$rand" ] || rand="${RANDOM}${RANDOM}"
  echo "${dir}/grant-${ts}-${rand}.kv"
}

# --- Default-branch determination ----------------------------------------------------------

# pg_default_branch <remote> -- echoes the determined default branch name and returns 0, or
# echoes nothing and returns 1 if it cannot be determined by either tier. Two tiers only
# (symbolic-ref, then init.defaultBranch config); the fail-closed treatment of an undetermined
# result (including the "literal set {master,main}" heuristic) lives in pg_is_default_branch
# below, which is the only consumer that needs it and is where the fail-closed direction is
# actually enforced.
pg_default_branch() {
  local remote="$1" ref
  ref="$(git symbolic-ref --short "refs/remotes/${remote}/HEAD" 2>/dev/null)" || ref=""
  if [ -n "$ref" ]; then
    echo "${ref#*/}"
    return 0
  fi
  ref="$(git config --get init.defaultBranch 2>/dev/null)" || ref=""
  if [ -n "$ref" ]; then
    echo "$ref"
    return 0
  fi
  return 1
}

# pg_is_default_branch <remote> <ref> -- 0 (true) iff ref is the determined default branch, OR
# the default branch could not be determined at all (fail-closed: an undetermined repo
# configuration must never let a force form slip through for lack of a resolvable name). When
# tiers 1/2 both fail, ref literally being "master" or "main" is also treated as true (the
# literal-set heuristic from the design) -- but note this is already subsumed by the
# unconditional fail-closed return immediately below it; it is named explicitly in comments for
# intuition even though the catch-all makes the distinction moot in code.
pg_is_default_branch() {
  local remote="$1" ref="$2" default
  if default="$(pg_default_branch "$remote")"; then
    [ "$ref" = "$default" ]
    return $?
  fi
  # Undetermined via both tiers -- fail closed unconditionally (subsumes the master/main
  # literal-set heuristic for any ref, not only those two names).
  return 0
}

# --- Categorical exclusions (checked BEFORE any grant lookup) -----------------------------

# pg_categorical_excluded <action_class> <remote> <ref> <force> <is_mirror> <is_all> \
#   <is_tags_flag> <is_prune> <is_delete> <refspec_count>
# <force> is one of: 0 (no force), lease (--force-with-lease), bare (bare --force/-f).
# The boolean flags (5th-9th args) are "1"/"0", pre-parsed by the caller (guard-git-push.sh's
# argv scan); this library does not re-parse argv itself. <refspec_count> defaults to 1.
# Echoes the exclusion reason and returns 0 if excluded; echoes nothing and returns 1 otherwise.
pg_categorical_excluded() {
  local action_class="$1" remote="$2" ref="$3" force="$4"
  local is_mirror="${5:-0}" is_all="${6:-0}" is_tags_flag="${7:-0}" is_prune="${8:-0}"
  local is_delete="${9:-0}" refspec_count="${10:-1}"

  if [ "$force" = "bare" ]; then
    echo "bare --force/-f is never grant-authorizable, on any ref"
    return 0
  fi
  if [ "$force" = "lease" ]; then
    if pg_is_default_branch "$remote" "$ref"; then
      echo "any force form (including --force-with-lease) on the default branch is never grant-authorizable"
      return 0
    fi
  fi
  if [ "$is_mirror" = "1" ]; then
    echo "--mirror is never grant-authorizable"
    return 0
  fi
  if [ "$is_all" = "1" ]; then
    echo "--all is never grant-authorizable"
    return 0
  fi
  if [ "$is_tags_flag" = "1" ]; then
    echo "--tags is never grant-authorizable"
    return 0
  fi
  if [ "$is_prune" = "1" ]; then
    echo "--prune is never grant-authorizable"
    return 0
  fi
  if [ "$is_delete" = "1" ]; then
    echo "a deletion refspec (--delete) is never grant-authorizable"
    return 0
  fi
  case "$ref" in
    :*)
      echo "a deletion refspec (empty-source :ref form) is never grant-authorizable"
      return 0
      ;;
  esac
  case "$refspec_count" in
    ''|*[!0-9]*) ;;
    *)
      if [ "$refspec_count" -gt 1 ]; then
        echo "a push with more than one refspec is never grant-authorizable"
        return 0
      fi
      ;;
  esac
  echo ""
  return 1
}

# --- Grant mint / verify / match / consume ---------------------------------------------------

# pg_grant_write <action_class> <remote> <ref> <force> <head_sha> <request_text> <mint_source>
#   [target_repo]
# Low-level: writes exactly one new grant file and echoes its path on success. <force> here is
# the GRANTED force value, always one of 0|lease (bare force is never mintable -- the caller
# must have already refused via pg_categorical_excluded before calling this). <target_repo> is
# an 8th, trailing, OPTIONAL positional: every existing caller that passes only 7 arguments
# keeps writing the sentinel, byte-identically to before this field existed.
pg_grant_write() {
  local action_class="$1" remote="$2" ref="$3" force="$4" head_sha="$5" request_text="$6" mint_source="$7"
  local target_repo="${8:-}"
  [ -n "$target_repo" ] || target_repo="$PG_TARGET_REPO_SAME"
  pg_dir_ensure || return 1
  pg_key_ensure || return 1
  local key_path grant_path tmp ts reqb64
  key_path="$(pg_key_path)"
  grant_path="$(pg_new_grant_path)"
  tmp="$(mktemp "${grant_path}.XXXXXX" 2>/dev/null)" || return 1
  ts="$(date -u +%s)" || { rm -f "$tmp"; return 1; }
  reqb64="$(printf '%s' "$request_text" | base64 2>/dev/null | tr -d '\n')"
  {
    printf 'VERSION=1\n'
    printf 'TIMESTAMP=%s\n' "$ts"
    printf 'ACTION_CLASS=%s\n' "$action_class"
    printf 'REMOTE=%s\n' "$remote"
    printf 'REF=%s\n' "$ref"
    printf 'FORCE=%s\n' "$force"
    printf 'HEAD_SHA=%s\n' "$head_sha"
    printf 'REQUEST_TEXT=%s\n' "$reqb64"
    printf 'MINT_SOURCE=%s\n' "$mint_source"
    printf 'TARGET_REPO=%s\n' "$target_repo"
  } > "$tmp" 2>/dev/null || { rm -f "$tmp"; return 1; }
  local key_content hmac
  key_content="$(cat "$key_path" 2>/dev/null)" || { rm -f "$tmp"; return 1; }
  hmac="$(openssl dgst -sha256 -hmac "$key_content" "$tmp" 2>/dev/null | awk '{print $NF}')"
  [ -n "$hmac" ] || { rm -f "$tmp"; return 1; }
  printf 'HMAC=%s\n' "$hmac" >> "$tmp" 2>/dev/null || { rm -f "$tmp"; return 1; }
  mv "$tmp" "$grant_path" 2>/dev/null || { rm -f "$tmp"; return 1; }
  echo "$grant_path"
  return 0
}

# pg_grant_verify <path> -- verifies one grant file's structure and HMAC, and on success sets
# the PG_F_* globals (VERSION, TIMESTAMP, ACTION_CLASS, REMOTE, REF, FORCE, HEAD_SHA,
# REQUEST_TEXT, MINT_SOURCE, TARGET_REPO). Returns non-zero -- "no grant" -- on ANY problem:
# missing/unreadable file, a required field appearing zero or more-than-one times, a non-0600
# key, an unreadable key, an HMAC mismatch, an unknown ACTION_CLASS, a VERSION other than 1, a
# non-numeric TIMESTAMP, or a FORCE value outside {0, lease}. TARGET_REPO is required to appear
# exactly once, same as every other field -- a grant minted by the pre-TARGET_REPO schema fails
# here, which is the intended fail-closed consequence of widening the schema (see the plan's
# Risk table).
pg_grant_verify() {
  local path="$1"
  PG_F_VERSION="" PG_F_TIMESTAMP="" PG_F_ACTION_CLASS="" PG_F_REMOTE="" PG_F_REF=""
  PG_F_FORCE="" PG_F_HEAD_SHA="" PG_F_REQUEST_TEXT="" PG_F_MINT_SOURCE="" PG_F_TARGET_REPO="" PG_F_HMAC=""

  [ -n "$path" ] && [ -f "$path" ] && [ -r "$path" ] || return 1

  local field n
  for field in VERSION TIMESTAMP ACTION_CLASS REMOTE REF FORCE HEAD_SHA REQUEST_TEXT MINT_SOURCE TARGET_REPO HMAC; do
    n="$(grep -c "^${field}=" "$path" 2>/dev/null)" || n="0"
    [ "$n" = "1" ] || return 1
  done

  local key_path key_content
  key_path="$(pg_key_path)"
  pg_key_mode_ok "$key_path" || return 1
  key_content="$(cat "$key_path" 2>/dev/null)" || return 1
  [ -n "$key_content" ] || return 1

  local body_tmp computed claimed
  body_tmp="$(mktemp 2>/dev/null)" || return 1
  grep -v '^HMAC=' "$path" > "$body_tmp" 2>/dev/null || { rm -f "$body_tmp"; return 1; }
  computed="$(openssl dgst -sha256 -hmac "$key_content" "$body_tmp" 2>/dev/null | awk '{print $NF}')"
  rm -f "$body_tmp"
  [ -n "$computed" ] || return 1
  claimed="$(grep -m1 '^HMAC=' "$path" 2>/dev/null | cut -d= -f2-)"
  [ "$computed" = "$claimed" ] || return 1

  local version ts ac remote ref force sha reqtext mint target_repo
  version="$(grep -m1 '^VERSION=' "$path" | cut -d= -f2-)"
  ts="$(grep -m1 '^TIMESTAMP=' "$path" | cut -d= -f2-)"
  ac="$(grep -m1 '^ACTION_CLASS=' "$path" | cut -d= -f2-)"
  remote="$(grep -m1 '^REMOTE=' "$path" | cut -d= -f2-)"
  ref="$(grep -m1 '^REF=' "$path" | cut -d= -f2-)"
  force="$(grep -m1 '^FORCE=' "$path" | cut -d= -f2-)"
  sha="$(grep -m1 '^HEAD_SHA=' "$path" | cut -d= -f2-)"
  reqtext="$(grep -m1 '^REQUEST_TEXT=' "$path" | cut -d= -f2-)"
  mint="$(grep -m1 '^MINT_SOURCE=' "$path" | cut -d= -f2-)"
  target_repo="$(grep -m1 '^TARGET_REPO=' "$path" | cut -d= -f2-)"

  [ "$version" = "1" ] || return 1
  case "$ts" in ''|*[!0-9]*) return 1 ;; esac
  case " ${PG_ACTION_CLASSES} " in *" ${ac} "*) ;; *) return 1 ;; esac
  [ -n "$remote" ] || return 1
  [ -n "$ref" ] || return 1
  case "$force" in 0|lease) ;; *) return 1 ;; esac
  [ -n "$sha" ] || return 1
  [ -n "$mint" ] || return 1
  [ -n "$target_repo" ] || return 1

  # shellcheck disable=SC2034  # PG_F_VERSION is part of the documented 11-field PG_F_* output
  # record (see this function's own header) consumed by pg_find_matching_grant below; VERSION
  # and REQUEST_TEXT specifically are not read by today's match predicate but remain part of
  # the public per-grant record every caller can rely on being populated.
  PG_F_VERSION="$version"
  PG_F_TIMESTAMP="$ts"
  PG_F_ACTION_CLASS="$ac"
  PG_F_REMOTE="$remote"
  PG_F_REF="$ref"
  PG_F_FORCE="$force"
  PG_F_HEAD_SHA="$sha"
  # shellcheck disable=SC2034  # See PG_F_VERSION's note above.
  PG_F_REQUEST_TEXT="$reqtext"
  PG_F_MINT_SOURCE="$mint"
  PG_F_TARGET_REPO="$target_repo"
  PG_F_HMAC="$claimed"
  return 0
}

# pg_grant_fresh <timestamp> -- 0 iff 0 <= (now - timestamp) <= PG_EXPIRY_WINDOW. A future-dated
# timestamp (negative age) fails, same shape as guard-destructive-git.sh's 120s marker check.
pg_grant_fresh() {
  local ts="$1" now age
  case "$ts" in ''|*[!0-9]*) return 1 ;; esac
  now="$(date -u +%s)" || return 1
  age=$(( now - ts ))
  [ "$age" -ge 0 ] && [ "$age" -le "$PG_EXPIRY_WINDOW" ]
}

# pg_grant_find_match <action_class> <remote> <ref> <force> [target_repo] -- picks the newest
# verifying, fresh, matching grant. Sets PG_MATCH_PATH and the PG_F_* globals (via the winning
# pg_grant_verify call) on success. For action_class=push_tag, the stored REF field is the
# literal pattern "refs/tags/*" and matches any single tag ref (the tag does not exist yet when
# /tag is typed). <target_repo> is a 5th, trailing, OPTIONAL positional defaulting to the
# PG_TARGET_REPO_SAME sentinel: a grant's TARGET_REPO must equal this exactly (sentinel-to-
# sentinel or resolved-toplevel-to-resolved-toplevel) for the grant to match at all -- a grant
# minted for one repository binds to that repository and no other, by construction.
pg_grant_find_match() {
  local action_class="$1" remote="$2" ref="$3" force="$4"
  local target_repo="${5:-}"
  [ -n "$target_repo" ] || target_repo="$PG_TARGET_REPO_SAME"
  PG_MATCH_PATH=""
  local dir head_sha best_ts best_path f
  dir="$(pg_grant_dir)"
  [ -d "$dir" ] || return 1
  # head_sha holds the named ref's own commit for push_branch (ref is always a bare branch
  # name, never a full ref path, for every grammar form that can reach this class), and HEAD's
  # commit for every other action class -- must mirror pg_grant_mint's own binding exactly.
  # When a non-sentinel target_repo is given, resolve via that repository (git -C), mirroring
  # pg_grant_mint's own binding; otherwise resolve against the bare, unqualified repository
  # exactly as before this field existed.
  if [ "$action_class" = "push_branch" ]; then
    if [ "$target_repo" != "$PG_TARGET_REPO_SAME" ]; then
      head_sha="$(git -C "$target_repo" rev-parse --verify --quiet "refs/heads/${ref}" 2>/dev/null)" || return 1
    else
      head_sha="$(git rev-parse --verify --quiet "refs/heads/${ref}" 2>/dev/null)" || return 1
    fi
  else
    if [ "$target_repo" != "$PG_TARGET_REPO_SAME" ]; then
      head_sha="$(git -C "$target_repo" rev-parse HEAD 2>/dev/null)" || return 1
    else
      head_sha="$(git rev-parse HEAD 2>/dev/null)" || return 1
    fi
  fi
  [ -n "$head_sha" ] || return 1
  best_ts=-1
  best_path=""
  for f in "$dir"/grant-*.kv; do
    [ -e "$f" ] || continue
    pg_grant_verify "$f" || continue
    pg_hmac_already_consumed "$PG_F_HMAC" && continue
    pg_grant_fresh "$PG_F_TIMESTAMP" || continue
    [ "$PG_F_ACTION_CLASS" = "$action_class" ] || continue
    [ "$PG_F_REMOTE" = "$remote" ] || continue
    [ "$PG_F_FORCE" = "$force" ] || continue
    [ "$PG_F_HEAD_SHA" = "$head_sha" ] || continue
    [ "$PG_F_TARGET_REPO" = "$target_repo" ] || continue
    if [ "$action_class" = "push_tag" ]; then
      case "$ref" in refs/tags/*) ;; *) continue ;; esac
      [ "$PG_F_REF" = "refs/tags/*" ] || continue
    else
      [ "$PG_F_REF" = "$ref" ] || continue
    fi
    if [ "$PG_F_TIMESTAMP" -gt "$best_ts" ]; then
      best_ts="$PG_F_TIMESTAMP"
      best_path="$f"
    fi
  done
  [ -n "$best_path" ] || return 1
  # Re-verify the winner so PG_F_* reflects the picked grant, not whichever candidate was
  # checked last by the loop above.
  pg_grant_verify "$best_path" || return 1
  PG_MATCH_PATH="$best_path"
  return 0
}

# pg_session_id -- a best-effort session id for audit events when the caller has none handy
# (e.g. a UserPromptSubmit hook, which has no agent-system sess_* identity of its own).
# common_session_id (sourced from lib/common.sh above) is the single sanctioned generator --
# this function never duplicates its pattern inline.
pg_session_id() {
  if command -v common_session_id >/dev/null 2>&1; then
    common_session_id
    return
  fi
  echo "sess_unavailable"
}

# pg_events_append_observable <events-append.sh args...> -- non-fatal wrapper, identical
# contract to hooks/events-log-lifecycle.sh's own helper of the same shape. ALWAYS returns 0.
pg_events_append_observable() {
  if [ -z "${PG_EVENTS_APPEND:-}" ] || [ ! -x "$PG_EVENTS_APPEND" ]; then
    echo "[push-grant-lib] WARNING: events-append.sh not available at '${PG_EVENTS_APPEND:-<unset>}' -- audit event NOT recorded (non-blocking)" >&2
    return 0
  fi
  if ! "$PG_EVENTS_APPEND" "$@" >/dev/null 2>&1; then
    echo "[push-grant-lib] WARNING: events-append.sh failed -- audit event NOT recorded (non-blocking)" >&2
  fi
  return 0
}

# --- Deferred audit buffer (buffer-then-flush) -----------------------------------------------
#
# pg_audit_buffer and pg_audit_flush exist so a UserPromptSubmit/PreToolUse-time mint or
# consume never appends directly to the tracked specs/events.jsonl ahead of a command's own
# precondition read -- see this file's header "Audit:" paragraph for the full ordering-hazard
# rationale. Phase 1 adds these two functions unreferenced; pg_grant_mint/pg_grant_consume are
# rewired to call pg_audit_buffer (not pg_events_append_observable directly) in a later phase.

# pg_audit_buffer <event_type> <category> <message> <detail_json> -- appends one pending-audit
# record to the buffer under flock. Non-fatal in the same posture as
# pg_events_append_observable: ALWAYS returns 0, warns on stderr on any failure, never blocks
# the caller (pg_grant_mint / pg_grant_consume).
pg_audit_buffer() {
  local event_type="$1" category="$2" message="$3" detail_json="${4:-}"
  [ -n "$detail_json" ] || detail_json='{}'
  pg_dir_ensure || {
    echo "[push-grant-lib] WARNING: pg_audit_buffer: grant directory unavailable -- audit event NOT recorded (non-blocking)" >&2
    return 0
  }
  local buf lock session_id recorded_at line
  buf="$(pg_audit_buffer_path)"
  lock="$(pg_audit_buffer_lock_path)"
  session_id="$(pg_session_id)"
  recorded_at="$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ" 2>/dev/null)" || recorded_at=""
  line="$(jq -c -n \
    --arg event_type "$event_type" --arg category "$category" --arg message "$message" \
    --arg session_id "$session_id" --arg recorded_at "$recorded_at" --argjson detail "$detail_json" \
    '{event_type:$event_type, category:$category, message:$message, session_id:$session_id, detail:$detail, recorded_at:$recorded_at}' \
    2>/dev/null)"
  if [ -z "$line" ]; then
    echo "[push-grant-lib] WARNING: pg_audit_buffer: failed to build pending-audit JSON line -- audit event NOT recorded (non-blocking)" >&2
    return 0
  fi
  if ! ( flock -x 200; printf '%s\n' "$line" >> "$buf" ) 200>"$lock" 2>/dev/null; then
    echo "[push-grant-lib] WARNING: pg_audit_buffer: failed to append to pending-audit buffer -- audit event NOT recorded (non-blocking)" >&2
  fi
  return 0
}

# pg_audit_flush -- drains every pending-audit record into specs/events.jsonl via the existing
# pg_events_append_observable wrapper, merging each record's original mint/consume-time
# `recorded_at` into the flushed event's detail object. The flushed event's own top-level
# `timestamp` is assigned by events-append.sh at FLUSH time -- honestly reflecting when the real
# append happened, never backdated (see events-format.md's buffer-then-flush subsection for the
# full timestamp-semantics statement). Returns 0 immediately when the buffer is absent or empty.
# Fail-safe: when the events-append.sh helper itself is unavailable, the buffer is left intact
# for the next flush rather than drained into nothing -- the same missing-helper precondition
# pg_events_append_observable itself checks before ever attempting a line. The buffer is
# truncated only after every buffered line has had an append attempted through that helper; on a
# helper outage nothing is attempted and nothing is lost. Guarded by the SAME lock
# pg_audit_buffer uses, so a flush can never race a concurrent buffer append.
pg_audit_flush() {
  local buf lock
  buf="$(pg_audit_buffer_path)"
  [ -s "$buf" ] || return 0
  if [ -z "${PG_EVENTS_APPEND:-}" ] || [ ! -x "$PG_EVENTS_APPEND" ]; then
    echo "[push-grant-lib] WARNING: pg_audit_flush: events-append.sh not available at '${PG_EVENTS_APPEND:-<unset>}' -- buffered audit events NOT flushed (non-blocking, retained for next flush)" >&2
    return 0
  fi
  lock="$(pg_audit_buffer_lock_path)"
  (
    flock -x 200
    [ -s "$buf" ] || exit 0
    local line event_type category message session_id detail recorded_at merged_detail
    while IFS= read -r line || [ -n "$line" ]; do
      [ -z "$line" ] && continue
      event_type="$(printf '%s' "$line" | jq -r '.event_type // empty' 2>/dev/null)"
      category="$(printf '%s' "$line" | jq -r '.category // empty' 2>/dev/null)"
      message="$(printf '%s' "$line" | jq -r '.message // empty' 2>/dev/null)"
      session_id="$(printf '%s' "$line" | jq -r '.session_id // empty' 2>/dev/null)"
      detail="$(printf '%s' "$line" | jq -c '.detail // {}' 2>/dev/null)"
      recorded_at="$(printf '%s' "$line" | jq -r '.recorded_at // empty' 2>/dev/null)"
      [ -n "$detail" ] || detail='{}'
      merged_detail="$(jq -c -n --argjson base "$detail" --arg recorded_at "$recorded_at" \
        '$base + {recorded_at: $recorded_at}' 2>/dev/null)"
      [ -n "$merged_detail" ] || merged_detail="$detail"
      pg_events_append_observable --event-type "$event_type" --category "$category" \
        --session "$session_id" --message "$message" --detail-json "$merged_detail"
    done < "$buf"
    : > "$buf"
    rm -f "$buf" 2>/dev/null || true
  ) 200>"$lock"
  return 0
}

# pg_grant_mint <action_class> <remote> <ref> <force> <head_sha> <request_text> <mint_source>
#   [target_repo]
# Writes a grant and BUFFERS a push_grant_issued audit event (never appends to
# specs/events.jsonl directly -- see pg_audit_buffer above and this file's header "Audit:"
# paragraph); echoes the grant path on success. Deliberately buffered rather than appended:
# this is called from a UserPromptSubmit hook (please-grant.sh), which runs BEFORE the command
# body it mints for, so an unconditional direct append here would dirty a tracked
# specs/events.jsonl ahead of that command's own precondition read -- exactly the ordering
# hazard this task exists to close. <target_repo> is an 8th, trailing, OPTIONAL positional,
# forwarded to pg_grant_write unchanged; every existing 7-argument call site keeps minting a
# PG_TARGET_REPO_SAME-sentinel grant, byte-identically to before this field existed.
pg_grant_mint() {
  local action_class="$1" remote="$2" ref="$3" force="$4" head_sha="$5" request_text="$6" mint_source="$7"
  local target_repo="${8:-}"
  [ -n "$target_repo" ] || target_repo="$PG_TARGET_REPO_SAME"
  local grant_path detail
  grant_path="$(pg_grant_write "$action_class" "$remote" "$ref" "$force" "$head_sha" "$request_text" "$mint_source" "$target_repo")" || return 1
  detail="$(jq -c -n --arg remote "$remote" --arg ref "$ref" --arg sha "$head_sha" --arg force "$force" \
    --arg mint_source "$mint_source" --arg action_class "$action_class" --arg request "$request_text" \
    --arg target_repo "$target_repo" \
    '{remote:$remote, ref:$ref, sha:$sha, force:$force, mint_source:$mint_source, action_class:$action_class, request_text:$request, target_repo:$target_repo}' 2>/dev/null)" || detail='{}'
  pg_audit_buffer "push_grant_issued" "milestone" \
    "push grant issued: ${action_class} ${remote} ${ref}" "$detail"
  echo "$grant_path"
  return 0
}

# pg_grant_consume <action_class> <remote> <ref> <force> <consumer> [target_repo] -- finds,
# deletes (delete-on-use), and BUFFERS an audit record for a matching grant (never appends to
# specs/events.jsonl directly -- see pg_grant_mint's comment above; this is called from
# guard-git-push.sh's PreToolUse hook, before the push tool call executes, so the same
# ordering hazard applies here). <consumer> names the caller (e.g. "guard-git-push.sh" or
# "git-push-granted.sh") for the audit record. Returns non-zero with NO audit event when no
# matching grant exists -- "no grant" must never be observably distinct from "grant consumed"
# in the audit trail. <target_repo> is a 6th, trailing, OPTIONAL positional, forwarded to
# pg_grant_find_match unchanged; every existing 5-argument call site keeps matching only
# PG_TARGET_REPO_SAME-sentinel grants, byte-identically to before this field existed.
pg_grant_consume() {
  local action_class="$1" remote="$2" ref="$3" force="$4" consumer="$5"
  local target_repo="${6:-}"
  [ -n "$target_repo" ] || target_repo="$PG_TARGET_REPO_SAME"
  pg_grant_find_match "$action_class" "$remote" "$ref" "$force" "$target_repo" || return 1
  local consumed_path="$PG_MATCH_PATH" mint_source="$PG_F_MINT_SOURCE" sha="$PG_F_HEAD_SHA" consumed_hmac="$PG_F_HMAC"
  pg_hmac_record_consumed "$consumed_hmac" || true
  rm -f "$consumed_path" 2>/dev/null || true
  local detail
  detail="$(jq -c -n --arg remote "$remote" --arg ref "$ref" --arg sha "$sha" --arg force "$force" \
    --arg mint_source "$mint_source" --arg action_class "$action_class" --arg consumer "$consumer" \
    --arg target_repo "$target_repo" \
    '{remote:$remote, ref:$ref, sha:$sha, force:$force, mint_source:$mint_source, action_class:$action_class, consumer:$consumer, target_repo:$target_repo}' 2>/dev/null)" || detail='{}'
  pg_audit_buffer "push_grant_consumed" "success" \
    "push grant consumed: ${action_class} ${remote} ${ref}" "$detail"
  return 0
}

# pg_grant_revoke -- deletes every live grant file (used by the wrapper's --revoke and by the
# mint hook before minting a new one, so at most one grant is ever live). Deliberately does NOT
# touch the pending-audit buffer: the already-buffered push_grant_issued record for a revoked
# grant must still survive and reach specs/events.jsonl on the next flush -- the
# minted-but-unconsumed forensic case this task's audit guarantee depends on. Do not "tidy" a
# flush or a buffer-removal into this function.
pg_grant_revoke() {
  local dir f
  dir="$(pg_grant_dir)"
  [ -d "$dir" ] || return 0
  for f in "$dir"/grant-*.kv; do
    [ -e "$f" ] && rm -f "$f" 2>/dev/null
  done
  return 0
}

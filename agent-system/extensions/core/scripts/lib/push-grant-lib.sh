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
# cannot inject a newline and desynchronize line-based parsing), MINT_SOURCE, TARGET_REPO
# (added for cross-repository --repo-dir binding; see pg_grant_find_match's own header for the
# sentinel/resolved-toplevel contract), ARGV (added for the open git_command class -- base64,
# same newline-safety reason as REQUEST_TEXT; empty for every other class, see
# pg_argv_canonicalize below), then HMAC last. HEAD_SHA holds the named ref's own commit
# (resolved via refs/heads/<REF>) for ACTION_CLASS push_branch, and HEAD's commit for every
# other action class -- the field name is retained unchanged across that split; see
# pg_grant_mint's and pg_grant_find_match's own binding sites. TARGET_REPO and ARGV are both
# REQUIRED to appear exactly once on every grant, including one for which the field is
# semantically empty (every non-git_command class's ARGV, every same-repo grant's TARGET_REPO,
# which instead carries the PG_TARGET_REPO_SAME sentinel) -- a grant minted under an earlier,
# narrower schema fails pg_grant_verify closed, which is the INTENDED fail-closed consequence
# of widening the schema (stated once here, not re-derived at each widening).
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

# PG_ARGV_CONSUME_MEMO -- the process-scoped memo store behind pg_grant_consume_argv_once
# (below). Declared unconditionally, at library LOAD time, as an empty associative array: bash
# does not import associative arrays from the environment at all, and this unconditional
# `declare -A ... =()` resets the array regardless of whatever may be in the environment under
# this name, so the memo can never be preloaded by an exported variable of the same name (see
# pg_grant_consume_argv_once's own header for the full load-bearing-safety-property statement
# and the test case that asserts this empirically). Keyed by "<action_class>\x1e<canonicalized
# argv>" -- the two fields pg_grant_consume_argv itself matches on, joined by an ASCII Record
# Separator (0x1E), a control byte that cannot appear in either an action-class identifier or a
# canonicalized command string.
declare -A PG_ARGV_CONSUME_MEMO=()

# PG_SERIES_EXPIRY_WINDOW -- the freshness window for push_slice_series grants alone. The global
# 600s default is shorter than a review pass plus an approval plus ten pushes, which is the exact
# shape this class exists to serve; widening the GLOBAL default to suit it would lengthen every
# other class's window too, including the single-push ones the short window protects. A
# per-class window is the narrower change.
PG_SERIES_EXPIRY_WINDOW="${PG_SERIES_EXPIRY_WINDOW:-5400}"
# gh_review is the one class that is not a git action: it authorizes exactly one outward
# GitHub submission (a pull-request review, a pull-request comment or an issue comment), and is
# consumed by hooks/guard-gh-write.sh. Its fields are reused, not reinterpreted: REMOTE holds
# the repo slug (owner/name), REF the pull-request or issue number, FORCE always "0". HEAD_SHA
# binds the grant to the local HEAD at mint time exactly as every non-push_branch class does.
# git_command -- the OPEN class: covers any git subcommand, bound to the exact argv that will
# execute (see pg_argv_canonicalize and pg_grant_consume_argv below), rather than to a fixed
# (remote, ref, force) tuple the way every push/destructive class above is. REMOTE/REF/FORCE
# have no meaning for an open command and carry the SAME fixed local-action sentinel the six
# destructive classes already use (REMOTE="local", REF=<current branch, or "HEAD" if detached>,
# FORCE="0") -- field reuse, not reinterpretation, matching gh_review's own precedent. HEAD_SHA
# is still bound at mint time and still required to match at consume time, exactly like every
# non-push_branch class: it is not a replay check on WHICH command runs (ARGV already pins
# that), it is a staleness check on WHEN -- a grant whose HEAD moved since mint reflects a repo
# state the user no longer confirmed against.
# merge, base_retarget, delete_merged_branch, close_without_merging -- four further gh-side
# remote-write operations (Phase 3), consumed by guard-gh-write.sh exactly like gh_review.
# Field reuse, not a second schema: REMOTE=repo slug; REF=pull-request number for merge and
# close_without_merging, the composite "<number>:<new-base-branch>" for base_retarget (a single
# exact-match string -- no new matching logic needed), and the branch name itself for
# delete_merged_branch (which has no PR number at all). HEAD_SHA is the LOCAL repository's HEAD
# at mint time, same uniform non-push_branch staleness binding gh_review already uses -- NOT a
# GitHub-API-resolved PR head; this is deliberate (see push-grant-lib.sh's pg_grant_find_match:
# every non-push_branch class binds HEAD_SHA to local `git rev-parse HEAD`), and it is what lets
# the "head moved" DONE WHEN demonstration be exercised hermetically, by a local commit, with no
# network call. FORCE carries the merge method for `merge` only (widened below to accept
# squash|merge|rebase alongside push's 0|lease; every other new class writes FORCE="0", unused).
# `approve` is deliberately NOT a fifth class here: the existing gh_review class already reaches
# it (`gh pr review <n> --approve` matches Responsibility A's existing `gh pr review` detector
# regardless of which state flag is given, recorded in guard-gh-write.sh's own header).
# task_status_write -- the first NON-GIT class (the privileged-operation grant class). Covers
# exactly one non-git script: core/scripts/update-task-status.sh, bound to the exact invocation
# argv that will execute, following the git_command open class's own precedent byte-for-byte
# (pg_argv_canonicalize + pg_grant_consume_argv, generalized below by an action-class parameter
# rather than duplicated). REMOTE/REF/FORCE have no meaning for a status write and carry the
# SAME fixed local-action sentinel git_command already uses (REMOTE="local", REF=<current
# branch, or "HEAD" if detached>, FORCE="0") -- field reuse, not reinterpretation. HEAD_SHA is
# still bound at mint time and required to match at consume time, the same staleness-not-replay
# check every non-push_branch class already applies. Consumed inside update-task-status.sh
# itself, at PHASE 0.4 (the lead-call gate, as an alternative to -- never a replacement for --
# the existing UPDATE_TASK_STATUS_LEAD_CALL=1 cooperative signal and the operator-only
# UPDATE_TASK_STATUS_ALLOW_DIRECT=1 hatch) and PHASE 0.6 (the doorless landing gate, which has no
# existing hatch at all). PHASE 0.5 is deliberately NOT a consume point -- see
# update-task-status.sh's own PHASE 0.5 header for why that gate's remedy is already
# agent-reachable without a grant.
# push_slice_series -- /slice --pr's SERIES-SCOPED slice-branch push. The one class whose stored
# REF is a WILDCARD PATTERN (`slice/<series_id>/*`) matched against a concrete ref at consume
# time, and the one class whose HEAD_SHA binds to neither `refs/heads/<ref>` nor `HEAD`.
#
# push_slice_stack -- /slice --stack's landing-line push: a typed `/slice --stack` mints exactly
# ONE non-force grant for the series' own `.target.remote`/`.target.branch`, bound to that
# branch's LIVE tip at mint time (the commit the prior build invocation just fast-forwarded it
# to). Unlike push_slice_series, REF here is an ordinary, concrete branch name, never a
# wildcard -- a stack landing is always exactly one push of exactly one branch, so no pattern is
# needed. See please-grant.sh's `--stack` mint arm for the discovery that resolves REMOTE/REF
# from the one matching stack-mode series document, and pg_stack_target_matches below (used only
# by guard-git-push.sh's refusal dispatcher, which already knows REMOTE/REF from the attempted
# push and only needs to ask "is this a stack landing target?").
#
# push_slice_force -- /slice --repush's PER-SLICE force-with-lease re-push of a slice branch that
# was rebuilt after already being pushed. A typed `/slice --repush` mints one grant PER eligible
# slice (rebuilt, already pushed, unmerged), each carrying FORCE=lease -- never bare, and never
# the default branch, both of which pg_categorical_excluded continues to refuse class-blind. REF
# is the CONCRETE `slice/<series_id>/<id>` branch name, never the wildcard pattern
# push_slice_series stores, so one grant authorizes exactly one slice's push and the matcher
# compares the ref exactly rather than via pg_series_ref_matches_pattern. HEAD_SHA binds to
# `refs/heads/<ref>` -- that slice's own freshly built commit -- which is what makes a grant die
# the moment its slice is rebuilt again, and gives N grants N DISTINCT bound commits, the
# property push_slice_series structurally cannot have. please-grant.sh's `--repush` arm
# additionally refuses to mint for any slice whose live `refs/heads/slice/<sid>/<id>` does not
# equal the series document's recorded `.slices[].commit`, so the bound commit is always the one
# the series document attests to. Shares the SERIES revoke bucket with push_slice_series (see
# pg_class_bucket): both are multi-grant-live by design, and the consequence -- a typed
# `/slice --repush` revokes a live push_slice_series grant and vice versa -- is deliberate: one
# slice-push authorization is live per series at a time. Carries PG_SERIES_EXPIRY_WINDOW for the
# same reason push_slice_series does: a selection question plus N sequential pushes does not fit
# the 600 s global window.
#
# PER-CLASS HEAD_SHA BINDING -- the fact that decides whether any future wildcard class is
# possible at all, stated here rather than left derivable only from pg_grant_find_match's own
# conditional:
#   push_branch         -> `refs/heads/<ref>`, resolved from the grant's own REF field.
#   push_slice_stack    -> `refs/heads/<ref>`, the SAME resolution as push_branch (the landing
#                          line's own live tip, never the series' frozen work-ref pin -- a stack
#                          landing authorizes pushing the TARGET branch, not the work ref).
#   push_slice_force    -> `refs/heads/<ref>`, the SAME resolution as push_branch, applied to the
#                          slice branch's own concrete name: that slice's freshly built commit.
#                          Deliberately NOT the series pin -- a re-push authorizes pushing one
#                          rebuilt slice branch, and binding to the pin would leave the grant
#                          alive across a further rebuild of that very slice.
#   push_slice_series   -> the PIN of the series the ref names (pg_series_pinned_commit),
#                          resolved from that series' own document: the pinned work commit of a
#                          cut series, the pinned SOURCE commit of a promoted one (a document
#                          declaring `source`) -- in both, the commit `check`/`build` validated
#                          against.
#   every other class   -> `HEAD`.
# A `push_branch` grant could never have carried a `slice/<series>/*` wildcard, for two
# independent reasons: `git rev-parse refs/heads/slice/<series>/*` resolves to nothing, so such
# a grant cannot MINT at all; and even if it could, one bound HEAD_SHA cannot cover N
# differently-committed slice branches. `/tag`'s own `refs/tags/*` wildcard works only because
# push_tag resolves HEAD instead. So this is a NEW CLASS, never a new grammar form on an
# existing one.
#
# Binding to the pin rather than to HEAD is what makes the grant survive the case it exists for:
# a concurrent commit landing on the work ref moves HEAD, and a HEAD-bound grant would die on
# it -- exactly the invalidation the pin was introduced to tolerate. Both sides resolve the pin
# the same way from the same document, so mint and consume agree without threading any state.
#
# Single-use is handled by minting N grants from ONE typed prompt -- one per ready slice -- not
# by a counted-uses field: pg_grant_consume both deletes the grant file and appends its HMAC to
# the `.consumed` ledger precisely so re-materialising the bytes cannot re-authorize, and a
# counted field would be a schema widening on a file whose every field is "required exactly
# once", with its own HMAC coverage to get right. N separate files, N separate HMACs, N
# consumes.
PG_ACTION_CLASSES="push_branch push_tag push_slice_series push_slice_stack push_slice_force reset_hard clean_fd checkout_discard restore_discard stash_drop stash_revert stash_pop_foreign gh_review git_command merge base_retarget delete_merged_branch close_without_merging task_status_write"

# PG_REVOKE_ALL -- the sentinel pg_grant_revoke_scoped accepts in place of a real minting class
# to reproduce pg_grant_revoke's own delete-everything-of-every-class behaviour, named rather
# than every class whatsoever, since it is never itself a member of PG_ACTION_CLASSES.
PG_REVOKE_ALL="__ALL__"

# PG_TARGET_REPO_SAME -- the sentinel TARGET_REPO value written whenever no explicit
# cross-repository target was named at mint or match time. An empty TARGET_REPO value is never
# written to a grant body: every grant carries either this sentinel or a resolved absolute
# toplevel path, so the field's presence/absence is never itself a signal.
PG_TARGET_REPO_SAME="(same-repo)"

# --- Class taxonomy ------------------------------------------------------------------------

# pg_class_bucket <action_class> -- echoes the bucket an action class belongs to: `series` for
# the MULTI-GRANT-LIVE slice classes (push_slice_series, push_slice_force), `singleton` for every
# other class, for an unrecognised value, and for an empty/omitted argument. One function so the
# two places that key on this taxonomy -- pg_grant_revoke_scoped's bucket rule and
# pg_grant_expiry_window's per-class window -- cannot disagree about which classes are
# multi-grant-live, and so a future class added to one gets the other for free.
#
# Fail-closed direction: anything unreadable or unknown answers `singleton`, which means a
# non-series mint deletes it exactly as the unscoped pg_grant_revoke would have, rather than
# preserving a corrupt file forever in the series bucket. push_slice_stack is deliberately
# singleton despite its name: it is a single one-shot grant exactly like push_branch.
pg_class_bucket() {
  case "${1:-}" in
    push_slice_series|push_slice_force) printf '%s' "series" ;;
    *) printf '%s' "singleton" ;;
  esac
}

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
  if [ "$action_class" = "push_slice_series" ] && [ "$force" != "0" ]; then
    # A series-scoped grant covers N pushes from one typed prompt; admitting a force form into
    # that multiplicity is a different and much larger authorization than the operator typed.
    # Bounded to non-force pushes outright, not merely by the FORCE-field equality the matcher
    # already applies.
    echo "a force form is never grant-authorizable for a series-scoped slice-branch push (push_slice_series)"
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

# --- push_slice_series helpers ----------------------------------------------------------------

# pg_series_id_from_ref <ref> -- echoes the series id embedded in a slice ref, or empty. Accepts
# both the CONCRETE form a guard sees at consume time (`slice/<series_id>/<slice_id>`) and the
# WILDCARD form a grant stores (`slice/<series_id>/*`). Echoes nothing for any other shape, which
# is what makes every non-slice ref unreachable by this class.
pg_series_id_from_ref() {
  local ref="$1" rest sid
  case "$ref" in
    slice/*/*) ;;
    *) return 1 ;;
  esac
  rest="${ref#slice/}"
  sid="${rest%%/*}"
  [ -n "$sid" ] || return 1
  case "$sid" in
    *'*'*|*'?'*|*'['*) return 1 ;;   # the series id itself is never a pattern
  esac
  printf '%s' "$sid"
}

# pg_series_ref_matches_pattern <concrete-ref> <stored-pattern> -- true when the concrete ref is
# inside the pattern's own series and the pattern is the exact `slice/<series_id>/*` shape. A
# deliberately NARROW test: the only wildcard admitted is a trailing `*` in the slice-id
# position, so a stored pattern can never widen past one series, and never past a slice ref at
# all.
pg_series_ref_matches_pattern() {
  local ref="$1" pattern="$2" pat_sid ref_sid slice_id
  case "$pattern" in
    slice/*/'*') ;;
    *) return 1 ;;
  esac
  pat_sid="$(pg_series_id_from_ref "$pattern")" || return 1
  ref_sid="$(pg_series_id_from_ref "$ref")" || return 1
  [ "$pat_sid" = "$ref_sid" ] || return 1
  # The concrete ref's slice-id component must be a real, non-empty, non-nested id.
  slice_id="${ref#slice/${ref_sid}/}"
  [ -n "$slice_id" ] || return 1
  case "$slice_id" in
    */*) return 1 ;;
    '*') return 1 ;;
  esac
  return 0
}

# pg_series_pinned_commit <ref> [target_repo] -- echoes the PIN of the series the given slice
# ref names, or empty: the commit that series' `check`/`build` validated against. Resolved from
# the series' own durable document (specs/.orchestration/slices/<series_id>.json), in this
# order:
#
#   1. `.source.commit`, when the document declares `source`. Such a series is PROMOTED: its
#      slices are another line's existing commits, and slice-series.sh validates them against
#      the source line's tip as it stood at approval, never against the work ref.
#   2. `.work_ref.commit` -- the commit fixed when the series was approved.
#   3. `.work_ref.name`, only when no commit is recorded or the recorded one no longer resolves.
#
# Steps 2 and 3 are the preference order slice-series.sh's own ss_resolve_work_ref_pin applies,
# so a cut series' grant binds to exactly the commit `check`/`build` cut from. A promoted
# document whose recorded source commit does not resolve falls through to them rather than
# minting nothing: the value only has to be one both sides derive identically, and the work ref
# is still the branch the mint was typed on.
#
# Called identically at mint time (please-grant.sh) and at match time (pg_grant_find_match), so
# the two sides compare the same derivation of the same document rather than one side trusting
# the other's snapshot.
pg_series_pinned_commit() {
  local ref="$1" target_repo="${2:-}"
  local sid doc recorded resolved root
  sid="$(pg_series_id_from_ref "$ref")" || return 1

  if [ -n "$target_repo" ] && [ "$target_repo" != "$PG_TARGET_REPO_SAME" ]; then
    root="$target_repo"
  else
    root="$(pg_project_root)" || root=""
  fi
  [ -n "$root" ] || return 1
  doc="${root}/specs/.orchestration/slices/${sid}.json"
  [ -f "$doc" ] || return 1

  recorded="$(jq -r '(.source | objects | .commit) // empty' "$doc" 2>/dev/null)" || recorded=""
  if [ -n "$recorded" ]; then
    resolved="$(git -C "$root" rev-parse -q --verify "${recorded}^{commit}" 2>/dev/null)" || resolved=""
    if [ -n "$resolved" ]; then
      printf '%s' "$resolved"
      return 0
    fi
  fi
  recorded="$(jq -r '.work_ref.commit // empty' "$doc" 2>/dev/null)" || recorded=""
  if [ -n "$recorded" ]; then
    resolved="$(git -C "$root" rev-parse -q --verify "${recorded}^{commit}" 2>/dev/null)" || resolved=""
    if [ -n "$resolved" ]; then
      printf '%s' "$resolved"
      return 0
    fi
  fi
  recorded="$(jq -r '.work_ref.name // empty' "$doc" 2>/dev/null)" || recorded=""
  [ -n "$recorded" ] || return 1
  resolved="$(git -C "$root" rev-parse -q --verify "${recorded}^{commit}" 2>/dev/null)" || return 1
  [ -n "$resolved" ] || return 1
  printf '%s' "$resolved"
}

# --- push_slice_stack helper ------------------------------------------------------------------

# pg_stack_target_matches <remote> <ref> [target_repo] -- 0 (true) iff exactly ONE in-flight
# series document (specs/.orchestration/slices/*.json under the resolved root) has:
#   - `.work_ref.name` resolving live to the CURRENT branch (of target_repo, or the bare,
#     unqualified repository when target_repo is omitted/the same-repo sentinel), and
#   - a stack-mode `landing_mode` -- the RAW stored field, matched against `squash` or `stack`
#     literally, never the normalized "stack" spelling alone: slice-series.sh's own
#     ss_check_landing_mode accepts BOTH spellings on read and canonicalizes both to the same
#     internal mode, so a document on disk may be stored as either, and a filter testing
#     `== "stack"` alone would silently miss one stored as `"squash"`, and
#   - `.target.remote` == <remote> and `.target.branch` == <ref>, exactly.
#
# Used ONLY by guard-git-push.sh's refusal dispatcher, which already knows <remote>/<ref> from
# the attempted push and needs only to decide whether to recommend `/slice --stack` instead of
# the generic `/please push` line. This is a deliberately NAME-BLIND test: a branch named
# "release" or "stack-landing" is indistinguishable from any other branch by its name alone --
# only a series document naming it as `.target.branch` under a stack-mode `landing_mode` makes
# it one. Never reused as the mint-side discovery (please-grant.sh's own `--stack` mint arm
# discovers REMOTE/REF FROM the matching document instead, since neither is known yet at that
# point) -- a separate, inline loop there, not a second caller of this function.
pg_stack_target_matches() {
  local remote="$1" ref="$2" target_repo="${3:-}"
  local root branch doc wr wr_abbrev lm t_remote t_branch matches
  [ -n "$remote" ] && [ -n "$ref" ] || return 1
  if [ -n "$target_repo" ] && [ "$target_repo" != "$PG_TARGET_REPO_SAME" ]; then
    root="$target_repo"
  else
    root="$(pg_project_root)" || root=""
  fi
  [ -n "$root" ] || return 1
  if [ -n "$target_repo" ] && [ "$target_repo" != "$PG_TARGET_REPO_SAME" ]; then
    branch="$(git -C "$root" rev-parse --abbrev-ref HEAD 2>/dev/null)" || branch=""
  else
    branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" || branch=""
  fi
  [ -n "$branch" ] && [ "$branch" != "HEAD" ] || return 1
  matches=0
  for doc in "${root}"/specs/.orchestration/slices/*.json; do
    [ -e "$doc" ] || continue
    wr="$(jq -r '.work_ref.name // empty' "$doc" 2>/dev/null)" || wr=""
    [ -n "$wr" ] || continue
    wr_abbrev="$(git -C "$root" rev-parse --abbrev-ref "$wr" 2>/dev/null)" || wr_abbrev="${wr#refs/heads/}"
    [ "$wr_abbrev" = "$branch" ] || continue
    lm="$(jq -r '.landing_mode // "pr"' "$doc" 2>/dev/null)" || lm=""
    case "$lm" in
      squash | stack) ;;
      *) continue ;;
    esac
    t_remote="$(jq -r '.target.remote // empty' "$doc" 2>/dev/null)" || t_remote=""
    t_branch="$(jq -r '.target.branch // empty' "$doc" 2>/dev/null)" || t_branch=""
    [ "$t_remote" = "$remote" ] && [ "$t_branch" = "$ref" ] || continue
    matches=$(( matches + 1 ))
  done
  [ "$matches" -eq 1 ]
}

# --- Grant mint / verify / match / consume ---------------------------------------------------

# pg_grant_write <action_class> <remote> <ref> <force> <head_sha> <request_text> <mint_source>
#   [target_repo] [argv_text]
# Low-level: writes exactly one new grant file and echoes its path on success. <force> here is
# the GRANTED force value, always one of 0|lease (bare force is never mintable -- the caller
# must have already refused via pg_categorical_excluded before calling this). <target_repo> is
# an 8th, trailing, OPTIONAL positional: every existing caller that passes only 7 arguments
# keeps writing the sentinel, byte-identically to before this field existed. <argv_text> is a
# 9th, trailing, OPTIONAL positional -- the ARGV field's raw (pre-base64) content for the open
# git_command class; every other caller omits it and an empty ARGV= line is written, which still
# satisfies pg_grant_verify's exactly-once presence check (see that function's header).
pg_grant_write() {
  local action_class="$1" remote="$2" ref="$3" force="$4" head_sha="$5" request_text="$6" mint_source="$7"
  local target_repo="${8:-}"
  local argv_text="${9:-}"
  [ -n "$target_repo" ] || target_repo="$PG_TARGET_REPO_SAME"
  pg_dir_ensure || return 1
  pg_key_ensure || return 1
  local key_path grant_path tmp ts reqb64 argvb64
  key_path="$(pg_key_path)"
  grant_path="$(pg_new_grant_path)"
  tmp="$(mktemp "${grant_path}.XXXXXX" 2>/dev/null)" || return 1
  ts="$(date -u +%s)" || { rm -f "$tmp"; return 1; }
  reqb64="$(printf '%s' "$request_text" | base64 2>/dev/null | tr -d '\n')"
  argvb64=""
  [ -n "$argv_text" ] && argvb64="$(printf '%s' "$argv_text" | base64 2>/dev/null | tr -d '\n')"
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
    printf 'ARGV=%s\n' "$argvb64"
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
# REQUEST_TEXT, MINT_SOURCE, TARGET_REPO, ARGV). Returns non-zero -- "no grant" -- on ANY
# problem: missing/unreadable file, a required field appearing zero or more-than-one times, a
# non-0600 key, an unreadable key, an HMAC mismatch, an unknown ACTION_CLASS, a VERSION other
# than 1, a non-numeric TIMESTAMP, or a FORCE value outside {0, lease}. TARGET_REPO and ARGV are
# both required to appear exactly once, same as every other field, EVEN WHEN EMPTY (an empty
# `ARGV=` line still satisfies the presence check; non-git_command grants always carry one) --
# a grant minted by an earlier, narrower schema fails here, which is the intended fail-closed
# consequence of widening the schema (see the plan's Risk table).
pg_grant_verify() {
  local path="$1"
  PG_F_VERSION="" PG_F_TIMESTAMP="" PG_F_ACTION_CLASS="" PG_F_REMOTE="" PG_F_REF=""
  PG_F_FORCE="" PG_F_HEAD_SHA="" PG_F_REQUEST_TEXT="" PG_F_MINT_SOURCE="" PG_F_TARGET_REPO=""
  PG_F_ARGV="" PG_F_HMAC=""

  [ -n "$path" ] && [ -f "$path" ] && [ -r "$path" ] || return 1

  local field n
  for field in VERSION TIMESTAMP ACTION_CLASS REMOTE REF FORCE HEAD_SHA REQUEST_TEXT MINT_SOURCE TARGET_REPO ARGV HMAC; do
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

  local version ts ac remote ref force sha reqtext mint target_repo argv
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
  argv="$(grep -m1 '^ARGV=' "$path" | cut -d= -f2-)"

  [ "$version" = "1" ] || return 1
  case "$ts" in ''|*[!0-9]*) return 1 ;; esac
  case " ${PG_ACTION_CLASSES} " in *" ${ac} "*) ;; *) return 1 ;; esac
  [ -n "$remote" ] || return 1
  [ -n "$ref" ] || return 1
  # Widened for the merge class (Phase 3): FORCE carries the merge method there (squash|merge|
  # rebase), alongside push's own 0|lease. Every other class still writes "0".
  case "$force" in 0|lease|squash|merge|rebase) ;; *) return 1 ;; esac
  [ -n "$sha" ] || return 1
  [ -n "$mint" ] || return 1
  [ -n "$target_repo" ] || return 1
  # ARGV is deliberately NOT required to be non-empty here -- only its LINE presence (checked
  # in the field-presence loop above) is required. Every non-git_command grant carries an empty
  # ARGV= line; only pg_grant_consume_argv's own caller (always ACTION_CLASS=git_command) needs
  # it non-empty, and checks that itself.

  # shellcheck disable=SC2034  # PG_F_VERSION is part of the documented 12-field PG_F_* output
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
  PG_F_ARGV="$argv"
  PG_F_HMAC="$claimed"
  return 0
}

# pg_grant_fresh <timestamp> -- 0 iff 0 <= (now - timestamp) <= PG_EXPIRY_WINDOW. A future-dated
# timestamp (negative age) fails, same shape as guard-destructive-git.sh's 120s marker check.
# pg_grant_expiry_window [action_class] -- echoes the freshness window, in seconds, that applies
# to the given action class: PG_SERIES_EXPIRY_WINDOW for the two SERIES-bucket classes
# (push_slice_series, push_slice_force -- see pg_class_bucket), PG_EXPIRY_WINDOW for every other
# class and for an omitted argument. One function, so the mint path's own echoed "expires in Ns"
# line and the match path's freshness test can never disagree. The two windows are kept keyed on
# the bucket rather than enumerated a second time here, so a future SERIES-bucket class cannot
# acquire the right revoke semantics and the wrong window.
pg_grant_expiry_window() {
  if [ "$(pg_class_bucket "${1:-}")" = "series" ]; then
    printf '%s' "$PG_SERIES_EXPIRY_WINDOW"
  else
    printf '%s' "$PG_EXPIRY_WINDOW"
  fi
}

# pg_grant_fresh <timestamp> [action_class] -- the <action_class> argument is OPTIONAL and
# selects the per-class window above; omitted, it resolves to the global PG_EXPIRY_WINDOW, so
# every existing single-argument call site behaves exactly as before this parameter existed.
pg_grant_fresh() {
  local ts="$1" action_class="${2:-}" now age window
  case "$ts" in ''|*[!0-9]*) return 1 ;; esac
  now="$(date -u +%s)" || return 1
  age=$(( now - ts ))
  window="$(pg_grant_expiry_window "$action_class")"
  [ "$age" -ge 0 ] && [ "$age" -le "$window" ]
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
  if [ "$action_class" = "push_branch" ] || [ "$action_class" = "push_slice_stack" ] \
    || [ "$action_class" = "push_slice_force" ]; then
    # push_slice_stack binds to the landing line's own LIVE tip -- the SAME resolution as
    # push_branch (see PG_ACTION_CLASSES' own per-class binding table above for why: a stack
    # landing authorizes pushing the TARGET branch, not the series' frozen work-ref pin).
    # push_slice_force binds the same way, to the slice branch's own concrete name: that slice's
    # freshly built commit, so a further rebuild of that one slice kills that one grant and
    # leaves its siblings live. It must NOT fall through to the bare-HEAD branch below -- a
    # HEAD-bound re-push grant would mint and verify fine and then die on any unrelated commit.
    if [ "$target_repo" != "$PG_TARGET_REPO_SAME" ]; then
      head_sha="$(git -C "$target_repo" rev-parse --verify --quiet "refs/heads/${ref}" 2>/dev/null)" || return 1
    else
      head_sha="$(git rev-parse --verify --quiet "refs/heads/${ref}" 2>/dev/null)" || return 1
    fi
  elif [ "$action_class" = "push_slice_series" ]; then
    # Neither refs/heads/<ref> nor HEAD -- the PINNED WORK COMMIT of the series the ref names.
    # See PG_ACTION_CLASSES' own per-class binding table for why.
    head_sha="$(pg_series_pinned_commit "$ref" "$target_repo")" || return 1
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
    pg_grant_fresh "$PG_F_TIMESTAMP" "$action_class" || continue
    [ "$PG_F_ACTION_CLASS" = "$action_class" ] || continue
    [ "$PG_F_REMOTE" = "$remote" ] || continue
    [ "$PG_F_FORCE" = "$force" ] || continue
    [ "$PG_F_HEAD_SHA" = "$head_sha" ] || continue
    [ "$PG_F_TARGET_REPO" = "$target_repo" ] || continue
    if [ "$action_class" = "push_tag" ]; then
      case "$ref" in refs/tags/*) ;; *) continue ;; esac
      [ "$PG_F_REF" = "refs/tags/*" ] || continue
    elif [ "$action_class" = "push_slice_series" ]; then
      pg_series_ref_matches_pattern "$ref" "$PG_F_REF" || continue
    else
      # push_slice_force reaches THIS arm deliberately, not the pattern arm above: its stored REF
      # is the concrete `slice/<series_id>/<id>` branch name, so the exact comparison below is
      # both the correct matcher and a tighter bound than push_slice_series' wildcard -- one
      # grant authorizes one slice. Routing it through pg_series_ref_matches_pattern would admit
      # any sibling slice of the same series on one grant, which is exactly what this class is
      # designed not to do.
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
#   [target_repo] [argv_text]
# Writes a grant and BUFFERS a push_grant_issued audit event (never appends to
# specs/events.jsonl directly -- see pg_audit_buffer above and this file's header "Audit:"
# paragraph); echoes the grant path on success. Deliberately buffered rather than appended:
# this is called from a UserPromptSubmit hook (please-grant.sh), which runs BEFORE the command
# body it mints for, so an unconditional direct append here would dirty a tracked
# specs/events.jsonl ahead of that command's own precondition read -- exactly the ordering
# hazard this task exists to close. <target_repo> is an 8th, trailing, OPTIONAL positional,
# forwarded to pg_grant_write unchanged; every existing 7-argument call site keeps minting a
# PG_TARGET_REPO_SAME-sentinel grant, byte-identically to before this field existed. <argv_text>
# is a 9th, trailing, OPTIONAL positional, forwarded to pg_grant_write unchanged -- see that
# function's own header.
pg_grant_mint() {
  local action_class="$1" remote="$2" ref="$3" force="$4" head_sha="$5" request_text="$6" mint_source="$7"
  local target_repo="${8:-}"
  local argv_text="${9:-}"
  [ -n "$target_repo" ] || target_repo="$PG_TARGET_REPO_SAME"
  local grant_path detail
  grant_path="$(pg_grant_write "$action_class" "$remote" "$ref" "$force" "$head_sha" "$request_text" "$mint_source" "$target_repo" "$argv_text")" || return 1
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

# pg_argv_canonicalize <text> -- the ONE normalization the open git_command class ever applies
# to a command string, run identically at mint time (on the user's free-text request, by
# please-grant.sh) and at consume time (on the literal Bash tool_input.command a guard hook is
# about to allow or block), so the two sides are comparing the same deterministic transform of
# each one's own input rather than one side re-interpreting the other's. Two steps, in order:
#   1. Strip a single leading "git " token, if present, so "git reset --hard" and
#      "reset --hard" both canonicalize to the same string -- the mint hook accepts either
#      spelling (matching every other /please form's own git-prefix tolerance), and the
#      executed Bash command is conventionally "git <subcommand> ..." either way.
#   2. Collapse every run of whitespace to a single space and trim leading/trailing whitespace.
# This is NOT a shell parse and NEVER interprets quoting, globs, or variable expansion -- it is
# a textual canonicalization applied once, the same way, to both sides, then compared BYTE FOR
# BYTE (pg_grant_consume_argv below does no further transformation). A command that differs
# from the bound ARGV by anything this canonicalization does not already erase (added/removed
# flags, reordered arguments, a different path) is "no grant," not a near-match -- see this
# file's header "single root" paragraph's sibling precedent (byte-for-byte argv binding) for the
# same design principle applied to a different field.
pg_argv_canonicalize() {
  local text="$1"
  case "$text" in
    git\ *) text="${text#git }" ;;
  esac
  # shellcheck disable=SC2086  # the unquoted $text is deliberate: word-splitting on IFS
  # whitespace is exactly the "collapse every whitespace run" step this function documents,
  # and echo re-joins the resulting words with single spaces.
  text="$(echo $text)"
  printf '%s' "$text"
}

# pg_grant_consume_argv <command_text> <consumer> [action_class] -- the open class's own consume
# path, structurally parallel to pg_grant_consume above but matching on CANONICALIZED ARGV
# equality instead of the (remote, ref, force) tuple. <action_class> is a 3rd, trailing,
# OPTIONAL positional defaulting to "git_command" -- every existing 2-argument call site (the
# git_command consumers in guard-destructive-git.sh/guard-git-push.sh) keeps matching only
# ACTION_CLASS=git_command grants, byte-identically to before this parameter existed. Passing
# "task_status_write" explicitly (update-task-status.sh's PHASE 0.4/0.6) matches that class
# instead -- the SAME argv-equality mechanism, never a second matching shape. Finds the newest
# verifying, fresh, unconsumed grant of the given action class whose HEAD_SHA equals current
# HEAD (the same staleness check every non-push_branch class already applies) and whose own ARGV
# field, base64-decoded and NOT re-canonicalized a second time (it was already canonicalized
# once, at mint time, by the caller of pg_grant_mint), equals pg_argv_canonicalize(<command_text>)
# exactly. On match: delete-on-use, record the consumed HMAC, buffer the SAME push_grant_consumed
# audit shape pg_grant_consume uses (remote/ref/force carry the fixed local-action sentinel the
# matched class mints with, not a reparse of <command_text>). Returns non-zero with NO audit
# event on no match, same "no grant is never observably distinct from grant consumed" contract as
# pg_grant_consume.
pg_grant_consume_argv() {
  local command_text="$1" consumer="$2"
  local action_class="${3:-git_command}"
  local canon dir f best_ts best_path head_sha
  canon="$(pg_argv_canonicalize "$command_text")"
  [ -n "$canon" ] || return 1
  head_sha="$(git rev-parse HEAD 2>/dev/null)" || return 1
  [ -n "$head_sha" ] || return 1
  dir="$(pg_grant_dir)"
  [ -d "$dir" ] || return 1
  best_ts=-1
  best_path=""
  for f in "$dir"/grant-*.kv; do
    [ -e "$f" ] || continue
    pg_grant_verify "$f" || continue
    pg_hmac_already_consumed "$PG_F_HMAC" && continue
    pg_grant_fresh "$PG_F_TIMESTAMP" || continue
    [ "$PG_F_ACTION_CLASS" = "$action_class" ] || continue
    [ "$PG_F_HEAD_SHA" = "$head_sha" ] || continue
    [ -n "$PG_F_ARGV" ] || continue
    local decoded
    decoded="$(printf '%s' "$PG_F_ARGV" | base64 -d 2>/dev/null)" || continue
    [ "$decoded" = "$canon" ] || continue
    if [ "$PG_F_TIMESTAMP" -gt "$best_ts" ]; then
      best_ts="$PG_F_TIMESTAMP"
      best_path="$f"
    fi
  done
  [ -n "$best_path" ] || return 1
  pg_grant_verify "$best_path" || return 1
  local consumed_path="$best_path" mint_source="$PG_F_MINT_SOURCE" sha="$PG_F_HEAD_SHA" consumed_hmac="$PG_F_HMAC"
  pg_hmac_record_consumed "$consumed_hmac" || true
  rm -f "$consumed_path" 2>/dev/null || true
  local detail
  detail="$(jq -c -n --arg argv "$canon" --arg sha "$sha" \
    --arg mint_source "$mint_source" --arg consumer "$consumer" --arg action_class "$action_class" \
    '{action_class:$action_class, argv:$argv, sha:$sha, mint_source:$mint_source, consumer:$consumer}' 2>/dev/null)" || detail='{}'
  pg_audit_buffer "push_grant_consumed" "success" \
    "push grant consumed: ${action_class} ${canon}" "$detail"
  return 0
}

# pg_grant_consume_argv_once <command_text> <consumer> [action_class] -- a process-scoped
# consume-once/check-many wrapper over pg_grant_consume_argv, for a single invocation that must
# clear MULTIPLE gates (e.g. update-task-status.sh's PHASE 0.4 lead-call gate and PHASE 0.6
# landing gate) off ONE minted grant, without spending that grant more than once. On a MEMO
# MISS (the first call for this <action_class> + canonicalized argv in this process):
# delegates to pg_grant_consume_argv unchanged. On delegate success: records the memo key in
# PG_ARGV_CONSUME_MEMO (below), sets PG_CONSUME_ONCE_REUSED=0, and returns 0. On delegate
# failure (no matching grant): returns non-zero, records NO memo entry, and buffers NO audit
# event -- so a later call for the same argv, made after a grant IS minted, still consumes it;
# a miss is never cached as a permanent failure. On a MEMO HIT (the SAME <action_class> +
# canonicalized argv already consumed earlier in this process): returns 0 WITHOUT touching the
# grant store and WITHOUT buffering a second push_grant_consumed audit event, and sets
# PG_CONSUME_ONCE_REUSED=1, so a caller's own NOTE text can say accurately that this gate's pass
# came from a consumption earlier in this same invocation rather than implying a second,
# unaudited consumption.
#
# LOAD-BEARING SAFETY PROPERTY: the memo cannot be preloaded from the environment. Bash does
# not import associative arrays from the environment at all (only scalar and indexed-array
# exports cross an exec boundary, and even those must be explicitly re-declared on the
# receiving side), and PG_ARGV_CONSUME_MEMO's unconditional `declare -A ... =()` at this
# library's load time (above) resets the array regardless, even were that not already true.
# Case (f) of scripts/tests/test-push-grant-consume-once.sh asserts this empirically: an
# exported shell variable named PG_ARGV_CONSUME_MEMO does not seed the memo, and the first call
# for a given argv still requires a real grant.
#
# Deliberately a SEPARATE function from pg_grant_consume_argv, never a change to it: that
# function's three existing call sites (guard-git-push.sh, guard-destructive-git.sh x2) are each
# single-gate, single-process consumers, so memoizing there would be inert -- each spends at
# most one grant per process -- and would put three working guards at risk for no gain. The
# distinct name also makes the "one invocation, many gates" semantics visible at each call site
# that opts into it.
pg_grant_consume_argv_once() {
  local command_text="$1" consumer="$2"
  local action_class="${3:-git_command}"
  local canon memo_key
  canon="$(pg_argv_canonicalize "$command_text")"
  [ -n "$canon" ] || return 1
  memo_key="${action_class}"$'\x1e'"${canon}"
  if [ "${PG_ARGV_CONSUME_MEMO[$memo_key]+set}" = "set" ]; then
    # shellcheck disable=SC2034  # PG_CONSUME_ONCE_REUSED is the documented caller-readable
    # discriminator (see this function's own header): read by update-task-status.sh's PHASE
    # 0.4/0.6 call sites, which source this library into the same process, not by anything in
    # this file itself.
    PG_CONSUME_ONCE_REUSED=1
    return 0
  fi
  if pg_grant_consume_argv "$command_text" "$consumer" "$action_class"; then
    PG_ARGV_CONSUME_MEMO[$memo_key]=1
    # shellcheck disable=SC2034  # See the discriminator's note just above.
    PG_CONSUME_ONCE_REUSED=0
    return 0
  fi
  return 1
}

# pg_grant_revoke -- deletes every live grant file, EVERY CLASS, unconditionally (used today by
# the nine test-harness reset call sites, kept byte-compatible -- same signature, same
# delete-everything semantics, same silence -- so none of them need to change). The mint-time
# at-most-one-live call site (please-grant.sh) and the wrapper's --revoke call site use
# pg_grant_revoke_scoped below instead; see that function's own header for the bucket rule and
# for why the two functions are deliberately NOT unified into one. Deliberately does NOT touch
# the pending-audit buffer: the already-buffered push_grant_issued record for a revoked grant
# must still survive and reach specs/events.jsonl on the next flush -- the minted-but-unconsumed
# forensic case this task's audit guarantee depends on. Buffering a NEW record (as
# pg_grant_revoke_scoped does) is permitted; flushing the buffer or removing an
# already-buffered push_grant_issued record is still forbidden -- do not "tidy" either into this
# function.
pg_grant_revoke() {
  local dir f
  dir="$(pg_grant_dir)"
  [ -d "$dir" ] || return 0
  for f in "$dir"/grant-*.kv; do
    [ -e "$f" ] && rm -f "$f" 2>/dev/null
  done
  return 0
}

# pg_grant_revoke_scoped <minting_class> -- deletes only the BUCKET the minting class belongs
# to, so a mint of one class never destroys a live grant of an unrelated class. The bucket rule
# itself lives in pg_class_bucket (see that function), not inline here: the SERIES bucket holds
# push_slice_series and push_slice_force, both multi-grant-live by design -- see
# PG_ACTION_CLASSES' own per-class binding table -- and the SINGLETON bucket holds every other
# class, which keeps today's at-most-one-live convention. push_slice_stack is singleton: it is a
# single, one-shot grant exactly like push_branch, so it participates in the singleton bucket
# with no code change here, a regression statement about existing behavior rather than a new
# bucket rule. The two series classes SHARING one bucket is deliberate and has a visible
# consequence: a typed `/slice --repush` revokes a live push_slice_series grant and vice versa,
# because one slice-push authorization is live per series at a time. A file whose own
# ACTION_CLASS cannot be read (missing, unreadable, or a field that does not parse) is
# conservatively treated as SINGLETON, not series: it is then deleted by any non-series mint
# exactly as pg_grant_revoke would have deleted it, and never silently preserved forever in the
# series bucket by a corrupt read.
#
# Pass PG_REVOKE_ALL as <minting_class> to delete every bucket -- the wrapper's --revoke path's
# own replacement for a bare pg_grant_revoke call, chosen so an explicit --revoke also gets the
# same per-deletion stdout naming and audit buffering below, not just the silent primitive.
#
# Echoes exactly one line per grant actually deleted (class, remote, ref, mint source) and
# buffers one push_grant_revoked audit event per deletion via pg_audit_buffer -- see that
# function's own buffer-then-flush contract; this never touches specs/events.jsonl directly.
# Like pg_grant_revoke, this does not touch any OTHER already-buffered record.
pg_grant_revoke_scoped() {
  local minting_class="$1" dir f ac remote ref mint bucket want_bucket detail
  dir="$(pg_grant_dir)"
  [ -d "$dir" ] || return 0
  if [ "$minting_class" = "$PG_REVOKE_ALL" ]; then
    want_bucket="$PG_REVOKE_ALL"
  else
    want_bucket="$(pg_class_bucket "$minting_class")"
  fi
  for f in "$dir"/grant-*.kv; do
    [ -e "$f" ] || continue
    ac="$(grep -m1 '^ACTION_CLASS=' "$f" 2>/dev/null | cut -d= -f2-)"
    bucket="$(pg_class_bucket "$ac")"
    if [ "$want_bucket" != "$PG_REVOKE_ALL" ] && [ "$bucket" != "$want_bucket" ]; then
      continue
    fi
    remote="$(grep -m1 '^REMOTE=' "$f" 2>/dev/null | cut -d= -f2-)"
    ref="$(grep -m1 '^REF=' "$f" 2>/dev/null | cut -d= -f2-)"
    mint="$(grep -m1 '^MINT_SOURCE=' "$f" 2>/dev/null | cut -d= -f2-)"
    echo "please-grant: revoked grant: class=${ac:-unknown} remote=${remote:-unknown} ref=${ref:-unknown} mint_source=${mint:-unknown}"
    detail="$(jq -c -n --arg class "${ac:-unknown}" --arg remote "${remote:-unknown}" \
      --arg ref "${ref:-unknown}" --arg mint "${mint:-unknown}" --arg minting_class "$minting_class" \
      '{action_class:$class, remote:$remote, ref:$ref, mint_source:$mint, minting_class:$minting_class}' 2>/dev/null)" || detail='{}'
    pg_audit_buffer "push_grant_revoked" "success" \
      "grant revoked at mint time: ${ac:-unknown} ${ref:-unknown}" "$detail"
    rm -f "$f" 2>/dev/null
  done
  return 0
}

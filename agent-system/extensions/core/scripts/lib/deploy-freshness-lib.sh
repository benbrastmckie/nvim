#!/usr/bin/env bash
# deploy-freshness-lib.sh - Single home of the per-extension, path-scoped deploy-freshness
# comparison algorithm check-deploy-freshness.sh (advisory, CHECKPOINT 1) and
# update-task-status.sh's postflight backstop (blocking, exit 6) both need. Modelled
# structurally on scripts/lib/file-scope-overlap.sh: a header stating it is the single home of
# the algorithm, safe to source, sets no shell options a caller inherits, and exports nothing a
# caller must guess at.
#
# Algorithm, two stages. Stage 1 (identical to check-deploy-freshness.sh's pre-extraction inline
# loop -- this file moves that loop's body here verbatim in spirit, changes nothing about what
# counts as stale): for a named extension entry in <repo_root>/.claude-extensions.json carrying
# BOTH `source_dir` and `source_git_head`, recompute the path-scoped source-store revision the
# same way the Lua write side does (state.lua's `resolve_source_git_head`: resolve the enclosing
# repo root via `git rev-parse --show-toplevel`, then `git log -1 --format=%H -- <source_dir>`
# against that toplevel) and compare against the recorded value. Equal -> FRESH, unconditionally
# and unchanged by stage 2 below.
#
# Stage 2 (admissive-only, and consulted only when stage 1 disagrees): this repo's own
# verify-then-commit mandate guarantees a phase-closing commit lands AFTER a deploy already
# copied that commit's content, so the stage-1 revision stamp is necessarily exactly one commit
# behind the instant such a commit lands -- a dispatch that left the deployed tree byte-for-byte
# current is stage-1-STALE anyway. Stage 2 absorbs that ordering: when stage 1 disagrees, and
# only then, if the entry also carries a recognized-tag `source_content_digest` and
# `deploy_content_digest "$source_dir"` (see (c) below) returns that same value, the verdict is
# admitted to FRESH -- proof the git-tracked working-tree content is unchanged since the stamp,
# whatever commit boundary fell in between. Every uncertainty on this stage (absent field,
# unrecognized tag, empty live digest, or a differing value) falls through to stage 1's STALE
# verdict unchanged; stage 2 can only ever convert STALE to FRESH, never the reverse, and an
# entry stamped before this stage existed degrades to exactly today's stage-1-only behavior.
#
# Exports THREE functions, for three different consumers:
#
#   (a) deploy_freshness_stale_names <repo_root> - prints one line per extension NAME whose
#       freshness is CONCLUSIVELY stale; prints nothing for a fresh or cannot-verify extension,
#       and nothing at all when the whole-file comparison cannot run. This is
#       check-deploy-freshness.sh's exact existing "stale -> WARN, everything else -> silence"
#       shape, factored out so the WARN line text/formatting stays owned by that script.
#
#   (b) deploy_freshness_status <repo_root> <extension_name> - prints exactly one of STALE,
#       FRESH, or CANNOTVERIFY for the ONE named extension. This is the three-way distinction
#       update-task-status.sh's blocking backstop needs and check-deploy-freshness.sh
#       deliberately collapses (fresh and cannot-verify both read as "no WARN" to that advisory
#       caller) -- the blocking caller must not make that same collapse, since "cannot verify"
#       and "verified fresh" take different conclusiveness branches there.
#
#   (c) deploy_content_digest <source_dir> - prints a `v1:`-prefixed, reproducible digest of
#       <source_dir>'s GIT-TRACKED working-tree content, or prints nothing on any failure mode.
#       This is the second comparison stage (b) above folds in: the committed-revision stamp
#       (`source_git_head`) necessarily lags a post-deploy phase-closing commit by exactly one
#       commit with zero content change (this repo's own verify-then-commit mandate guarantees
#       the ordering), so a commit-hash-STALE verdict is admitted to FRESH when the tracked
#       content this digest covers is provably unchanged since the stamp was written. Scope is
#       deliberately the git-tracked file set, not a `find` glob: that is exactly the domain
#       `source_git_head` already covers (a refinement in the commit-boundary dimension only,
#       never wider in the file-set dimension), and a `find`-based glob would both cost an order
#       of magnitude more and move on every gitignored build artifact (a source_dir can carry a
#       large gitignored venv or `__pycache__` tree). The one bash-level resolver
#       (`git ls-files` for the path list, `git hash-object --stdin-paths` for working-tree
#       content, two processes total regardless of file count) is the single home both the write
#       side (state.lua, via a sourced shell-out) and the read side ((b) above) call, so the
#       algorithm cannot drift between them.
#
# None of (a)/(b)/(c) ever abort, exit non-zero, or raise: every failure mode -- missing or
# unparseable .claude-extensions.json, a missing jq/git/sha256sum binary, an entry missing
# source_dir or source_git_head, a nonexistent or non-git source_dir, an empty recomputed
# revision, or (for (c)) an empty tracked file set -- is a silent per-extension (or whole-file)
# CANNOTVERIFY/no-emit, matching check-deploy-freshness.sh's own "unknown must never read as
# either confirmed-fresh or an alarm" contract. Callers that need a hard failure signal (there
# are none today) must check for that themselves; this library never provides one.

# ─── _deploy_freshness_status_one <json> <extension_name> ──────────────────────────────────────
# Internal helper, not part of the exported contract. Both public functions below funnel through
# this ONE comparison so the algorithm has exactly one home; do not call this directly from
# outside this file.
_deploy_freshness_status_one() {
  local json="$1" name="$2"
  local source_dir recorded_head

  source_dir="$(echo "$json" | jq -r --arg n "$name" '.extensions[$n].source_dir // empty' 2>/dev/null)"
  recorded_head="$(echo "$json" | jq -r --arg n "$name" '.extensions[$n].source_git_head // empty' 2>/dev/null)"

  [ -n "$source_dir" ] || { echo "CANNOTVERIFY"; return 0; }
  [ -n "$recorded_head" ] || { echo "CANNOTVERIFY"; return 0; }
  [ -d "$source_dir" ] || { echo "CANNOTVERIFY"; return 0; }

  local repo_toplevel
  repo_toplevel="$(git -C "$source_dir" rev-parse --show-toplevel 2>/dev/null)" || { echo "CANNOTVERIFY"; return 0; }
  [ -n "$repo_toplevel" ] || { echo "CANNOTVERIFY"; return 0; }

  local recomputed_head
  recomputed_head="$(git -C "$repo_toplevel" log -1 --format=%H -- "$source_dir" 2>/dev/null)" || { echo "CANNOTVERIFY"; return 0; }
  [ -n "$recomputed_head" ] || { echo "CANNOTVERIFY"; return 0; }

  if [ "$recomputed_head" != "$recorded_head" ]; then
    # Stage 2 (admissive-only): a commit-hash disagreement is absorbed to FRESH when the
    # entry's recorded content digest is present, carries a recognized algorithm tag, and
    # matches the source_dir's LIVE git-tracked content right now. Every uncertainty here --
    # absent field, unrecognized tag, or a live digest that comes back empty or different --
    # falls straight through to the STALE this stage never weakens.
    local recorded_digest
    recorded_digest="$(echo "$json" | jq -r --arg n "$name" '.extensions[$n].source_content_digest // empty' 2>/dev/null)"
    if [ -n "$recorded_digest" ] && [[ "$recorded_digest" == v1:* ]]; then
      local live_digest
      live_digest="$(deploy_content_digest "$source_dir")"
      if [ -n "$live_digest" ] && [ "$live_digest" = "$recorded_digest" ]; then
        echo "FRESH"
        return 0
      fi
    fi
    echo "STALE"
  else
    echo "FRESH"
  fi
  return 0
}

# _deploy_freshness_load_json <repo_root>
# Internal helper. Prints the parsed-and-validated .claude-extensions.json content on success;
# prints nothing and returns 1 on any whole-file cannot-verify condition (missing file, missing
# jq/git, unreadable, empty, or invalid JSON).
_deploy_freshness_load_json() {
  local repo_root="$1"
  local state_file="${repo_root}/.claude-extensions.json"

  [ -f "$state_file" ] || return 1
  command -v jq >/dev/null 2>&1 || return 1
  command -v git >/dev/null 2>&1 || return 1

  local json
  json="$(cat "$state_file" 2>/dev/null)" || return 1
  [ -n "$json" ] || return 1
  echo "$json" | jq -e . >/dev/null 2>&1 || return 1

  printf '%s' "$json"
  return 0
}

# deploy_freshness_stale_names <repo_root>
# Prints one extension name per line for every extension whose recorded source_git_head no
# longer matches its recomputed path-scoped revision. Silent (no output) when the whole-file
# comparison cannot run, and silent for any individual extension that is fresh or unverifiable.
# Always returns 0.
deploy_freshness_stale_names() {
  local repo_root="${1:?deploy_freshness_stale_names: repo_root required}"

  local json
  json="$(_deploy_freshness_load_json "$repo_root")" || return 0
  [ -n "$json" ] || return 0

  local names
  names="$(echo "$json" | jq -r '.extensions // {} | keys[]?' 2>/dev/null)" || return 0

  local name status
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    status="$(_deploy_freshness_status_one "$json" "$name")"
    [ "$status" = "STALE" ] && echo "$name"
  done <<< "$names"
  return 0
}

# deploy_freshness_status <repo_root> <extension_name>
# Prints exactly one of STALE, FRESH, or CANNOTVERIFY for the named extension. Always returns 0.
deploy_freshness_status() {
  local repo_root="${1:?deploy_freshness_status: repo_root required}"
  local ext_name="${2:?deploy_freshness_status: extension_name required}"

  local json
  json="$(_deploy_freshness_load_json "$repo_root")" || { echo "CANNOTVERIFY"; return 0; }
  [ -n "$json" ] || { echo "CANNOTVERIFY"; return 0; }

  _deploy_freshness_status_one "$json" "$ext_name"
  return 0
}

# deploy_content_digest <source_dir>
# Prints a `v1:`-prefixed, reproducible digest of <source_dir>'s git-tracked working-tree
# content (path, index mode, worktree executable bit, and working-tree blob hash, folded
# through one sha256sum over a stably sorted line order), or prints nothing and returns 0 on
# every failure mode: missing git/sha256sum, source_dir outside any git repository, a
# nonexistent source_dir, or an empty tracked file set. Never aborts, never exits non-zero.
#
# Scope is deliberately the GIT-TRACKED set, matched to today's commit-hash check's own domain
# -- never a `find` glob, which would both cost an order of magnitude more and move whenever a
# gitignored build artifact (a venv, a `__pycache__` tree) changes underneath an unrelated
# process. Two git processes total regardless of file count: `git ls-files` for the tracked path
# list (plus its `-s` index-mode form), and one batched `git hash-object --stdin-paths` call for
# every file's working-tree content hash -- never one `git hash-object` invocation per file.
deploy_content_digest() {
  local source_dir="${1:-}"
  [ -n "$source_dir" ] || return 0
  [ -d "$source_dir" ] || return 0
  command -v git >/dev/null 2>&1 || return 0
  command -v sha256sum >/dev/null 2>&1 || return 0

  local repo_toplevel
  repo_toplevel="$(git -C "$source_dir" rev-parse --show-toplevel 2>/dev/null)" || return 0
  [ -n "$repo_toplevel" ] || return 0

  # Tracked path list, NUL-delimited (defensive against embedded whitespace) and stably sorted
  # -- `ls-files` is already sorted, but re-sorting here keeps the digest reproducible even if
  # that ever changes.
  local -a paths=()
  while IFS= read -r -d '' p; do
    paths+=("$p")
  done < <(git -C "$repo_toplevel" ls-files -z -- "$source_dir" 2>/dev/null | sort -z)
  [ "${#paths[@]}" -gt 0 ] || return 0

  # Index mode per path, parsed from one batch call rather than one process per file.
  local -A mode_of=()
  local entry m p_of_entry
  while IFS= read -r -d '' entry; do
    m="${entry%% *}"
    p_of_entry="${entry#*$'\t'}"
    mode_of["$p_of_entry"]="$m"
  done < <(git -C "$repo_toplevel" ls-files -s -z -- "$source_dir" 2>/dev/null)

  # Working-tree content hash per path, one batched `hash-object --stdin-paths` call (paths fed
  # newline-separated, as that flag requires) in the SAME order as $paths, rather than one
  # `git hash-object` invocation per file.
  local content_hashes
  content_hashes="$(cd "$repo_toplevel" && printf '%s\n' "${paths[@]}" | git hash-object --stdin-paths 2>/dev/null)"
  [ -n "$content_hashes" ] || return 0

  local -a hashes=()
  while IFS= read -r h; do
    hashes+=("$h")
  done <<< "$content_hashes"
  [ "${#hashes[@]}" -eq "${#paths[@]}" ] || return 0

  local hash_input="" i p full exec_bit
  for i in "${!paths[@]}"; do
    p="${paths[$i]}"
    full="$repo_toplevel/$p"
    exec_bit="0"
    [ -x "$full" ] && exec_bit="1"
    hash_input+="${p}"$'\t'"${mode_of[$p]:-}"$'\t'"${exec_bit}"$'\t'"${hashes[$i]}"$'\n'
  done

  local digest
  digest="$(printf '%s' "$hash_input" | sha256sum 2>/dev/null | awk '{print $1}')"
  [ -n "$digest" ] || return 0

  printf 'v1:%s\n' "$digest"
  return 0
}

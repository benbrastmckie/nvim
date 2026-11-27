#!/usr/bin/env bash
# task-lookup-lib.sh - Single source of truth for archive-aware task lookup.
#
# `/todo` moves every terminal task (completed/abandoned/expanded) OUT of `.active_projects` and
# into the sibling `archive/state.json`, and MOVES its task directory from `specs/{NNN}_{slug}`
# to `specs/archive/{NNN}_{slug}`. Any consumer that only ever reads `.active_projects` or only
# ever derives `specs/{NNN}_{slug}` therefore treats an archived task as nonexistent, or scatters
# a new round's artifacts into a fresh, wrong, empty directory. This is the ONE place the
# archive-normalization rule, the active-wins lookup, and the archived-directory fallback are
# defined as executable data -- every consumer sources this file rather than hand-copying the
# jq. The current consumer list is found live via
# `grep -rl 'task-lookup-lib.sh' agent-system/extensions` (the same self-verifying "grep for
# sourcers" mechanism phase-heading-patterns.sh's and status-vocabulary.sh's consumers are found
# by).
#
# Modeled on scripts/lib/phase-heading-patterns.sh and scripts/lib/status-vocabulary.sh's shape:
# idempotent source guard, exported functions, doc header naming consumers and the discovery
# mechanism.
#
# Usage: `source` this file, then call:
#   - `task_lookup_archived_projects_json <state_file>` to get the flattened, normalized archive
#     array as JSON on stdout.
#   - `task_lookup_entry <project_number> <state_file>` to echo the matching record (active wins).
#   - `task_lookup_is_active <project_number> <state_file>` to test active-vs-archived-only.
#   - `task_lookup_dir <project_number> <project_name> <repo_root>` to resolve the task's
#     existing directory (active, then archive, then the active path as a last resort for a
#     brand-new task).
#   - `task_lookup_resolve_path <literal_path> <repo_root>` to resolve a single literal
#     `specs/{NNN}_{slug}/...` string through the same active-then-archive precedence
#     `task_lookup_dir` already implements, failing loudly (empty stdout, exit 1) rather than
#     returning a plausible dead path.
#   - `task_lookup_resolve_text <text> <repo_root>` to scan free text for every such citation and
#     either resolve it in place or annotate it with an inline `[UNRESOLVED PRIOR-ART PATH: ...]`
#     marker, printing the rebuilt text on stdout.
#
# Read-only throughout: no function in this file ever writes `archive/state.json` or moves a
# directory. Un-archiving is out of scope everywhere this library is used.

# No idempotent source guard: this file defines only functions (no top-level side effects), so
# re-sourcing it is already a harmless no-op -- matching status-vocabulary.sh and
# phase-heading-patterns.sh, neither of which carries a guard either.

# ─── task_lookup_archived_projects_json <state_file> ───────────────────────────────────────────
# Reads `${state_file%state.json}archive/state.json`, flattens `completed_projects` and
# `archived_projects` into one array, and normalizes `.status`: completed/abandoned/expanded are
# preserved verbatim; any other archive-only status (e.g. `orphan_archived`) maps to "completed",
# since an orphan recovery is applied to already-finished work and there is no in-flight orphan
# to wait on. Emits "[]" (and returns 0) when the archive file is absent or unreadable -- this is
# an extraction of orchestrate-cycle-plan.sh's pre-existing inline jq, transcribed verbatim, not
# a rewrite.
task_lookup_archived_projects_json() {
  local state_file="$1"
  local archive_state_file="${state_file%state.json}archive/state.json"
  local result
  if [ -f "$archive_state_file" ]; then
    result=$(jq -c '
      [ ((.completed_projects // [])[], ((.archived_projects // [])[])) |
        .status = (if (.status | IN("completed", "abandoned", "expanded")) then .status else "completed" end) ]
    ' "$archive_state_file" 2>/dev/null) || result='[]'
  else
    result='[]'
  fi
  printf '%s\n' "$result"
}

# ─── task_lookup_entry <project_number> <state_file> ───────────────────────────────────────────
# Echoes the matching record (or nothing) on stdout. Active projects win; the archive is
# consulted only when the number is absent from `.active_projects`, so a task that somehow
# appears in both is still governed by its live entry.
task_lookup_entry() {
  local project_number="$1"
  local state_file="$2"
  local all_projects_json archived_projects_json found
  all_projects_json=$(jq -c '.active_projects // []' "$state_file" 2>/dev/null) || all_projects_json='[]'
  found=$(echo "$all_projects_json" | jq -c --argjson n "$project_number" '.[] | select(.project_number == $n)' 2>/dev/null | head -1)
  if [ -z "$found" ]; then
    archived_projects_json=$(task_lookup_archived_projects_json "$state_file")
    found=$(echo "$archived_projects_json" | jq -c --argjson n "$project_number" '.[] | select(.project_number == $n)' 2>/dev/null | head -1)
  fi
  echo "$found"
}

# ─── task_lookup_is_active <project_number> <state_file> ───────────────────────────────────────
# Exit 0 iff <project_number> is present in `.active_projects`; exit 1 otherwise (including when
# it is present only in the archive, or in neither). This is the predicate the archive-absent
# status-write skip needs: a task's status may only be WRITTEN when it is active.
task_lookup_is_active() {
  local project_number="$1"
  local state_file="$2"
  local all_projects_json
  all_projects_json=$(jq -c '.active_projects // []' "$state_file" 2>/dev/null) || all_projects_json='[]'
  echo "$all_projects_json" | jq -e --argjson n "$project_number" 'any(.[]; .project_number == $n)' >/dev/null 2>&1
}

# ─── task_lookup_dir <project_number> <project_name> <repo_root> ──────────────────────────────
# Prints, on stdout, the repo-root-relative task directory to use: `specs/{NNN}_{project_name}`
# when that directory already exists, else `specs/archive/{NNN}_{project_name}` when THAT
# directory exists, else the active path unchanged (so a brand-new task with no directory yet on
# either side resolves exactly as it always has). Never touches disk.
task_lookup_dir() {
  local project_number="$1"
  local project_name="$2"
  local repo_root="$3"
  local padded active_rel archive_rel
  padded=$(printf "%03d" "$project_number")
  active_rel="specs/${padded}_${project_name}"
  archive_rel="specs/archive/${padded}_${project_name}"
  if [ -d "${repo_root}/${active_rel}" ]; then
    printf '%s\n' "$active_rel"
  elif [ -d "${repo_root}/${archive_rel}" ]; then
    printf '%s\n' "$archive_rel"
  else
    printf '%s\n' "$active_rel"
  fi
}

# ─── task_lookup_resolve_path <literal_path> <repo_root> ──────────────────────────────────────
# Resolves a single literal `specs/{NNN}_{slug}/...` (or `specs/archive/{NNN}_{slug}/...`)
# string to the path that actually EXISTS on disk, by splitting it into its directory half and
# remainder, resolving the directory half through `task_lookup_dir`'s existing active-then-
# archive precedence (see that function; the rule is not restated here), and re-attaching the
# remainder verbatim.
#
# THREE-WAY return, not two: a real call site (the `plan-revision` aux prompt's
# `${TASK_DIR_ABS}/.plan-revised.json` instruction, naming a file that is about to be WRITTEN,
# not read) embeds a citation whose directory half is already correct -- active, needing no
# archive-redirection at all -- but whose trailing segment genuinely does not exist yet. That is
# not an archive-staleness defect (nothing for this function to fix), and is a distinct case from
# a genuinely dead citation whose directory had to be redirected to the archive and STILL does
# not reach a real file (the "silently half-resolved" danger this function exists to refuse).
# Collapsing both into one failure code would force the caller to choose between marking a
# legitimate forward-reference as unresolved, or silently passing through a half-resolved
# archive redirect -- so the two are distinguished here instead:
#   0  Full reassembled path EXISTS. Prints the candidate.
#   1  Genuinely unresolvable: a regex miss, the resolved directory itself does not exist on
#      EITHER side, or the directory WAS redirected (differs from the literal citation's own
#      directory) and even the redirected location does not reach a real file. Prints nothing --
#      never an echoed fallback, since a plausible dead path is exactly the defect this function
#      exists to close.
#   2  The directory half needed no redirection (it already matched the literal citation's own
#      directory, and that directory exists on disk) but the trailing segment does not exist.
#      Outside this function's concern -- prints nothing; the caller leaves the citation
#      untouched rather than marking it.
task_lookup_resolve_path() {
  local literal_path="$1"
  local repo_root="$2"
  if [[ "$literal_path" =~ ^specs/(archive/)?([0-9]{3})_([^/]+)(/.*)?$ ]]; then
    local literal_dir="specs/${BASH_REMATCH[1]}${BASH_REMATCH[2]}_${BASH_REMATCH[3]}"
    local num="$((10#${BASH_REMATCH[2]}))"
    local name="${BASH_REMATCH[3]}"
    local rest="${BASH_REMATCH[4]}"
    local dir candidate
    dir="$(task_lookup_dir "$num" "$name" "$repo_root")"
    candidate="${dir}${rest}"
    if [ -e "${repo_root}/${candidate}" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
    if [ ! -d "${repo_root}/${dir}" ]; then
      return 1
    fi
    if [ "$dir" != "$literal_dir" ]; then
      return 1
    fi
    return 2
  fi
  return 1
}

# ─── task_lookup_resolve_text <text> <repo_root> ───────────────────────────────────────────────
# Scans `$text` for every `specs/(archive/)?[0-9]{3}_[^/[:space:]]+(/[^[:space:]]*)?` occurrence
# and, for each, resolves it via `task_lookup_resolve_path` and substitutes the resolved path, or
# appends the inline marker `[UNRESOLVED PRIOR-ART PATH: not found under specs/ or
# specs/archive/]` immediately after the literal citation when it cannot be resolved. A match is
# treated as a candidate only when it is NOT immediately preceded by `/` (the common bare-
# relative-citation shape), or when it is preceded by exactly the `${repo_root}/` prefix (this
# repository's own absolute-path shape); a match embedded in a FOREIGN absolute path (any other
# prefix) is left verbatim and unmarked, since an existence check against this repo root would
# be meaningless for it. `task_lookup_resolve_path`'s return 2 (directory half already correct,
# only an as-yet-unwritten trailing segment missing -- e.g. an output-file instruction naming a
# file the receiving agent is about to create, not a prior-art citation) is likewise left
# verbatim and unmarked: not an archive-staleness defect, so not this function's concern. The
# marker is appended as a single space plus the bracketed text (never
# glued with zero separator): the trailing-segment class below is whitespace-bounded, not
# bracket-aware, so a leading space is what lets a repeat scan's own match stop exactly at the
# citation's own end rather than running on into the marker text. A match already immediately
# (i.e. " " + marker) followed by the marker is left unchanged (no double annotation) -- this
# also makes a repeat pass over already-resolved or already-marked text a no-op. Pure bash
# scan-and-rebuild (`[[ =~ ]]` plus substring slicing) throughout -- never `sed`/`awk` -- so
# arbitrary description text (including `&`, backslashes, and newlines) passes through
# unmangled. Prints the rebuilt text on stdout; always returns 0.
task_lookup_resolve_text() {
  local text="$1"
  local repo_root="$2"
  local pattern='specs/(archive/)?[0-9]{3}_[^/[:space:]]+(/[^[:space:]]*)?'
  local marker='[UNRESOLVED PRIOR-ART PATH: not found under specs/ or specs/archive/]'
  local marked_suffix=" ${marker}"
  local marked_suffix_len=${#marked_suffix}
  local total=${#text}
  local result=""
  local pos=0
  local remaining="$text"

  while [[ "$remaining" =~ $pattern ]]; do
    local match="${BASH_REMATCH[0]}"
    local prefix_in_remaining="${remaining%%"$match"*}"
    local match_start=$((pos + ${#prefix_in_remaining}))
    local match_len=${#match}
    local match_end=$((match_start + match_len))

    # Everything up to the match start is copied unchanged.
    result+="${text:pos:$((match_start - pos))}"

    local is_candidate=1
    if [ "$match_start" -gt 0 ]; then
      local prev_char="${text:$((match_start - 1)):1}"
      if [ "$prev_char" = "/" ]; then
        local rr_slash="${repo_root}/"
        local rr_len=${#rr_slash}
        if [ "$match_start" -lt "$rr_len" ] || [ "${text:$((match_start - rr_len)):rr_len}" != "$rr_slash" ]; then
          is_candidate=0
        fi
      fi
    fi

    local already_marked=0
    if [ "$match_end" -le "$total" ] && [ "${text:match_end:marked_suffix_len}" = "$marked_suffix" ]; then
      already_marked=1
    fi

    if [ "$is_candidate" -eq 1 ] && [ "$already_marked" -eq 0 ]; then
      local resolved rp_rc
      resolved="$(task_lookup_resolve_path "$match" "$repo_root")"; rp_rc=$?
      case "$rp_rc" in
        0) result+="$resolved" ;;
        2) result+="$match" ;;
        *) result+="${match}${marked_suffix}" ;;
      esac
    else
      result+="$match"
    fi

    pos=$match_end
    remaining="${text:pos}"
  done
  result+="${text:pos}"
  printf '%s' "$result"
  return 0
}

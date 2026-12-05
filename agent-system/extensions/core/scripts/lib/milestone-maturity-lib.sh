#!/usr/bin/env bash
# milestone-maturity-lib.sh - The single home of the member done-ness rule shared by the
# roadmap renderer and the review-handoff script, plus (added on top of it) the "ready to cut"
# maturity predicate a slice-proposal admission check consumes before it proposes anything.
#
# A member counts as done when it is terminal in active_projects, or absent from
# active_projects and present in the sibling archive's archived_projects/completed_projects/
# abandoned_projects. This is the renderer's own rule, stated once here and nowhere else; see
# `milestone_maturity_done_open` below for the one definition every consumer calls.
#
# This file is SOURCED, never executed: it sets no shell options, defines functions only, and
# never calls `exit` (a missing or unparseable input degrades to an empty/refusing result and a
# non-zero return, never a terminated caller). Internal helpers are prefixed `_mml_`.
#
# MILESTONE_MATURITY_JQ_DEFS -- the jq definitions behind this file's functions, exported as a
# string so a consumer that already runs one large jq program (roadmap-integration.sh's
# MS_RENDER_JQ, milestone-review-handoff.sh's DERIVE_JQ) can prepend it instead of shelling out
# a second time, following the same precedent `scripts/lib/roadmap-entries-lib.sh` already
# establishes for `ROADMAP_ENTRIES_JQ_DEFS`.
#
#   milestone_maturity_done_open($archive_obj; $active; $terminal)
#       Takes the archive's top-level object (`{}` when no archive exists), the
#       `active_projects` array, and the array of terminal status strings. Returns
#       `{archived, done, open}`: `archived` is the flattened archive array (every consumer that
#       also needs it, such as the renderer's title lookup, is spared a second derivation);
#       `done` is the done-ness rule above; `open` is "non-terminal in active_projects" -- the
#       renderer's own `open`, which is NOT the same quantity as
#       `milestone-review-handoff.sh`'s own narrower per-batch `open` ("ids not in `done`"); that
#       narrower derivation stays local to that script and is not touched here.
#
# THE MATURITY PREDICATE (D1's ruling)
# -------------------------------------
# "Ready to cut" is read as "dispatched, with all declared work done" -- never as the stronger
# "the milestone has closed". A milestone is cut into a slice BEFORE it closes (closing follows
# the merge, per the review/landing flow `milestone-review-handoff.sh` implements), so requiring
# `progress.status == "closed"` would make the predicate false for exactly the milestones a cut
# exists to act on; and the roadmap-closing convention drops a closed milestone's completed
# member ids, which would make the member clause vacuously true for whatever remained. This
# predicate verifies that the declared work is done; it never verifies that the free-prose
# `gate` field is semantically satisfied -- no stored verdict, no percentage, no score, and
# nothing written back to state. See
# context/standards/repo-level-declarations.md's maturity-predicate subsection for the
# cross-reference to the closing convention this ruling is deliberately narrower than, and that
# same file's "## The Milestone Maturity Predicate Family" section for how this predicate
# compares to the other two maturity-shaped predicates over the same ids, plus the forbidden
# substitutions between them.
#
#   milestone_maturity_candidate <state_file>
#       Prints the `id` of the first `roadmap_milestones` entry in array ORDER whose
#       `progress.status` is not `closed` (no ranking, no scoring); prints nothing when every
#       entry is closed, the milestone layer is absent, or the file is missing/unparseable.
#
#   milestone_maturity_evaluate <state_file> <archive_file> <milestone_id>
#       The predicate itself, mirroring `batch_admission_evaluate`'s result-variable contract.
#       Sets, always returning 0:
#         MILESTONE_MATURITY_VERDICT  `ready` or `refuse`
#         MILESTONE_MATURITY_CLAUSE   empty on `ready`; else the one clause that decided it:
#           milestone_not_found       -- no roadmap_milestones entry has this id
#           no_declared_members       -- the union of its batches[].task_ids is empty (D1's
#                                         vacuity guard: a closed-and-emptied milestone cannot
#                                         pass)
#           member_partial_or_blocked -- a declared member's active_projects status is `partial`
#                                         or `blocked`
#           member_not_done           -- a declared member is not done by
#                                         `milestone_maturity_done_open` above
#           milestone_not_dispatched  -- `progress.status` is `planned` (reached only when every
#                                         member is already done -- see the clause-ladder note
#                                         below for why this sits last, not first)
#         MILESTONE_MATURITY_MESSAGE  empty on `ready`; else the one-line operator-facing
#                                     refusal naming the specific member/status that decided it
#       Each clause is reached only when the one before it did not decide, so a refusal always
#       names the single most substantive obstruction. `milestone_not_dispatched` is checked
#       LAST, after the member clauses, rather than first: a `planned` milestone whose only
#       problem is an unfinished member should refuse naming that member, not the weaker
#       "not dispatched" fact -- this is the record's own VERIFY BY case (a milestone whose only
#       declared member is itself, still `planned`, refuses `member_not_done` naming that
#       member, not `milestone_not_dispatched`).
#       Degrades gracefully: a missing/unparseable state file, archive file, or an id matching
#       nothing all resolve to a named `refuse` clause, never a non-zero function return and
#       never a terminated caller.
#
#   milestone_maturity_member_file_scope <state_file> <archive_file> <milestone_id>
#       Prints the deduplicated, sorted union of `file_scope` over every task id in the named
#       milestone's flattened `batches[].task_ids`, one path per line. Looks each member up in
#       both `active_projects` and the flattened archive (reusing `milestone_maturity_done_open`'s
#       own archive flattening rather than deriving it a second time), so an archived member still
#       contributes its scope. `file_scope` is the source here, never `modified_files`: the latter
#       lives only in a task's own `.return-meta.json`, which is deleted along with the task
#       directory at archival, so it would silently go empty for any archived member. This is a
#       declarative union lookup over declared `task_ids`, not an inference heuristic.
#       Degrades to empty output with a zero return -- never a non-zero function return and never
#       an abort of the calling shell -- on: a missing/unparseable state file, a missing/
#       unparseable archive file, an id matching no milestone, a milestone with no declared
#       members, and a member carrying no (or empty) `file_scope`.
#
#   milestone_maturity_member_report <state_file> <archive_file> <milestone_id>
#       Prints one line per declared member of the named milestone, in the milestone's own
#       declared `batches[].task_ids` order (deduplicated, never re-sorted) --
#       `<id> status=<status> title=<title>`. Looks each member up in `active_projects` first,
#       then the flattened archive (reusing `milestone_maturity_done_open`'s own archive
#       flattening, like `milestone_maturity_member_file_scope` above), reporting status
#       `archived` for an archived member (`active_projects` carries no status for it) and
#       `unknown` for a member resolving to neither source; `title` is the empty string when it
#       cannot be resolved. This is a REPORTING-ONLY sibling, mirroring
#       `milestone_maturity_member_file_scope`'s own precedent: it makes no verdict, sets no
#       `MILESTONE_MATURITY_*` variable, and is not consulted by `milestone_maturity_evaluate` or
#       `milestone_maturity_candidate` above -- a caller showing it beside a refusal is reporting,
#       never re-deciding.
#       Degrades to empty output with a zero return -- never a non-zero function return and never
#       an abort of the calling shell -- on: a missing/unparseable state file, a missing/
#       unparseable archive file, and an id matching no milestone (a milestone with no declared
#       members simply prints nothing, matching an empty `$mids` list).
# shellcheck disable=SC2016  # $-prefixed names below are jq variables, not shell expansions
MILESTONE_MATURITY_JQ_DEFS='
def milestone_maturity_done_open($archive_obj; $active; $terminal):
  [ ($archive_obj.archived_projects // [])[],
    ($archive_obj.completed_projects // [])[],
    ($archive_obj.abandoned_projects // [])[] ] as $archived
  | [$active[].project_number] as $apnums
  | { archived: $archived,
      done: ( [$active[] | select(.status | IN($terminal[])) | .project_number]
              + [$archived[].project_number | select(IN($apnums[]) | not)] | unique ),
      open: [$active[] | select(.status | IN($terminal[]) | not) | .project_number] };
'

# _mml_terminal -- the same terminal-status literal roadmap-integration.sh's TERMINAL_JQ and
# milestone-review-handoff.sh's local `terminal` def already use; not re-derived, to stay the
# same three-value set by construction.
_mml_terminal='["completed","abandoned","expanded"]'

# Status values this file compares against are vetted through status-vocabulary.sh rather than
# trusted as bare literals: a value the enum no longer recognises degrades the corresponding
# clause test to never-match instead of silently comparing against a stale string.
_mml_lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd 2>/dev/null)"
if [ -f "${_mml_lib_dir}/status-vocabulary.sh" ]; then
  # shellcheck source=status-vocabulary.sh disable=SC1091
  source "${_mml_lib_dir}/status-vocabulary.sh"
fi
_mml_status_partial="partial"
_mml_status_blocked="blocked"
_mml_status_planned="planned"
if command -v status_vocabulary_is_valid >/dev/null 2>&1; then
  status_vocabulary_is_valid "$_mml_status_partial" || _mml_status_partial=""
  status_vocabulary_is_valid "$_mml_status_blocked" || _mml_status_blocked=""
  status_vocabulary_is_valid "$_mml_status_planned" || _mml_status_planned=""
fi

# milestone_maturity_candidate <state_file>
milestone_maturity_candidate() {
  local state_file="${1:-}"
  [ -n "$state_file" ] && [ -f "$state_file" ] || return 0
  jq -r '(.roadmap_milestones // [])[] | select((.progress.status // "") != "closed") | (.id | tostring)' \
    "$state_file" 2>/dev/null | head -1
  return 0
}

# milestone_maturity_evaluate <state_file> <archive_file> <milestone_id>
milestone_maturity_evaluate() {
  local state_file="${1:-}" archive_file="${2:-}" milestone_id="${3:-}"
  local arch_arg m_json member_ids member_count eval_json
  local pb_json pb_id pb_status nd_json nd_id dispatch_status

  MILESTONE_MATURITY_VERDICT="refuse"
  MILESTONE_MATURITY_CLAUSE="milestone_not_found"
  MILESTONE_MATURITY_MESSAGE="Refused: no state file to resolve milestone '${milestone_id}' against."

  if [ -z "$state_file" ] || [ ! -f "$state_file" ] || \
     ! jq -e 'type == "object"' "$state_file" >/dev/null 2>&1; then
    return 0
  fi

  arch_arg="/dev/null"
  if [ -n "$archive_file" ] && [ -f "$archive_file" ] && \
     jq -e 'type == "object"' "$archive_file" >/dev/null 2>&1; then
    arch_arg="$archive_file"
  fi

  # Clause 1: milestone_not_found
  m_json="$(jq -c --arg id "$milestone_id" \
    '(.roadmap_milestones // [])[] | select((.id | tostring) == $id)' \
    "$state_file" 2>/dev/null | head -1)"
  if [ -z "$m_json" ]; then
    MILESTONE_MATURITY_MESSAGE="Refused: no roadmap_milestones entry has id '${milestone_id}'."
    return 0
  fi

  # Clause 2: no_declared_members (D1's vacuity guard)
  member_ids="$(printf '%s' "$m_json" | jq -c '[(.batches // [])[] | (.task_ids // [])[]] | unique')"
  member_count="$(printf '%s' "$member_ids" | jq 'length' 2>/dev/null)"
  if [ -z "$member_count" ] || [ "$member_count" -eq 0 ] 2>/dev/null; then
    MILESTONE_MATURITY_CLAUSE="no_declared_members"
    MILESTONE_MATURITY_MESSAGE="Refused: milestone '${milestone_id}' has no declared members (its batches' task_ids union is empty)."
    return 0
  fi

  # Clauses 3 & 4 need the shared done-ness rule plus each member's active_projects status.
  eval_json="$(jq -c --slurpfile arch "$arch_arg" --argjson mids "$member_ids" \
    --arg st_partial "$_mml_status_partial" --arg st_blocked "$_mml_status_blocked" \
    "${MILESTONE_MATURITY_JQ_DEFS}"'
    ($arch[0] // {}) as $a
    | (.active_projects // []) as $ap
    | milestone_maturity_done_open($a; $ap; '"$_mml_terminal"') as $mm
    | $mm.done as $done
    | (reduce $ap[] as $t ({}; .[($t.project_number | tostring)] = ($t.status // "")) ) as $statmap
    | { partial_blocked: [ $mids[] | . as $id
          | ($statmap[($id | tostring)] // "") as $st
          | select($st != "" and ($st == $st_partial or $st == $st_blocked))
          | {id: $id, status: $st} ],
        not_done: [ $mids[] | select(IN($done[]) | not) ] }
  ' "$state_file" 2>/dev/null)"

  if [ -z "$eval_json" ] || [ "$eval_json" = "null" ]; then
    MILESTONE_MATURITY_CLAUSE="milestone_not_found"
    MILESTONE_MATURITY_MESSAGE="Refused: could not evaluate milestone '${milestone_id}' members against active_projects/archive."
    return 0
  fi

  # Clause 3: member_partial_or_blocked
  pb_json="$(printf '%s' "$eval_json" | jq -c '.partial_blocked[0] // empty' 2>/dev/null)"
  if [ -n "$pb_json" ]; then
    pb_id="$(printf '%s' "$pb_json" | jq -r '.id' 2>/dev/null)"
    pb_status="$(printf '%s' "$pb_json" | jq -r '.status' 2>/dev/null)"
    MILESTONE_MATURITY_CLAUSE="member_partial_or_blocked"
    MILESTONE_MATURITY_MESSAGE="Refused: milestone '${milestone_id}' member ${pb_id} is ${pb_status}; finish or unblock it before this milestone is ready to cut."
    return 0
  fi

  # Clause 4: member_not_done
  nd_json="$(printf '%s' "$eval_json" | jq -r '.not_done[0] // empty' 2>/dev/null)"
  if [ -n "$nd_json" ]; then
    nd_id="$nd_json"
    MILESTONE_MATURITY_CLAUSE="member_not_done"
    MILESTONE_MATURITY_MESSAGE="Refused: milestone '${milestone_id}' member ${nd_id} is not done; finish it before this milestone is ready to cut."
    return 0
  fi

  # Clause 5: milestone_not_dispatched -- reached only when every declared member is done.
  dispatch_status="$(printf '%s' "$m_json" | jq -r '.progress.status // "planned"' 2>/dev/null)"
  if [ "$dispatch_status" = "$_mml_status_planned" ] && [ -n "$_mml_status_planned" ]; then
    MILESTONE_MATURITY_CLAUSE="milestone_not_dispatched"
    MILESTONE_MATURITY_MESSAGE="Refused: milestone '${milestone_id}' has not been dispatched (progress.status is 'planned'); dispatch it before it can be ready to cut."
    return 0
  fi

  # shellcheck disable=SC2034  # result variable, read by the sourcing caller
  MILESTONE_MATURITY_VERDICT="ready"
  # shellcheck disable=SC2034  # result variable, read by the sourcing caller
  MILESTONE_MATURITY_CLAUSE=""
  # shellcheck disable=SC2034  # result variable, read by the sourcing caller
  MILESTONE_MATURITY_MESSAGE=""
  return 0
}

# milestone_maturity_member_file_scope <state_file> <archive_file> <milestone_id>
milestone_maturity_member_file_scope() {
  local state_file="${1:-}" archive_file="${2:-}" milestone_id="${3:-}"
  local arch_arg

  [ -n "$state_file" ] && [ -f "$state_file" ] || return 0
  jq -e 'type == "object"' "$state_file" >/dev/null 2>&1 || return 0

  arch_arg="/dev/null"
  if [ -n "$archive_file" ] && [ -f "$archive_file" ] && \
     jq -e 'type == "object"' "$archive_file" >/dev/null 2>&1; then
    arch_arg="$archive_file"
  fi

  jq -r --arg id "$milestone_id" --slurpfile arch "$arch_arg" \
    "${MILESTONE_MATURITY_JQ_DEFS}"'
    ($arch[0] // {}) as $a
    | (.active_projects // []) as $ap
    | milestone_maturity_done_open($a; $ap; '"$_mml_terminal"') as $mm
    | ( (.roadmap_milestones // []) | map(select((.id | tostring) == $id)) | .[0] ) as $m
    | if $m == null then empty else
        ( [ (($m.batches // [])[] | (.task_ids // [])[]) ] | unique ) as $mids
        | $mm.archived as $archived
        | ( [ $mids[] as $mid
              | ( ($ap[] | select(.project_number == $mid) | (.file_scope // [])[]),
                  ($archived[] | select(.project_number == $mid) | (.file_scope // [])[]) )
            ] | unique | sort | .[] )
      end
  ' "$state_file" 2>/dev/null
  return 0
}

# milestone_maturity_member_report <state_file> <archive_file> <milestone_id>
milestone_maturity_member_report() {
  local state_file="${1:-}" archive_file="${2:-}" milestone_id="${3:-}"
  local arch_arg

  [ -n "$state_file" ] && [ -f "$state_file" ] || return 0
  jq -e 'type == "object"' "$state_file" >/dev/null 2>&1 || return 0

  arch_arg="/dev/null"
  if [ -n "$archive_file" ] && [ -f "$archive_file" ] && \
     jq -e 'type == "object"' "$archive_file" >/dev/null 2>&1; then
    arch_arg="$archive_file"
  fi

  jq -r --arg id "$milestone_id" --slurpfile arch "$arch_arg" \
    "${MILESTONE_MATURITY_JQ_DEFS}"'
    ($arch[0] // {}) as $a
    | (.active_projects // []) as $ap
    | milestone_maturity_done_open($a; $ap; '"$_mml_terminal"') as $mm
    | ( (.roadmap_milestones // []) | map(select((.id | tostring) == $id)) | .[0] ) as $m
    | if $m == null then empty else
        ( reduce (($m.batches // [])[] | (.task_ids // [])[]) as $mid
            ([]; if any(.[]; . == $mid) then . else . + [$mid] end) ) as $mids
        | $mm.archived as $archived
        | (reduce $ap[] as $t ({}; .[($t.project_number | tostring)] =
            {status: ($t.status // "unknown"), title: ($t.title // "")})) as $amap
        | (reduce $archived[] as $t ({}; .[($t.project_number | tostring)] =
            {status: "archived", title: ($t.title // "")})) as $xmap
        | $mids[] as $mid
        | ($amap[($mid | tostring)] // $xmap[($mid | tostring)] // {status: "unknown", title: ""}) as $row
        | "\($mid) status=\($row.status) title=\($row.title)"
      end
  ' "$state_file" 2>/dev/null
  return 0
}

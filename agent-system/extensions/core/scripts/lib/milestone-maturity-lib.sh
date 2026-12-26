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
#   milestone_maturity_candidates <state_file>
#       The PLURAL form: prints the `id` of EVERY non-closed `roadmap_milestones` entry, one per
#       line, in the same array ORDER (still no ranking, no scoring). Prints nothing in exactly
#       the same cases the singular form prints nothing.
#
#       The two exist side by side deliberately and neither replaces the other. The singular
#       form answers "which milestone comes next", which is the right question for a caller that
#       acts on exactly one. The plural form answers "which milestones are open at all", which
#       is the right question for a caller that evaluates every one of them and acts on each
#       verdict independently -- /slice's admission step, where a READY milestone sitting behind
#       a refusing one was unreachable precisely because only the first was ever evaluated.
#       `milestone_maturity_evaluate` is already per-id and serves both callers unchanged.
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
#   milestone_maturity_member_file_scope <state_file> <archive_file> <milestone_id> [<target_commit> <work_ref_commit>]
#       Prints the deduplicated, sorted union of `file_scope` over every task id in the named
#       milestone's flattened `batches[].task_ids`, one path per line. Looks each member up in
#       both `active_projects` and the flattened archive (reusing `milestone_maturity_done_open`'s
#       own archive flattening rather than deriving it a second time), so an archived member still
#       contributes its scope. `file_scope` is the source here, never `modified_files`: the latter
#       lives only in a task's own `.return-meta.json`, which is deleted along with the task
#       directory at archival, so it would silently go empty for any archived member. This is a
#       declarative union lookup over declared `task_ids`, not an inference heuristic.
#       OPTIONAL TRAILING ARGUMENTS: when both `target_commit` and `work_ref_commit` are given
#       and non-empty, each declared path is first resolved through the live
#       `target_commit`->`work_ref_commit` rename map (the `R###` lines of
#       `git diff --find-renames --name-status`, run in the caller's CWD) before the union/dedup
#       step above, so a declaration authored at a path's pre-rename location emits its current
#       location instead of a dead path nothing matches. Omitting either argument (or both)
#       reproduces today's output byte for byte -- the substitution step is skipped entirely, not
#       merely a no-op pass-through. A renamed-and-heavily-edited file that git's similarity
#       heuristic reports as a delete+add pair rather than an `R###` line is NOT substituted:
#       this is a graceful degrade, not a silent miss, since the companion validation seam in
#       `slice-series.sh` (`ss_check_no_unclaimed_deletions`) independently catches the `D` side
#       of such a pair. The rename-map lookup itself degrades to leaving every path unchanged,
#       with no error and no abort, on: a caller CWD that is not a git repository, either commit
#       argument failing to resolve, or the diff invocation itself returning non-zero.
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
#
# THE GOAL-GRAIN PAIR (the `/slice` goal-level entry point)
# -----------------------------------------------------------
# goal_maturity_candidate and goal_maturity_evaluate below restate predicate 3 (goal
# review-readiness, `milestone-review-handoff.sh`'s GOAL_DERIVE_JQ) on the SAME
# `milestone_maturity_done_open` def this file already shares with the milestone-grain pair --
# never a fourth, independently-derived done-ness rule. See
# context/standards/repo-level-declarations.md's "## The Milestone Maturity Predicate Family"
# section for why predicate 3, not predicate 1 (wrong arity over a milestone_ids set) or
# predicate 2 (vacuous for an open-but-done goal), is the one reused here.
#
#   goal_maturity_candidate <state_file>
#       Prints the `id` of the first `primary_goals` OBJECT entry in array order (a bare-string
#       entry derives nothing and is filtered out, mirroring GOAL_DERIVE_JQ); prints nothing when
#       no object entry exists, the goal layer is absent, or the file is missing/unparseable. No
#       richer pre-filter: no "goal closing" convention exists in the schema, so there is no
#       goal-grain analogue of the milestone candidate's `!= "closed"` test.
#
#   goal_maturity_evaluate <state_file> <archive_file> <goal_id>
#       The goal-grain predicate, mirroring `milestone_maturity_evaluate`'s result-variable
#       contract exactly. Sets, always returning 0:
#         GOAL_MATURITY_VERDICT  `ready` or `refuse`
#         GOAL_MATURITY_CLAUSE   empty on `ready`; else the one clause that decided it:
#           goal_not_found           -- no primary_goals entry has this id
#           no_declared_members      -- the goal's milestone_ids is empty (the vacuity guard)
#           milestone_id_unresolved  -- a declared milestone_ids entry resolves to no
#                                       roadmap_milestones entry (resolved_n != declared_n, with
#                                       the specific dangling id(s) named in the message -- never
#                                       silently dropped, mirroring the handoff's own guard (b))
#           member_not_review_ready  -- a member fails predicate 3's own test,
#                                       `(status == "closed") or (b >= 1 and b_done == b)`,
#                                       naming the specific unready member
#         GOAL_MATURITY_MESSAGE  empty on `ready`; else the one-line operator-facing refusal
#                                 naming the specific id/member that decided it
#       Each clause is reached only when the one before it did not decide. Degrades gracefully: a
#       missing/unparseable state file, archive file, or an id matching nothing all resolve to a
#       named `refuse` clause, never a non-zero function return and never a terminated caller.
#
#   goal_maturity_member_groups <state_file> <archive_file> <goal_id> [<target_commit> <work_ref_commit>]
#       A reporting-only sibling, mirroring `milestone_maturity_member_file_scope`'s own
#       precedent: sets no verdict variable, is never consulted by `goal_maturity_evaluate` or
#       `goal_maturity_candidate` above, and degrades to empty output. Resolves the goal's
#       `milestone_ids` in DECLARED array order, calls `milestone_maturity_member_file_scope` per
#       resolved member -- threading the same two optional trailing commit arguments straight
#       through to that call, unexamined, so a caller passing them gets rename-following for
#       every member's scope and a caller omitting them gets today's output byte for byte, with
#       no second rule derived here -- and groups members whose file_scope path sets intersect
#       into one group
#       each -- the goal-level `file_scope` union ruling in
#       context/standards/repo-level-declarations.md's union/overlap subsection: MERGE, never
#       order, because `ss_check_assignment_and_globs`'s `path_in_two_slices` refusal
#       (slice-series.sh:381, exit 24) is independent of any `depends_on` edge, so ordering
#       cannot resolve a shared path. A group's paths are the plain set union of its members'
#       paths (so the shared path is deduped); members whose scopes are disjoint stay in
#       separate groups. Prints one compact JSON object per line,
#       `{"members": [...], "paths": [...]}` -- `members` in declared order, `paths`
#       deduplicated and sorted -- and the groups themselves are ordered by each group's lowest
#       member's position in the goal's declared `milestone_ids` order, so the stack order is
#       deterministic and author-declared. The union-find is MODELED on
#       `generate-task-order.sh:502-543` (`cc_find` with path compression, `cc_union`) --
#       reimplemented here, never called there, since that script's functions group by
#       dependency edges, never by path overlap.
#       Degrades to empty output with a zero return -- never a non-zero function return and never
#       an abort of the calling shell -- on: a missing/unparseable state file, a missing/
#       unparseable archive file, an id matching no goal, and a goal with no declared members.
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

# milestone_landed_on_line_jq($m; $declared_ids; $key) / milestone_landed_on_every_line_jq($m;
# $declared_ids) -- the SAME per-line landing rule the bash functions milestone_landed_on_line /
# milestone_landed_on_every_line (below, in this same file) implement, restated in jq for
# roadmap-integration.shs one-pass MS_RENDER_JQ, which cannot shell out once per milestone
# without breaking its single-jq-pass architecture. Keep both forms in step by construction --
# a change to one rule (the direct landed[] match, or the legacy review.state=="merged",
# landed[] empty, first-declared-line-only compatibility read) must land in both.
#
# milestone_landed_on_every_line_jq returns `null` (never `false`) on an empty $declared_ids --
# jqs analogue of the bash functions "skipped" string, distinguishable from both `true` and
# `false` by a caller using `== null` rather than truthy/falsy coercion.
def milestone_landed_on_line_jq($m; $declared_ids; $key):
  ($m.landed // []) as $landed
  | if ($landed | any(.line == $key or .target == $key)) then true
    elif ($landed | length) == 0 and (($m.review.state // "") == "merged")
    then (($declared_ids | first) // null) == $key
    else false
    end;
def milestone_landed_on_every_line_jq($m; $declared_ids):
  if ($declared_ids | length) == 0 then null
  else ($declared_ids | all(. as $k | milestone_landed_on_line_jq($m; $declared_ids; $k)))
  end;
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

# milestone_maturity_candidates <state_file> -- the plural form: every non-closed id, one per
# line, in array order. The SAME jq filter the singular form uses, without its `head -1`; the
# singular form is deliberately left byte-unchanged rather than reimplemented in terms of this
# one, so no caller of it can be affected by this addition.
#
# D7 (specs/931): this function and milestone_maturity_evaluate below stay LINE-BLIND -- neither
# takes nor resolves a target, and neither is touched by the per-line landing mechanism this
# task adds. Both run before a target is resolved; widening either with a sixth clause here
# would force an earlier target resolution in every caller, or a refusal clause neither could
# actually evaluate at the point it runs. The per-line filter (milestone_landed_on_line /
# milestone_landed_on_every_line, below) is a SUBTRACTION a caller applies once a target IS
# known, never a clause added to these two.
milestone_maturity_candidates() {
  local state_file="${1:-}"
  [ -n "$state_file" ] && [ -f "$state_file" ] || return 0
  jq -r '(.roadmap_milestones // [])[] | select((.progress.status // "") != "closed") | (.id | tostring)' \
    "$state_file" 2>/dev/null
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

  # Clause 2: no_declared_members (D1's vacuity guard). FULL authored membership (task_ids
  # union done_ids) -- a milestone whose every member is already pruned into done_ids by
  # state-write.sh is maximally "ready to cut", never vacuously no_declared_members.
  member_ids="$(printf '%s' "$m_json" | jq -c '[(.batches // [])[] | ((.task_ids // []) + (.done_ids // []))[]] | unique')"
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

# _mml_resolve_renames <target_commit> <work_ref_commit> <newline-separated paths on stdin>
# Substitutes each input path through the old-path->new-path rename map derived from the
# `R###` lines of `git diff --find-renames --name-status <target_commit> <work_ref_commit>`,
# run in the caller's CWD (this lib takes no repo-directory argument). Prints one path per
# line, substituted where a rename matched and unchanged otherwise. Degrades to printing the
# input unchanged -- never a non-zero return, never an abort of the calling shell -- when the
# CWD is not a git repository, either commit argument fails `git rev-parse --verify`, or the
# diff invocation itself returns non-zero. A renamed-and-heavily-edited path that git's
# similarity heuristic reports as a delete+add pair (no `R###` line) is left unchanged: a
# graceful degrade, not a silent miss, since `ss_check_no_unclaimed_deletions` in
# `slice-series.sh` independently catches the `D` side of such a pair.
_mml_resolve_renames() {
  local target_commit="$1" work_ref_commit="$2" paths rename_lines p status old new
  declare -A _mml_rn_map=()

  paths="$(cat)"

  if ! git rev-parse --git-dir >/dev/null 2>&1 || \
     ! git rev-parse --verify "${target_commit}^{commit}" >/dev/null 2>&1 || \
     ! git rev-parse --verify "${work_ref_commit}^{commit}" >/dev/null 2>&1; then
    printf '%s\n' "$paths"
    return 0
  fi

  rename_lines="$(git diff --find-renames --name-status "$target_commit" "$work_ref_commit" 2>/dev/null)"
  if [ $? -ne 0 ]; then
    printf '%s\n' "$paths"
    return 0
  fi

  while IFS=$'\t' read -r status old new; do
    [ -n "$status" ] || continue
    case "$status" in
      R*) [ -n "$old" ] && [ -n "$new" ] && _mml_rn_map["$old"]="$new" ;;
    esac
  done <<< "$rename_lines"

  while IFS= read -r p; do
    [ -n "$p" ] || continue
    printf '%s\n' "${_mml_rn_map[$p]:-$p}"
  done <<< "$paths"
  return 0
}

# milestone_maturity_member_file_scope <state_file> <archive_file> <milestone_id> [<target_commit> <work_ref_commit>]
milestone_maturity_member_file_scope() {
  local state_file="${1:-}" archive_file="${2:-}" milestone_id="${3:-}"
  local target_commit="${4:-}" work_ref_commit="${5:-}"
  local arch_arg raw_paths

  [ -n "$state_file" ] && [ -f "$state_file" ] || return 0
  jq -e 'type == "object"' "$state_file" >/dev/null 2>&1 || return 0

  arch_arg="/dev/null"
  if [ -n "$archive_file" ] && [ -f "$archive_file" ] && \
     jq -e 'type == "object"' "$archive_file" >/dev/null 2>&1; then
    arch_arg="$archive_file"
  fi

  raw_paths="$(jq -r --arg id "$milestone_id" --slurpfile arch "$arch_arg" \
    "${MILESTONE_MATURITY_JQ_DEFS}"'
    ($arch[0] // {}) as $a
    | (.active_projects // []) as $ap
    | milestone_maturity_done_open($a; $ap; '"$_mml_terminal"') as $mm
    | ( (.roadmap_milestones // []) | map(select((.id | tostring) == $id)) | .[0] ) as $m
    | if $m == null then empty else
        # FULL authored membership (task_ids union done_ids): a done member still contributed
        # files, and still belongs in the aggregated file-scope union this helper returns.
        ( [ (($m.batches // [])[] | ((.task_ids // []) + (.done_ids // []))[]) ] | unique ) as $mids
        | $mm.archived as $archived
        | ( [ $mids[] as $mid
              | ( ($ap[] | select(.project_number == $mid) | (.file_scope // [])[]),
                  ($archived[] | select(.project_number == $mid) | (.file_scope // [])[]) )
            ] | .[] )
      end
  ' "$state_file" 2>/dev/null)"

  if [ -n "$target_commit" ] && [ -n "$work_ref_commit" ]; then
    raw_paths="$(printf '%s\n' "$raw_paths" | _mml_resolve_renames "$target_commit" "$work_ref_commit")"
  fi

  printf '%s\n' "$raw_paths" | sed '/^$/d' | sort -u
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
        # FULL authored membership (task_ids union done_ids): a report over "every declared
        # member" must still list a member once it has been pruned into done_ids.
        ( reduce (($m.batches // [])[] | ((.task_ids // []) + (.done_ids // []))[]) as $mid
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

# goal_maturity_candidate <state_file>
goal_maturity_candidate() {
  local state_file="${1:-}"
  [ -n "$state_file" ] && [ -f "$state_file" ] || return 0
  jq -r '(.primary_goals // [])[] | select(type == "object") | (.id | tostring)' \
    "$state_file" 2>/dev/null | head -1
  return 0
}

# goal_maturity_evaluate <state_file> <archive_file> <goal_id>
goal_maturity_evaluate() {
  local state_file="${1:-}" archive_file="${2:-}" goal_id="${3:-}"
  local arch_arg g_json eval_json declared_n resolved_n dangling_csv not_ready_id

  GOAL_MATURITY_VERDICT="refuse"
  GOAL_MATURITY_CLAUSE="goal_not_found"
  GOAL_MATURITY_MESSAGE="Refused: no state file to resolve goal '${goal_id}' against."

  if [ -z "$state_file" ] || [ ! -f "$state_file" ] || \
     ! jq -e 'type == "object"' "$state_file" >/dev/null 2>&1; then
    return 0
  fi

  arch_arg="/dev/null"
  if [ -n "$archive_file" ] && [ -f "$archive_file" ] && \
     jq -e 'type == "object"' "$archive_file" >/dev/null 2>&1; then
    arch_arg="$archive_file"
  fi

  # Clause 1: goal_not_found
  g_json="$(jq -c --arg id "$goal_id" \
    '(.primary_goals // [])[] | select(type == "object") | select((.id | tostring) == $id)' \
    "$state_file" 2>/dev/null | head -1)"
  if [ -z "$g_json" ]; then
    GOAL_MATURITY_MESSAGE="Refused: no primary_goals entry has id '${goal_id}'."
    return 0
  fi

  # Clause 2: no_declared_members (the vacuity guard)
  declared_n="$(printf '%s' "$g_json" | jq -r '(.milestone_ids // []) | length')"
  if [ -z "$declared_n" ] || [ "$declared_n" -eq 0 ] 2>/dev/null; then
    GOAL_MATURITY_CLAUSE="no_declared_members"
    GOAL_MATURITY_MESSAGE="Refused: goal '${goal_id}' declares no milestone_ids."
    return 0
  fi

  # Clauses 3 & 4 need the shared done-ness rule plus each resolved member's batch counts --
  # predicate 3's own rule (milestone-review-handoff.sh's GOAL_DERIVE_JQ guard (c)), restated on
  # milestone_maturity_done_open, never a fourth independently-derived done-ness rule.
  eval_json="$(jq -c --slurpfile arch "$arch_arg" --argjson g "$g_json" \
    "${MILESTONE_MATURITY_JQ_DEFS}"'
    ($arch[0] // {}) as $a
    | (.active_projects // []) as $ap
    | milestone_maturity_done_open($a; $ap; '"$_mml_terminal"') as $mm
    | $mm.done as $done
    | (.roadmap_milestones // []) as $ms
    | ($g.milestone_ids // [] | map(tostring)) as $mids
    | [ $mids[] | . as $mid | select(($ms | map(.id | tostring) | index($mid)) == null) ] as $dangling
    | [ $mids[] as $mid
        | ($ms[] | select((.id | tostring) == $mid)) as $m
        # FULL authored membership (task_ids union done_ids): matches
        # milestone-review-handoff.shs own DERIVE_JQ/GOAL_DERIVE_JQ so b/b_done never
        # diverge between the two "is this goals milestone ready" derivations.
        | ( [ ($m.batches // [])[] | ((.task_ids // []) + (.done_ids // [])) as $ids
              | { ids: $ids, open: [$ids[] | select(IN($done[]) | not)] } ] ) as $bs
        | { id: $mid,
            status: ($m.progress.status // "none"),
            b: ($bs | length),
            b_done: ([$bs[] | select((.open | length) == 0)] | length) } ] as $members
    | { declared_n: ($mids | length),
        resolved_n: ($members | length),
        dangling: $dangling,
        not_ready: [ $members[] | select(((.status == "closed") or (.b >= 1 and .b_done == .b)) | not) | .id ] }
  ' "$state_file" 2>/dev/null)"

  if [ -z "$eval_json" ] || [ "$eval_json" = "null" ]; then
    GOAL_MATURITY_CLAUSE="goal_not_found"
    GOAL_MATURITY_MESSAGE="Refused: could not evaluate goal '${goal_id}' members against roadmap_milestones/active_projects/archive."
    return 0
  fi

  declared_n="$(printf '%s' "$eval_json" | jq -r '.declared_n')"
  resolved_n="$(printf '%s' "$eval_json" | jq -r '.resolved_n')"

  # Clause 3: milestone_id_unresolved -- a dangling milestone_ids entry, named, never silently
  # dropped (mirrors the handoff's own guard (b)).
  if [ "$resolved_n" -ne "$declared_n" ]; then
    dangling_csv="$(printf '%s' "$eval_json" | jq -r '.dangling | join(", ")')"
    GOAL_MATURITY_CLAUSE="milestone_id_unresolved"
    GOAL_MATURITY_MESSAGE="Refused: goal '${goal_id}' names ${declared_n} milestone id(s) but only ${resolved_n} resolve to a roadmap_milestones entry (unresolved: ${dangling_csv})."
    return 0
  fi

  # Clause 4: member_not_review_ready
  not_ready_id="$(printf '%s' "$eval_json" | jq -r '.not_ready[0] // empty')"
  if [ -n "$not_ready_id" ]; then
    GOAL_MATURITY_CLAUSE="member_not_review_ready"
    GOAL_MATURITY_MESSAGE="Refused: goal '${goal_id}' member ${not_ready_id} is not review-ready; finish its declared batches or close it before this goal is ready to cut."
    return 0
  fi

  # shellcheck disable=SC2034  # result variable, read by the sourcing caller
  GOAL_MATURITY_VERDICT="ready"
  # shellcheck disable=SC2034  # result variable, read by the sourcing caller
  GOAL_MATURITY_CLAUSE=""
  # shellcheck disable=SC2034  # result variable, read by the sourcing caller
  GOAL_MATURITY_MESSAGE=""
  return 0
}

# _mml_gmg_parent -- union-find parent map for goal_maturity_member_groups below, reset at the
# start of each call. MODELED on generate-task-order.sh:502-543's cc_parent/cc_find/cc_union
# (path-compressed union-find) -- reimplemented, never called, because that script's functions
# group by dependency edges, never by path overlap.
declare -A _mml_gmg_parent

# _mml_gmg_find <x> -- find root representative with path compression.
_mml_gmg_find() {
  local x="$1" gp
  while [[ "${_mml_gmg_parent[$x]:-$x}" != "$x" ]]; do
    gp="${_mml_gmg_parent[${_mml_gmg_parent[$x]}]:-${_mml_gmg_parent[$x]}}"
    _mml_gmg_parent["$x"]="$gp"
    x="${_mml_gmg_parent[$x]}"
  done
  echo "$x"
}

# _mml_gmg_union <x> <y> -- merge two components.
_mml_gmg_union() {
  local rx ry
  rx="$(_mml_gmg_find "$1")"
  ry="$(_mml_gmg_find "$2")"
  [[ "$rx" != "$ry" ]] && _mml_gmg_parent["$rx"]="$ry"
  return 0
}

# goal_maturity_member_groups <state_file> <archive_file> <goal_id> [<target_commit> <work_ref_commit>]
goal_maturity_member_groups() {
  local state_file="${1:-}" archive_file="${2:-}" goal_id="${3:-}"
  local target_commit="${4:-}" work_ref_commit="${5:-}"
  local g_json mid i j mi mj root
  local -a mids=() group_roots=() group_members=() group_paths=()
  declare -A paths_of
  declare -A root_seen

  [ -n "$state_file" ] && [ -f "$state_file" ] || return 0
  jq -e 'type == "object"' "$state_file" >/dev/null 2>&1 || return 0

  g_json="$(jq -c --arg id "$goal_id" \
    '(.primary_goals // [])[] | select(type == "object") | select((.id | tostring) == $id)' \
    "$state_file" 2>/dev/null | head -1)"
  [ -n "$g_json" ] || return 0

  mapfile -t mids < <(printf '%s' "$g_json" | jq -r '(.milestone_ids // [])[] | tostring')
  [ "${#mids[@]}" -gt 0 ] || return 0

  # Reset the shared union-find state for this call, then initialize each member as its own
  # component.
  _mml_gmg_parent=()
  for mid in "${mids[@]}"; do
    _mml_gmg_parent["$mid"]="$mid"
  done

  # Fetch each member's file_scope paths exactly once.
  for mid in "${mids[@]}"; do
    paths_of["$mid"]="$(milestone_maturity_member_file_scope "$state_file" "$archive_file" "$mid" "$target_commit" "$work_ref_commit")"
  done

  # Union every pair of members whose path sets intersect.
  for ((i = 0; i < ${#mids[@]}; i++)); do
    mi="${mids[$i]}"
    [ -n "${paths_of[$mi]}" ] || continue
    for ((j = i + 1; j < ${#mids[@]}; j++)); do
      mj="${mids[$j]}"
      [ -n "${paths_of[$mj]}" ] || continue
      if comm -12 <(printf '%s\n' "${paths_of[$mi]}" | sort -u) \
                   <(printf '%s\n' "${paths_of[$mj]}" | sort -u) | grep -q .; then
        _mml_gmg_union "$mi" "$mj"
      fi
    done
  done

  # Group by root, in declared order -- a group's position is its first (lowest) member's
  # declared-order position, so group_roots is already stack-ordered as it is built.
  for mid in "${mids[@]}"; do
    root="$(_mml_gmg_find "$mid")"
    if [ -z "${root_seen[$root]:-}" ]; then
      root_seen["$root"]=1
      group_roots+=("$root")
    fi
  done

  for root in "${group_roots[@]}"; do
    group_members=()
    group_paths=()
    for mid in "${mids[@]}"; do
      [ "$(_mml_gmg_find "$mid")" = "$root" ] || continue
      group_members+=("$mid")
      while IFS= read -r p; do
        [ -n "$p" ] && group_paths+=("$p")
      done <<< "${paths_of[$mid]}"
    done
    jq -nc --argjson members "$(printf '%s\n' "${group_members[@]}" | jq -R . | jq -s .)" \
      --argjson paths "$(printf '%s\n' "${group_paths[@]+"${group_paths[@]}"}" | sed '/^$/d' | sort -u | jq -R . | jq -s .)" \
      '{members: $members, paths: $paths}'
  done
  return 0
}

# milestone_landed_on_line <state_file> <id> <line-key> -- true (exit 0) when milestone <id>
# carries a `landed[]` entry whose `line` OR `target` equals <line-key>; false (exit 1, or on
# any read failure) otherwise. This is the per-line SUBTRACTION predicate D7 describes:
# milestone_maturity_evaluate/_candidates stay line-blind (byte-unchanged by this task), and a
# caller that already knows a target subtracts a landed line from what those two functions
# report, rather than widening either of them with a sixth clause that cannot be evaluated
# before a target is resolved.
#
# COMPATIBILITY READ: when the milestone carries NO `landed[]` entries at all and its
# `review.state` is exactly "merged" -- the shape every store written before this field existed
# already carries -- true only when <line-key> equals the repository's FIRST declared
# `landing_lines` entry's own `id` (sourced via `batch_admission_landing_lines`'s own
# CWD-relative convention, matching every other reader in this codebase that resolves repo-level
# declarations against the invoking process's working directory rather than taking a root
# argument of its own). A legacy "merged" milestone therefore reads as landed on exactly ONE
# line, never on every line queried -- the omission half of this task's own DONE WHEN clause 2
# still holds for a legacy store: a cut for the repository's SECOND declared line still offers
# it. With no declared `landing_lines` at all, the compatibility branch has no "first declared
# line" to compare against and reads false for every <line-key>.
milestone_landed_on_line() {
  local state_file="${1:-}" milestone_id="${2:-}" line_key="${3:-}"
  [ -n "$state_file" ] && [ -f "$state_file" ] || return 1
  jq -e 'type == "object"' "$state_file" >/dev/null 2>&1 || return 1

  local verdict=""
  verdict="$(jq -r --arg id "$milestone_id" --arg key "$line_key" '
    ( (.roadmap_milestones // []) | map(select((.id | tostring) == $id)) | .[0] ) as $m
    | if $m == null then "false"
      else
        ( ($m.landed // []) | any(.line == $key or .target == $key) ) as $direct
        | if $direct then "true"
          elif (($m.landed // []) | length) == 0 and (($m.review.state // "") == "merged")
          then "compat"
          else "false"
          end
      end
  ' "$state_file" 2>/dev/null)"

  case "$verdict" in
  true)
    return 0
    ;;
  compat)
    # shellcheck source=batch-admission-lib.sh disable=SC1091
    source "$(dirname "${BASH_SOURCE[0]}")/batch-admission-lib.sh" 2>/dev/null
    local first_line=""
    if command -v batch_admission_landing_lines >/dev/null 2>&1; then
      first_line="$(batch_admission_landing_lines . 2>/dev/null | jq -r '.[0].id // empty' 2>/dev/null)"
    fi
    [ -n "$first_line" ] && [ "$first_line" = "$line_key" ]
    return $?
    ;;
  *)
    return 1
    ;;
  esac
}

# milestone_landed_on_every_line <state_file> <archive> <id> <declared-lines-json> -- echoes
# exactly one of "true", "false", or "skipped" on stdout (always exit 0 -- a report, never a
# refusal), distinguishable three ways by the caller, mirroring the stdout-verdict convention
# `ss_cmd_series_find`/`_ss_plan_is_spent` already use elsewhere in this task for a result that
# is not a plain pass/fail. <archive> is accepted for signature symmetry with this file's other
# <state_file> <archive_file> <id> readers but is not itself consulted here -- a milestone's
# `landed[]` array lives on its own roadmap_milestones entry in <state_file>, never in the
# archive's shape, so there is nothing for this predicate to read there.
#
# "skipped" -- <declared-lines-json> is empty, absent, "null", or not a non-empty JSON array --
# is the clause that keeps an undeclaring repository's close behaviour byte-identical to before
# this task: the per-line conjunct this predicate backs is OMITTED entirely by its caller on
# "skipped", never evaluated as vacuously true (which would close every milestone on an empty
# line set) or vacuously false (which would never close any milestone at all). "true" only when
# EVERY declared entry's own `id` passes `milestone_landed_on_line` -- composed from that
# predicate, one call per declared id, rather than a second, divergent re-derivation of the same
# per-line fact, which is what lets `milestone_landed_on_line`'s own COMPATIBILITY READ compose
# correctly here: a repository declaring exactly one line reads a legacy "merged" milestone with
# no `landed[]` as landed on every line (true, via that one line's compat read), while a
# repository declaring two or more lines correctly reads the same milestone as false until the
# remaining declared line(s) land for real.
milestone_landed_on_every_line() {
  local state_file="${1:-}" archive_file="${2:-}" milestone_id="${3:-}" declared_lines="${4:-}"
  local declared_n=""

  declared_n="$(printf '%s' "$declared_lines" | jq 'if type == "array" then length else 0 end' 2>/dev/null)"
  case "$declared_n" in
  '' | *[!0-9]*) declared_n=0 ;;
  esac
  if [ "$declared_n" -eq 0 ] 2>/dev/null; then
    echo "skipped"
    return 0
  fi

  if [ -z "$state_file" ] || [ ! -f "$state_file" ] || \
     ! jq -e 'type == "object"' "$state_file" >/dev/null 2>&1; then
    echo "skipped"
    return 0
  fi

  if ! jq -e --arg id "$milestone_id" \
    '(.roadmap_milestones // []) | any(.[]; (.id | tostring) == $id)' \
    "$state_file" >/dev/null 2>&1; then
    echo "false"
    return 0
  fi

  # Composed from milestone_landed_on_line, one call per declared id, rather than a second,
  # divergent jq re-derivation of the same per-line fact -- this is what lets the COMPATIBILITY
  # READ (a legacy "merged" milestone with no landed[] reads as landed on the repository's
  # FIRST declared line only) compose correctly here too: a repository declaring exactly one
  # line reads such a milestone as landed on every line (true), while a repository declaring
  # two or more lines correctly reads it as landed on only the first (false) until the
  # remaining declared line(s) land for real.
  local -a ids=()
  mapfile -t ids < <(printf '%s' "$declared_lines" | jq -r '.[].id' 2>/dev/null)

  local id
  for id in "${ids[@]}"; do
    [ -n "$id" ] || continue
    milestone_landed_on_line "$state_file" "$milestone_id" "$id" || { echo "false"; return 0; }
  done
  echo "true"
  return 0
}

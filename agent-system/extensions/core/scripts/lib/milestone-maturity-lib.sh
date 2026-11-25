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

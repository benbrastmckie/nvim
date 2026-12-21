#!/usr/bin/env bash
# slice-series.sh - the one script /slice drives: check, build, status over a single series
# document. Pure git plumbing. Never touches HEAD, the shared index, or the working tree.
#
# THIS SCRIPT NEVER CALLS: git push, git checkout, git switch, git merge, git rebase, git
# replay, or any gh/glab WRITE subcommand (create/close/edit/merge/update/review/comment/api).
# Decision D9 carves out exactly two READ-ONLY exceptions, both confined to
# ss_forge_request_reconciled, itself called only from inside ss_cmd_abandon's pass-1
# reconciliation branch: `gh pr view` and `glab mr view`. Neither ever mutates anything on the
# forge. Grepping this file for any of the forbidden WRITE-shaped invocations (outside this
# header) returns nothing; the test suite asserts it over the script's non-comment lines.
#
# SUBCOMMANDS (exactly eight; any other argument, including none, is a named refusal)
# -------------------------------------------------------------------------------------
#   reconcile                  Takes NO document-path argument (the one exception to the
#                               CANDIDATE-DOCUMENT convention below): globs every durable series
#                               document under specs/.orchestration/slices/*.json and brings the
#                               slice/milestone layers up to date before anything else reads
#                               them. Degrades and skips (never refuses) a document that fails to
#                               parse, is missing a required key, or whose target/work_ref fail to
#                               resolve live, and keeps only documents whose resolved work_ref
#                               commit equals the current checkout. For each kept document,
#                               generalizes the content-based `merged=yes` test `status` already
#                               computes (ss_slice_content_matches_target) from a reported fact to
#                               a write, for every slice not already `state == "merged"`; rewrites
#                               the document in place only when at least one slice actually
#                               changed. Then, over every `merged` slice id (fresh or
#                               already-recorded) matching a `roadmap_milestones[]` entry not
#                               already `progress.status == "closed"`, tests all-members-terminal
#                               via `lib/milestone-maturity-lib.sh`'s shared
#                               `milestone_maturity_done_open` and closes every milestone that
#                               passes, setting both `progress.status` and `review.state` through
#                               exactly one `state-write.sh --regen-todo` call (which chains the
#                               roadmap regeneration through its own existing caller contract).
#                               Prints one `SLICE`/`MILESTONE` line per change, or exactly one
#                               nothing-stale line and zero writes on an all-clean invocation.
#                               Never pushes, never opens or closes anything on a forge, and
#                               writes no series document outside specs/.orchestration/ (which is
#                               itself gitignored, so this subcommand commits nothing).
#   check <document-path|->    Validates a series document without writing anything:
#                               (a) the target is an ancestor of the work ref; (b) every path
#                               in the target->work-ref difference is in exactly one slice,
#                               matched by not_landing, or matched by the standing
#                               SS_STANDING_NOT_LANDING set (held back rather than refused; see
#                               the not_landing schema key below); (c) no declared SLICE glob matches zero
#                               paths of the difference (a zero-hit not_landing glob is a
#                               reported no-op instead -- see ss_print_degraded_notes and the
#                               not_landing schema key below); (d) every depends_on entry names a declared
#                               slice and the edge set has no cycle (bounded DFS, no persisted
#                               order); (e) every slice is at or under the bar or carries one of
#                               the two accepted over_bar_reason values. Prints the counts a
#                               caller's proposal table needs.
#   build [--only <id>] <document-path|->   Turns an approved series document into one commit
#                               per buildable slice (private index overlay, write-tree,
#                               commit-tree) and moves each slice's ref by compare-and-swap.
#                               Refuses whatever `check` refuses by routing through the same
#                               validation entry point. With `--only <id>`, materializes exactly
#                               that one slice and leaves every other slice's recorded fields
#                               byte-identical; an id not declared in the document is a named
#                               refusal (31) that writes nothing.
#   status <document-path|->   Reports, per slice, the local ref and the remote tracking ref
#                               against the recorded commit, plus the content-based merged test.
#   next <document-path|->     Reports the single next uncovered slice, selected by
#                               specs/state.json's roadmap_milestones array order (the declared
#                               priority signal; no separate ranking heuristic exists or is
#                               computed here). Coverage is read from the given document's own
#                               slices[].state: "merged" means covered, nothing else does. Prints
#                               one line and performs no git resolution and no write -- a pure
#                               read-only report, like `status`.
#   abandon <document-path>    Deletes the series document and every local ref it records,
#                               printing one line per removal (each ref name, then the document
#                               path). Refuses (33) and deletes nothing at all if any slice has a
#                               remote ref in the local ref database or a recorded request_url --
#                               that case is not purely local, and closing the open request is the
#                               operator's job, never this script's. Does not accept `-` (32):
#                               there is no durable path to delete for a document that only ever
#                               existed on stdin.
#   defer <document-path> <id> [--clear]   A jq read-modify-write over the named slice only:
#                               sets `open_deferred` (true) and `open_deferred_at` (an ISO-8601
#                               timestamp), or removes both under `--clear`. This is an
#                               orthogonal operator-intent axis, not a `state` transition -- it
#                               reads and writes no field but these two, touches no other slice,
#                               and performs no git ref operation. An id not declared in the
#                               document is a named refusal (35) that writes nothing. Does not
#                               accept `-` (34): the whole point of `defer` is a mutation the
#                               next invocation can see, which a document that only ever existed
#                               on stdin cannot provide -- the same rationale `abandon` already
#                               applies to itself.
#   landing-mode get           Reads the per-repo landing-mode record at
#                               specs/.orchestration/slice-landing-mode.json (CWD-relative, the
#                               same posture ss_cmd_reconcile already reads series documents
#                               from) and prints one line, `mode=<pr|squash> source=<last-used|
#                               default>`. Degrades to `mode=pr source=default` -- never refuses
#                               -- when the record is absent, unreadable, not a JSON object, or
#                               holds an unrecognised `mode`. Never writes.
#   landing-mode set <pr|squash>   Creates specs/.orchestration/ if absent and writes
#                               `{"mode": "<value>"}` to the same record, with the same plain
#                               `printf '%s\n' ... >"$f"` convention `ss_cmd_reconcile` already
#                               uses for series documents. An unrecognised value refuses with the
#                               existing exit `2 usage_error`.
#
# Every subcommand except `reconcile` and `landing-mode` takes a CANDIDATE-DOCUMENT input: a positional path, or
# `-` to read the series document from stdin. `reconcile` alone takes no document argument at
# all -- it globs every durable document itself (see its own entry above). This is deliberately
# NOT the durable series path
# (specs/.orchestration/slices/<series id>.json) -- for every OTHER subcommand, the script has no
# notion of a "durable" path at all. A caller validating a not-yet-approved proposal passes a
# throwaway candidate document (or feeds it on stdin); only once a caller has decided to persist
# it does it pass the durable path itself. This is how a validation run can produce the counts a
# proposal prompt needs without writing anything. `reconcile` is the one exception: it knows the
# durable glob itself, because it has no candidate document to be given in the first place.
#
# THE SERIES-DOCUMENT SCHEMA
# ----------------------------
# A series document is one JSON object:
#   series_id           string, stable identifier for this series.
#   target: {
#     remote             string, the remote this series targets (may be "").
#     branch             string, the branch on that remote (may be "").
#     commit             string, the target's resolved commit as of the last build (may be "");
#                         used as a fallback when remote/branch do not resolve live.
#   }
#   work_ref: {
#     name               string, a ref name resolved live when non-empty (e.g. a branch, or
#                         "HEAD"); may be "".
#     commit             string, the work ref's resolved commit as of the last build (may be
#                         ""); used as a fallback when name does not resolve live.
#   }
#   bar: {
#     lines              number, the lines-added threshold.
#     files              number, the files-changed threshold.
#     source             one of: "declared" | "measured" | "default" | "chosen at prompt".
#     n                  number, optional; the sample size backing a "measured" source.
#   }
#   landing_mode         string, optional, one of "pr" | "squash"; absent means "pr". Set once,
#                         at this document's first durable write, and never rewritten by a
#                         re-cut, an append, or a repair. In "squash" mode, `build` refuses to
#                         resolve an unmerged-base for any slice with an unmerged dependency
#                         (reporting the same `waiting` output `check`/`build` already use for a
#                         dependency that has not landed), so no stack and no force push can
#                         arise in that mode. An unrecognised value refuses (10,
#                         document_invalid) at validation time, in both `check` and `build`.
#   not_landing          array of path globs (shell-style wildcards, plus the directory-shaped
#                         trailing-slash form documented at _ss_path_matches_glob); a diff path
#                         matching one
#                         of these, and no slice's paths, does not land in this series. A
#                         declared not_landing glob matching zero difference paths is a reported
#                         no-op (ss_print_degraded_notes' not_landing_degraded= line), never a
#                         refusal -- any path it fails to hold back still trips the
#                         path_unassigned backstop (23), which is a more specific diagnosis than
#                         a zero-hit refusal would have been. SS_STANDING_NOT_LANDING (currently
#                         just "specs/**") augments whatever this document declares: a path
#                         matching neither a slice's own paths nor a declared not_landing glob is
#                         still held back, not refused, when it matches the standing set --
#                         disclosed on every run via the always-present not_landing_standing=
#                         line (ss_print_standing_line), zeros shown as zeros. A slice's own
#                         glob always wins first; the standing set is consulted only in the
#                         per-path classification's final else branch, after both a slice hit and
#                         a declared not_landing hit have already been ruled out.
#   generated_paths      array of path globs (same shell-style/trailing-slash semantics as
#                         not_landing), document-level, owned by this field's addition
#                         (branch_aware_orchestration_and_squash_landing, per the decision
#                         record's "What is counted" bullet). A path matching one of these globs
#                         still LANDS in whichever slice's own paths glob claims it, and is still
#                         LISTED in that slice's printed files= count -- this field changes
#                         nothing about assignment, not_landing, or the files count. It changes
#                         exactly one thing: a matching path's added-line count is excluded from
#                         ss_check_bar's lines= sum for the slice that carries it. Disclosed on
#                         every check/build run via the always-present not_landing_generated=
#                         line (ss_print_generated_line), zeros shown as zeros, mirroring
#                         not_landing_standing='s convention: a document declaring no
#                         generated_paths still prints an explicit "none declared" line, never a
#                         blank one. Absent or empty reads as an empty array; a document with no
#                         generated_paths key at all is measured and printed exactly as before
#                         this field existed.
#   slices               array of objects, each:
#     id                 string, unique within this document.
#     title              string.
#     paths              array of path globs (shell-style wildcards) this slice's commit
#                         carries. An entry ending in "/" declares a directory and claims every
#                         path beneath it at any depth -- see _ss_path_matches_glob. Two entries
#                         in the SAME slice may overlap (a directory entry beside an explicit
#                         member path beneath it): that is a redundant declaration, not a
#                         path_in_two_slices (24) collision, which counts distinct slice ids.
#     old_path_claims    array of literal (NEVER glob) old paths this slice claims as the OLD
#                         half of a rename (or an ordinary deletion) whose NEW half, if any, is
#                         declared separately via this slice's own `paths`. Consulted by
#                         ss_check_no_unclaimed_deletions (36) and by ss_slice_diff_entries's
#                         pathspec assembly (so ss_overlay_slice_tree's build step actually
#                         force-removes the stale blob), and by ss_check_locked_slice_paths (29,
#                         Decision D9) on the same footing as `paths`. Deliberately NOT consulted
#                         by ss_check_assignment_and_globs: a literal old path never appears in
#                         its rename-aware `--name-only` (NEW-side) diff enumeration, so including
#                         it there would always trip glob_empty (25) -- being invisible to that
#                         one check is this field's entire purpose, not an omission. This is the
#                         sanctioned way to claim a rename's OLD half when its old and new names
#                         share no common substring, without an over-broad directory glob. Absent
#                         or empty reads as an empty array; a document with no old_path_claims key
#                         at all behaves exactly as before this field existed.
#     depends_on         array of other slice ids this slice is built on top of.
#     cut_commit         string, optional, a commit on the work ref's first-parent history --
#                         usually a milestone's own completion commit -- used IN PLACE OF `paths`:
#                         this slice's tree is `cut_commit`'s own tree less the not-landing set,
#                         never a base overlaid with selected diff entries, so it never
#                         participates in the per-path partition
#                         (ss_check_assignment_and_globs / ss_check_no_unclaimed_deletions skip
#                         every cut_commit-bearing slice entirely). A slice declaring neither
#                         `cut_commit` nor `paths` is checked and built exactly as before this
#                         field existed. A slice declaring BOTH, or a document mixing a
#                         cut_commit-bearing slice with a paths-bearing one, is refused
#                         (39, mixed_series_cut_commit) -- mixed path-grain/commit-cut series are
#                         out of scope for this addition. Across all cut_commit-bearing slices in
#                         one document, in document order: the resolved target must be an
#                         ancestor of each `cut_commit` and each `cut_commit` must be on the
#                         resolved work ref's history (37, cut_commit_off_history), and each
#                         `cut_commit` must be an ancestor of the next (38,
#                         cut_commit_out_of_order). Immutable on the same footing as `paths` for a
#                         `pushed`/`open`/`merged` slice (29, locked_slice_paths; composes with,
#                         never bypasses, the narrow re-cut-in-place allowance `paths` has).
#     over_bar_reason     one of "single_file" | "generated_tree" | "" (unset); the only two
#                         accepted escapes from the size bar (a single file that cannot be
#                         divided, and a declared generated or mechanical tree landing alone).
#     state              one of: "proposed" | "built" | "pushed" | "open" | "merged".
#     ref                string, the slice's branch ref once built
#                         (refs/heads/slice/<series id>/<id>).
#     commit             string, the slice's built commit.
#     base_commit        string, the commit the slice's tree was overlaid onto.
#     base_slice         string, the id of the slice whose commit this slice's tree was
#                         overlaid onto, empty when that was the target.
#     request_url        string, the pull request URL once opened.
#     reviewer           string, optional, the attached reviewer's login once one has been
#                         requested. Written only by the command's own forge step, on reviewer
#                         attach success -- never read or written by `check`/`build`/`status`/
#                         `next`/`abandon`/`defer`.
#     open_deferred      boolean, optional (default absent/false), written only by the `defer`
#                         subcommand. An operator-intent axis orthogonal to `state`: a slice can
#                         be `built` (or `pushed`) and still carry `open_deferred=true`,
#                         distinguishing "built and deliberately held back" from "built and not
#                         yet considered" (the latter is the absence of this field, not a
#                         distinct value). Never read or written by `check`/`build`/`status`/
#                         `next`/`abandon`.
#     open_deferred_at   string, optional, an ISO-8601 timestamp set alongside `open_deferred`
#                         and cleared alongside it by `defer --clear`.
#     supersession       object, optional, written only by `build` when this slice was
#                         `pushed`/`open` and its locked `paths`/`old_path_claims` gained one or
#                         more deletion-shaped entries under the narrow re-cut-in-place allowance
#                         (ss_check_locked_slice_paths, SS_SUPERSESSION_ADDED): {
#                           prior_commit   string, this slice's own built `commit` immediately
#                                          before this repair build.
#                           paths_added    array, the newly declared paths/old_path_claims
#                                          entries this repair admitted.
#                           reason         string, a fixed description naming the repair.
#                         }. Overwritten (never accumulated) on each successive repair, so it
#                         always names only the most recent one. Absent on every slice that has
#                         never been re-cut in place. Never read or written by
#                         `check`/`status`/`next`/`abandon`/`defer` -- a disclosure record only,
#                         consulted by nothing downstream in this script.
#
# The pull-request body for slice <id> of series <series id> lives beside the series document
# at specs/.orchestration/slices/<series id>/<id>.md -- this script never writes outside that
# directory and the durable series-document path a caller gives it, and the only deletion it
# ever performs (abandon) is confined to that same document path plus the local refs it records.
#
# USAGE
# -----
#   slice-series.sh check <document-path|->
#   slice-series.sh build [--only <id>] <document-path|->
#   slice-series.sh status <document-path|->
#   slice-series.sh next <document-path|->
#   slice-series.sh defer <document-path> <id> [--clear]
#   slice-series.sh abandon <document-path>
#
# EXIT CODES
# ----------
#   0   success
#   2   usage_error                no subcommand, an unknown subcommand, or a missing document
#                                   argument
#  10   document_invalid            the candidate document is not a JSON object, or is missing
#                                   a required top-level key
#  11   document_unreadable         the candidate document path does not exist (or stdin could
#                                   not be read)
#  20   target_unresolvable         target.remote/target.branch/target.commit resolve to no
#                                   commit
#  21   work_ref_unresolvable       work_ref.name/work_ref.commit resolve to no commit
#  22   target_not_ancestor        the resolved target is not an ancestor of the resolved work
#                                   ref
#  23   path_unassigned             a difference path matches no slice's paths and no
#                                   not_landing glob
#  24   path_in_two_slices          a difference path matches more than one slice's paths
#  25   glob_empty                  a declared SLICE glob matches zero paths of the difference.
#                                   (A zero-hit not_landing glob is no longer a refusal -- it is
#                                   a reported no-op; see the not_landing_degraded= line below.)
#                                   A slice's `old_path_claims` entries are NEVER checked here --
#                                   see the slices schema key's own doc comment above for why
#                                   that exemption is the field's entire purpose.
#  26   depends_on_unknown          a depends_on entry names a slice id that is not declared
#  27   depends_on_cycle            the depends_on edge set contains a cycle
#  28   over_bar_no_reason         RETAINED, EMITTED BY NOTHING. A slice over the bar with no
#                                   accepted over_bar_reason is reported per-row (see
#                                   ss_check_bar's own doc comment) rather than refusing. The code
#                                   and identifier are kept at this number, unrenumbered, so this
#                                   table and any caller matching on it stay valid.
#  29   locked_slice_paths         Decision D9: the candidate redeclares a different `paths`
#                                   or `old_path_claims` set for a slice that is
#                                   `pushed`/`open`/`merged` in the durable series document at
#                                   specs/.orchestration/slices/<series_id>.json, or drops a
#                                   `pushed`/`open` slice's id entirely. Once a slice reaches
#                                   `pushed` its declared paths and old_path_claims are
#                                   immutable; only a still-`proposed` slice may be freely
#                                   redivided by a re-cut. Dropping a `merged` slice's id is NOT
#                                   this refusal -- see ss_check_locked_slice_paths's own doc
#                                   comment.
#  30   ref_compare_and_swap_conflict   build's three-argument `git update-ref` found the ref
#                                   had moved since it was read
#  31   only_slice_unknown         `build --only <id>` named an id not declared in the given
#                                   document; writes nothing
#  32   abandon_stdin_unsupported  abandon was given `-`; stdin has nothing on disk to delete
#  33   abandon_open_request       a slice has a remote ref in the local ref database or a
#                                   recorded request_url; abandon refuses and deletes nothing
#  34   defer_stdin_unsupported    defer was given `-`; stdin has nothing on disk to update
#  35   defer_slice_unknown        `defer <id>` named an id not declared in the given document;
#                                   writes nothing
#  36   unclaimed_deletion_or_rename   a target->work_ref difference path is a deletion, or the
#                                   OLD half of a rename, that no slice's own `paths` glob or
#                                   `old_path_claims` literal entry claims. The standing
#                                   `specs/**` holdback is exempt; a document-declared
#                                   `not_landing` glob is NOT -- declare the path in the owning
#                                   slice's own `paths` instead, or in its `old_path_claims` when
#                                   it is a rename's OLD half whose name shares no common
#                                   substring with the NEW name (the sanctioned way to claim such
#                                   a path without an over-broad directory glob). Checked BEFORE
#                                   23 path_unassigned, so a D/R path reaches this named code
#                                   rather than the generic one.
#  37   cut_commit_off_history     a slice's declared `cut_commit` is not on the resolved work
#                                   ref's first-parent-reachable history, or the resolved target
#                                   is not an ancestor of it.
#  38   cut_commit_out_of_order    across all cut_commit-bearing slices in one document, in
#                                   document order, a later slice's `cut_commit` is not a
#                                   descendant of an earlier slice's `cut_commit`.
#  39   mixed_series_cut_commit    one slice declares both `cut_commit` and a non-empty `paths`,
#                                   or a document declares at least one cut_commit-bearing slice
#                                   alongside at least one paths-bearing slice. Mixed
#                                   path-grain/commit-cut series are out of scope for this
#                                   addition; a successor may resolve the interaction later.
#
# REFUSAL CONVENTION (decision: one named reason, one exit code, per class above)
# -----------------------------------------------------------------------------------
#   REFUSED: slice-series.sh: <reason>: <message>
# printed to stderr, followed by `exit <code>`. Every resolver below is called as a plain
# statement, never wrapped in "$(...)" -- exit inside a command-substitution subshell would
# only terminate that subshell, silently losing the refusal's exit code.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"

# Guarded source of the shared gitignore predicate (same pattern as git-commit-scoped.sh's own
# V13 classification gate: a guarded `source ... 2>/dev/null`, an availability flag, and a
# `declare -F` check on the function actually landing). Used ONLY to classify a degraded
# not_landing note's reason below (never to decide whether the degrade happens -- see
# ss_print_degraded_notes). A failed source, or a missing path_is_gitignored even after a
# successful one, leaves SS_SPECS_IGNORE_LIB_AVAILABLE empty and every classification below
# falls through to "no matching difference path" unchanged -- fail-open on the note's wording
# only, never on the script's behavior.
SS_SPECS_IGNORE_LIB_AVAILABLE=""
# shellcheck disable=SC1091
if source "${SCRIPT_DIR}/lib/specs-ignore-lib.sh" 2>/dev/null && declare -F path_is_gitignored >/dev/null 2>&1; then
  SS_SPECS_IGNORE_LIB_AVAILABLE="1"
fi

PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
# shellcheck source=deploy-root-guard.sh disable=SC1091
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
[ -n "${REPO_ROOT:-}" ] && PROJECT_ROOT="$REPO_ROOT"
cd "$PROJECT_ROOT" || exit 1

ss_usage() {
  echo "Usage: $0 {check|status|next} <document-path|->" >&2
  echo "       $0 build [--only <id>] <document-path|->" >&2
  echo "       $0 defer <document-path> <id> [--clear]" >&2
  echo "       $0 abandon <document-path>" >&2
  echo "       $0 reconcile" >&2
  exit 2
}

# ss_refuse <exit_code> <reason> <message> -- the one refusal path every check below uses.
# Never call this inside "$(...)"; see the header note above.
ss_refuse() {
  local code="$1" reason="$2" message="$3"
  echo "REFUSED: slice-series.sh: ${reason}: ${message}" >&2
  exit "$code"
}

SS_DOC=""
SS_OUT_DOC=""

# SS_STANDING_NOT_LANDING -- the patterns held back from every slice of every series whether or
# not a document declares them. `specs/**` is on this list because task-management artifacts are
# never part of a reviewable slice, under either a tracked or an untracked `specs/` posture. The
# sanctioned override is a slice claiming the path in its own `paths`: a slice's own glob is
# tested first in ss_check_assignment_and_globs's per-path loop and always wins before this
# standing set is ever consulted. Not configurable (no env override, no per-document opt-out) --
# see the script's own header for the full rationale.
SS_STANDING_NOT_LANDING=("specs/**")

# ss_load_document <path|-> -- sets SS_DOC to the document's raw JSON text, or refuses.
ss_load_document() {
  local path="$1"
  if [ "$path" = "-" ]; then
    SS_DOC="$(cat)"
  else
    if [ ! -f "$path" ]; then
      ss_refuse 11 document_unreadable "no such file: ${path}"
    fi
    SS_DOC="$(cat "$path")"
  fi
  if ! printf '%s' "$SS_DOC" | jq -e 'type == "object"' >/dev/null 2>&1; then
    ss_refuse 10 document_invalid "candidate document is not a JSON object"
  fi
  local missing
  missing="$(printf '%s' "$SS_DOC" | jq -r '
    ["series_id","target","work_ref","bar","not_landing","slices"] - keys | .[]' 2>/dev/null)"
  if [ -n "$missing" ]; then
    ss_refuse 10 document_invalid "missing required key(s): $(printf '%s' "$missing" | tr '\n' ' ')"
  fi
}

# ss_check_landing_mode -- validates the document's OPTIONAL landing_mode field, called by both
# `check` and `build` right after ss_load_document's required-key test. Absent means "pr" and is
# valid; "pr" and "squash" are the only recognised present values; anything else refuses (10,
# document_invalid) naming the bad value -- never a silent default to "pr", because that would
# make a squash series behave as a PR series with no diagnostic. landing_mode is deliberately NOT
# added to ss_load_document's own required-key list above: it stays optional there.
ss_check_landing_mode() {
  local mode
  mode="$(printf '%s' "$SS_DOC" | jq -r '.landing_mode // "pr"')"
  case "$mode" in
  pr | squash) ;;
  *)
    ss_refuse 10 document_invalid "landing_mode must be \"pr\" or \"squash\" when present; got: ${mode}"
    ;;
  esac
}

# ss_resolve_target_commit -- echoes the target's resolved commit, or empty. Never refuses;
# the caller checks for an empty result and refuses with the right exit code for its subcommand.
ss_resolve_target_commit() {
  local remote branch commit resolved=""
  remote="$(printf '%s' "$SS_DOC" | jq -r '.target.remote // empty')"
  branch="$(printf '%s' "$SS_DOC" | jq -r '.target.branch // empty')"
  commit="$(printf '%s' "$SS_DOC" | jq -r '.target.commit // empty')"
  if [ -n "$remote" ] && [ -n "$branch" ]; then
    resolved="$(git rev-parse -q --verify "refs/remotes/${remote}/${branch}" 2>/dev/null || true)"
  fi
  if [ -z "$resolved" ] && [ -n "$branch" ]; then
    resolved="$(git rev-parse -q --verify "${branch}^{commit}" 2>/dev/null || true)"
  fi
  if [ -z "$resolved" ] && [ -n "$commit" ]; then
    resolved="$(git rev-parse -q --verify "${commit}^{commit}" 2>/dev/null || true)"
  fi
  printf '%s' "$resolved"
}

# ss_resolve_work_ref_commit -- echoes the work ref's resolved commit, or empty.
ss_resolve_work_ref_commit() {
  local name commit resolved=""
  name="$(printf '%s' "$SS_DOC" | jq -r '.work_ref.name // empty')"
  commit="$(printf '%s' "$SS_DOC" | jq -r '.work_ref.commit // empty')"
  if [ -n "$name" ]; then
    resolved="$(git rev-parse -q --verify "${name}^{commit}" 2>/dev/null || true)"
  fi
  if [ -z "$resolved" ] && [ -n "$commit" ]; then
    resolved="$(git rev-parse -q --verify "${commit}^{commit}" 2>/dev/null || true)"
  fi
  printf '%s' "$resolved"
}

# ss_resolve_commits -- sets SS_TARGET_COMMIT / SS_WORK_COMMIT, or refuses with 20/21.
SS_TARGET_COMMIT=""
SS_WORK_COMMIT=""
ss_resolve_commits() {
  SS_TARGET_COMMIT="$(ss_resolve_target_commit)"
  [ -n "$SS_TARGET_COMMIT" ] || ss_refuse 20 target_unresolvable "target.remote/target.branch/target.commit did not resolve to a commit"
  SS_WORK_COMMIT="$(ss_resolve_work_ref_commit)"
  [ -n "$SS_WORK_COMMIT" ] || ss_refuse 21 work_ref_unresolvable "work_ref.name/work_ref.commit did not resolve to a commit"
}

# ss_check_ancestor -- refuses 22 unless SS_TARGET_COMMIT is an ancestor of SS_WORK_COMMIT.
ss_check_ancestor() {
  if ! git merge-base --is-ancestor "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT" 2>/dev/null; then
    ss_refuse 22 target_not_ancestor "target ${SS_TARGET_COMMIT} is not an ancestor of work_ref ${SS_WORK_COMMIT}"
  fi
}

# SS_ANY_CUT_COMMIT -- set by ss_check_cut_commit_mode below (0 or 1): whether this document
# declares at least one cut_commit-bearing slice. Read by ss_check_assignment_and_globs and
# ss_check_no_unclaimed_deletions (which both skip entirely, a no-op pass, when it is 1 -- by
# this point the mixed-series refusal below has already guaranteed "all or none") and by
# ss_check_bar (which branches to a whole-tree measurement instead of a pathspec-filtered one).
SS_ANY_CUT_COMMIT=0
# SS_CUT_IDS -- document-order list of cut_commit-bearing slice ids, populated only when
# SS_ANY_CUT_COMMIT=1. SS_CUT_PARENT -- id -> the commit its own cut tree is measured/built
# against (the previous cut_commit slice's own cut_commit, or SS_TARGET_COMMIT for the first).
# Both populated once, here, so ss_check_bar (and, in a later phase, the build primitive) never
# recompute the same chaining ss_check_cut_commit_mode already validated.
declare -ga SS_CUT_IDS=()
declare -gA SS_CUT_PARENT=()

# ss_check_cut_commit_mode -- the commit-cut addition's own check-time gate, run immediately
# after ss_check_ancestor and before ss_check_no_unclaimed_deletions/ss_check_assignment_and_globs
# so SS_ANY_CUT_COMMIT is known before either of those functions runs. Refuses (39) a mixed
# document or a slice declaring both cut_commit and a non-empty paths; refuses (37) a cut_commit
# off the resolved target..work_ref history; refuses (38) an out-of-order pair, in document
# order. A no-op (SS_ANY_CUT_COMMIT stays 0) for a document with no cut_commit-bearing slice at
# all -- every existing path-grain document is measured and printed exactly as before this
# function existed.
ss_check_cut_commit_mode() {
  local -a ids
  mapfile -d '' -t ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')

  local any_cut=0 any_pathgrain=0
  local id
  for id in "${ids[@]}"; do
    [ -n "$id" ] || continue
    local has_cut has_paths
    has_cut="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | ((.cut_commit // "") != "")')"
    has_paths="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | ((.paths // []) | length > 0)')"
    if [ "$has_cut" = "true" ] && [ "$has_paths" = "true" ]; then
      ss_refuse 39 mixed_series_cut_commit "slice '${id}' declares both cut_commit and a non-empty paths; a slice may use one or the other, never both"
    fi
    if [ "$has_cut" = "true" ]; then
      any_cut=1
      SS_CUT_IDS+=("$id")
    else
      any_pathgrain=1
    fi
  done

  if [ "$any_cut" -eq 1 ] && [ "$any_pathgrain" -eq 1 ]; then
    ss_refuse 39 mixed_series_cut_commit "this document declares both a cut_commit-bearing slice and a paths-bearing slice; mixed path-grain/commit-cut series are out of scope and refused"
  fi

  SS_ANY_CUT_COMMIT="$any_cut"
  [ "$any_cut" -eq 1 ] || return 0

  local prev_commit="" cc
  for id in "${SS_CUT_IDS[@]}"; do
    [ -n "$id" ] || continue
    cc="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .cut_commit // ""')"
    if ! git merge-base --is-ancestor "$cc" "$SS_WORK_COMMIT" 2>/dev/null; then
      ss_refuse 37 cut_commit_off_history "slice '${id}' cut_commit '${cc}' is not on the resolved work ref's history"
    fi
    if ! git merge-base --is-ancestor "$SS_TARGET_COMMIT" "$cc" 2>/dev/null; then
      ss_refuse 37 cut_commit_off_history "slice '${id}' cut_commit '${cc}' is not a descendant of the resolved target ${SS_TARGET_COMMIT}"
    fi
    if [ -n "$prev_commit" ] && ! git merge-base --is-ancestor "$prev_commit" "$cc" 2>/dev/null; then
      ss_refuse 38 cut_commit_out_of_order "slice '${id}' cut_commit '${cc}' is not a descendant of the prior commit-cut slice's cut_commit '${prev_commit}', in document order"
    fi
    SS_CUT_PARENT["$id"]="${prev_commit:-$SS_TARGET_COMMIT}"
    prev_commit="$cc"
  done
}

# _ss_path_matches_glob <path> <glob> -- the shared shell-glob membership test
# ss_check_assignment_and_globs and ss_check_no_unclaimed_deletions both call, rather than each
# inlining its own copy of the intentional unquoted-RHS idiom.
#
# DIRECTORY-SHAPED ENTRY: a pattern ending in "/" declares a directory and matches every path
# beneath it, at any depth -- `tests/contracts/goldens/` is read as `tests/contracts/goldens/*`.
# Without this, such an entry is a literal pattern that no `git diff --name-only` path can ever
# satisfy, since none ends in a slash: a slice declaring one refused with `glob_empty` (25) and a
# not_landing entry declaring one silently held nothing back, in both cases naming the pattern
# rather than the real fault. A bare `*` on the right of `[[ == ]]` is pattern matching, not
# pathname expansion, so it crosses `/` and no `globstar` shopt is needed for the any-depth reach.
# The trailing slash is the only shape normalized here; every other pattern is passed through
# unchanged, so an explicitly declared `dir/*` or `dir/**` behaves exactly as it always has.
_ss_path_matches_glob() {
  local _pat="$2"
  case "$_pat" in
    */) _pat="${_pat}*" ;;
  esac
  # shellcheck disable=SC2053 # intentional unquoted RHS: shell glob match, not literal
  [[ "$1" == $_pat ]]
}

# ss_check_assignment_and_globs -- validates (b) and (c) together: every difference path is in
# exactly one slice's paths or matched by not_landing, and no declared glob (a slice's own, or
# not_landing) matches zero difference paths. Sets SS_ASSIGNED / SS_UNASSIGNED / SS_TWO /
# SS_NOTLAND / SS_DIFF_TOTAL on success; refuses (23, 24, 25) otherwise.
SS_ASSIGNED=0
SS_UNASSIGNED=0
SS_TWO=0
SS_NOTLAND=0
SS_DIFF_TOTAL=0
# SS_STANDING_HITS -- count of difference paths held back by SS_STANDING_NOT_LANDING alone (no
# slice claimed them, no document not_landing entry declared them). Included in SS_NOTLAND too;
# tracked separately only so the always-printed not_landing_standing= line can report its own
# count, with zeros shown as zeros.
SS_STANDING_HITS=0
# SS_NOTLAND_DEGRADED -- one entry per not_landing glob matching zero difference paths this
# invocation, formatted "<pattern>\x1f<reason>" (reason: "gitignored" or "no matching difference
# path"). Populated here, printed by ss_print_degraded_notes. A slice's own glob matching zero
# difference paths is unaffected by this array -- it still refuses with glob_empty (25).
SS_NOTLAND_DEGRADED=()
ss_check_assignment_and_globs() {
  local -a diff_paths
  mapfile -d '' -t diff_paths < <(git diff --name-only -z "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT")
  SS_DIFF_TOTAL="${#diff_paths[@]}"

  # A commit-cut document (SS_ANY_CUT_COMMIT=1, set by ss_check_cut_commit_mode, which has
  # already guaranteed every slice is cut_commit-bearing) never participates in the per-path
  # partition this function validates -- the whole point of the addition. diff_total is still
  # reported; assigned/unassigned/in_two_slices/not_landing stay at their zero defaults, since
  # no per-path classification ran. A path-grain-only document (the default, every existing
  # case) reaches none of this and is measured exactly as before this guard existed.
  [ "${SS_ANY_CUT_COMMIT:-0}" -eq 0 ] || return 0

  local -a g_kind g_owner g_pattern g_hits
  local entry
  while IFS= read -r -d '' entry; do
    [ -n "$entry" ] || continue
    local k o pat
    IFS=$'\x1f' read -r k o pat <<<"$entry"
    g_kind+=("$k")
    g_owner+=("$o")
    g_pattern+=("$pat")
    g_hits+=(0)
  done < <(printf '%s' "$SS_DOC" | jq -j '
    def sep: "\u001f";
    (.slices[] | .id as $id | (.paths // [])[] | "slice" + sep + $id + sep + .),
    ((.not_landing // [])[] | "notland" + sep + "" + sep + .)
    | . + "\u0000"
  ')

  local n="${#g_pattern[@]}"
  local p
  for p in "${diff_paths[@]}"; do
    [ -n "$p" ] || continue
    # slice_owners -- the DISTINCT slice ids claiming this path, not the count of matching
    # patterns. Check 24 asks "is this path in two slices", so one slice declaring two patterns
    # that both reach the same path (`dir/` beside an explicit `dir/file.json`, or `a/*` beside
    # `a/b`) is a redundant declaration within ONE slice, never a two-slice collision; counting
    # patterns reported it as the latter and refused. The per-pattern g_hits[] tally below is
    # deliberately still per-pattern: it feeds the glob_empty (25) zero-hit check, which is a
    # question about each pattern's own reach and would be wrong to dedupe.
    local slice_owners="" nl_hit=0
    local j
    for ((j = 0; j < n; j++)); do
      if _ss_path_matches_glob "$p" "${g_pattern[j]}"; then
        g_hits[j]=$((g_hits[j] + 1))
        if [ "${g_kind[j]}" = "slice" ]; then
          case " $slice_owners " in
            *" ${g_owner[j]} "*) ;;
            *) slice_owners="${slice_owners}${slice_owners:+ }${g_owner[j]}" ;;
          esac
        else
          nl_hit=1
        fi
      fi
    done
    local slice_hits=0
    [ -n "$slice_owners" ] && slice_hits=$(set -- $slice_owners; echo $#)
    if [ "$slice_hits" -ge 2 ]; then
      ss_refuse 24 path_in_two_slices "path '${p}' matches more than one slice's paths (slices: ${slice_owners// /, })"
    elif [ "$slice_hits" -eq 1 ]; then
      SS_ASSIGNED=$((SS_ASSIGNED + 1))
    elif [ "$nl_hit" -eq 1 ]; then
      SS_NOTLAND=$((SS_NOTLAND + 1))
    else
      local standing_hit=0
      local standing_pattern
      for standing_pattern in "${SS_STANDING_NOT_LANDING[@]}"; do
        if _ss_path_matches_glob "$p" "$standing_pattern"; then
          standing_hit=1
          break
        fi
      done
      if [ "$standing_hit" -eq 1 ]; then
        SS_NOTLAND=$((SS_NOTLAND + 1))
        SS_STANDING_HITS=$((SS_STANDING_HITS + 1))
      else
        SS_UNASSIGNED=$((SS_UNASSIGNED + 1))
        ss_refuse 23 path_unassigned "path '${p}' is not assigned to any slice and does not match not_landing"
      fi
    fi
  done

  for ((j = 0; j < n; j++)); do
    if [ "${g_hits[j]}" -eq 0 ]; then
      if [ "${g_kind[j]}" = "slice" ]; then
        ss_refuse 25 glob_empty "slice '${g_owner[j]}' glob '${g_pattern[j]}' matches zero paths of the difference"
      else
        local nl_reason="no matching difference path"
        if [ -n "$SS_SPECS_IGNORE_LIB_AVAILABLE" ] && path_is_gitignored "$PROJECT_ROOT" "${g_pattern[j]}"; then
          nl_reason="gitignored"
        fi
        SS_NOTLAND_DEGRADED+=("${g_pattern[j]}"$'\x1f'"${nl_reason}")
      fi
    fi
  done
}

# ss_check_no_unclaimed_deletions -- refuses (36, unclaimed_deletion_or_rename) a
# target->work_ref deletion, or the OLD half of a rename, that no slice's own `paths` glob or
# `old_path_claims` literal entry claims -- the K4 failure's own mechanism: a deletion nobody
# declared is invisible to ss_check_assignment_and_globs's `--name-only` enumeration above, so
# it never reaches any refusal there. Self-contained: runs its OWN
# `git diff --find-renames --name-status -z` invocation, deliberately not reusing or altering
# ss_check_assignment_and_globs's own `--name-only` enumeration, so that well-covered function's
# behavior carries no risk from this addition. Tests only a `D`-status path and an `R###` line's
# OLD path against each slice's own `paths` glob, then (when unclaimed by any glob) against each
# slice's own `old_path_claims` by exact string equality -- `old_path_claims` is the sanctioned
# way to claim a rename's OLD half when its name shares no substring with the NEW name, without
# which a directory-wide glob would be the only alternative (never the NEW half of a rename, and
# never an ordinary modified/added path -- those are ss_check_assignment_and_globs's business,
# unchanged). The standing `specs/**` holdback (SS_STANDING_NOT_LANDING) is exempt, same as
# above, because task-management artifacts are routinely deleted or renamed on archival with no
# correct remedy available; a document-declared `not_landing` glob is deliberately NOT consulted
# here at all -- it is precisely the K4 failure this check exists to catch, and the correct
# remedy is to declare the path in the owning slice's own `paths` or `old_path_claims`, never a
# `not_landing` entry. Called BEFORE ss_check_assignment_and_globs (from both ss_cmd_check and
# the build path, after ss_check_ancestor) so a D/R path reaches this named, informative code
# before it could ever reach the generic `23 path_unassigned` -- see Decision D2 in this fix's
# own implementation plan for why that ordering, rather than checking after, is required.
ss_check_no_unclaimed_deletions() {
  # A commit-cut document never declares paths/old_path_claims at all (mixed mode is refused
  # upstream by ss_check_cut_commit_mode), so this check's whole deletion-claim model does not
  # apply -- a clean no-op pass, same guard condition ss_check_assignment_and_globs uses.
  [ "${SS_ANY_CUT_COMMIT:-0}" -eq 0 ] || return 0

  local -a all_patterns all_old_claims tokens
  local i n status p pat claim claimed standing_hit standing_pattern

  mapfile -d '' -t all_patterns < <(printf '%s' "$SS_DOC" | jq -j '
    (.slices[] | (.paths // [])[]) | . + "\u0000"
  ')

  # old_path_claims -- literal (non-glob) old paths, consulted here on the same footing as
  # `paths` but matched by exact string equality rather than _ss_path_matches_glob (Decision
  # D1/D2 in this fix's own implementation plan). Absent or empty reads as an empty array.
  mapfile -d '' -t all_old_claims < <(printf '%s' "$SS_DOC" | jq -j '
    (.slices[] | (.old_path_claims // [])[]) | . + "\u0000"
  ')

  mapfile -d '' -t tokens < <(git diff --find-renames --name-status -z "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT")

  n="${#tokens[@]}"
  i=0
  while [ "$i" -lt "$n" ]; do
    status="${tokens[$i]}"
    i=$((i + 1))
    case "$status" in
      R*)
        # R### lines carry OLD then NEW path; only the OLD half is a refusal candidate here.
        p="${tokens[$i]}"
        i=$((i + 2))
        ;;
      D)
        p="${tokens[$i]}"
        i=$((i + 1))
        ;;
      *)
        # An ordinary single-path record (M, A, ...) is not this check's concern.
        i=$((i + 1))
        continue
        ;;
    esac
    [ -n "$p" ] || continue

    claimed=0
    for pat in "${all_patterns[@]+"${all_patterns[@]}"}"; do
      if _ss_path_matches_glob "$p" "$pat"; then
        claimed=1
        break
      fi
    done
    if [ "$claimed" -eq 0 ]; then
      for claim in "${all_old_claims[@]+"${all_old_claims[@]}"}"; do
        if [ "$p" = "$claim" ]; then
          claimed=1
          break
        fi
      done
    fi
    [ "$claimed" -eq 1 ] && continue

    standing_hit=0
    for standing_pattern in "${SS_STANDING_NOT_LANDING[@]}"; do
      if _ss_path_matches_glob "$p" "$standing_pattern"; then
        standing_hit=1
        break
      fi
    done
    [ "$standing_hit" -eq 1 ] && continue

    ss_refuse 36 unclaimed_deletion_or_rename "path '${p}' (status ${status}) is deleted or renamed in the target->work_ref difference and is not claimed by any slice's paths or old_path_claims"
  done
}

# _ss_deletion_shaped_paths -- prints, one per NUL-terminated token, every path in the
# target->work_ref difference that is a deletion (status D) or the OLD half of a rename (status
# R###) -- the universe a 866 re-cut-in-place's newly added locked-slice entries must be confined
# to. Requires SS_TARGET_COMMIT/SS_WORK_COMMIT already resolved (true by the point
# ss_check_locked_slice_paths runs in both ss_cmd_check and ss_cmd_build).
_ss_deletion_shaped_paths() {
  local -a tokens
  mapfile -d '' -t tokens < <(git diff --find-renames --name-status -z "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT")
  local i=0 n="${#tokens[@]}" status p
  while [ "$i" -lt "$n" ]; do
    status="${tokens[$i]}"
    i=$((i + 1))
    case "$status" in
      R*) p="${tokens[$i]}"; i=$((i + 2)) ;;
      D) p="${tokens[$i]}"; i=$((i + 1)) ;;
      *) i=$((i + 1)); continue ;;
    esac
    [ -n "$p" ] && printf '%s\0' "$p"
  done
}

# SS_SUPERSESSION_ADDED -- slice id -> JSON array (string form) of the paths/old_path_claims
# entries a 866 re-cut-in-place allowance admitted for that id this invocation. Populated by
# ss_check_locked_slice_paths below; consumed by ss_cmd_build to write the per-slice
# `supersession` record (prior_commit/paths_added/reason) alongside the ordinary
# commit/base_commit/base_slice/ref/state update. Empty for every id that was not re-cut in
# place this run.
declare -gA SS_SUPERSESSION_ADDED=()

# ss_check_locked_slice_paths -- Decision D9: a slice's declared `paths` become immutable the
# moment it first reaches `pushed`, and stay immutable through `open` and `merged` for as long
# as it is still declared; only a still-`proposed` slice may be freely redivided by a re-cut.
# Derives the durable series document at specs/.orchestration/slices/<series_id>.json from the
# CANDIDATE's own series_id (never the candidate's own input path) -- the candidate under
# validation is ordinarily that very durable path, and sometimes a throwaway re-cut draft
# compared against it. An absent durable document is a clean no-op pass: a series with no prior
# durable write has nothing to lock yet. Refuses (29, locked_slice_paths) when the candidate
# redeclares a different `paths` set for a locked slice it still declares (any of the three
# states), or drops a `pushed`/`open` slice's id entirely. Dropping a `merged` slice's id is
# NOT refused: once content has landed on the target and its milestone is closed, the
# target..work_ref diff already excludes its paths on its own -- an outstanding review is what
# this decision protects, and a merged slice has none. Comparison is order-insensitive (as
# sorted arrays), since what D9 locks is the path SET, not its declaration order. No special
# case is needed when the candidate IS the durable document itself: it compares equal to itself
# by construction. `old_path_claims` is compared on the same footing as `paths`, as a second,
# independent sorted-array comparison -- a locked slice's rename claims are as immutable as its
# ordinary paths, for the same outstanding-review reason.
#
# NARROW ALLOWANCE (866, re-cut in place): a `pushed`/`open` slice (never `merged` -- a merged
# slice's review is already closed, so there is no "in place" to repair) whose candidate `paths`
# and/or `old_path_claims` are each a SUPERSET of the durable set -- nothing dropped, something
# added -- is admitted without tripping this refusal when every added entry is deletion-shaped
# (every target->work_ref difference path it matches is a deletion or a rename's OLD half, per
# _ss_deletion_shaped_paths above). This is the one redeclaration D9 does not lock: a reviewer's
# open request gains a deletion it was missing, never a live addition, a path moved to a
# different slice, a dependency change, or a retarget -- every one of those still refuses 29
# exactly as before this allowance existed. The admitted added entries are recorded into
# SS_SUPERSESSION_ADDED for ss_cmd_build to persist as a `supersession` record.
ss_check_locked_slice_paths() {
  local series_id durable_path
  series_id="$(printf '%s' "$SS_DOC" | jq -r '.series_id // ""')"
  [ -n "$series_id" ] || return 0
  durable_path="specs/.orchestration/slices/${series_id}.json"
  [ -f "$durable_path" ] || return 0

  local durable_doc
  durable_doc="$(cat "$durable_path" 2>/dev/null)" || return 0
  [ -n "$durable_doc" ] || return 0

  local -a locked_ids
  mapfile -d '' -t locked_ids < <(printf '%s' "$durable_doc" | jq -j '
    .slices[] | select(.state == "pushed" or .state == "open" or .state == "merged") | .id | . + "\u0000"' 2>/dev/null)

  # 866's "retarget" refusal: when any slice has an OUTSTANDING review (pushed/open -- never
  # merged, which carries no blocking request and is deliberately exempt from the rest of this
  # function's "still declared" branch too), the document-level `target` is immutable -- a
  # re-cut that changes what the whole series builds against is never admitted by the narrow
  # deletion-superset allowance below (which touches only one slice's own
  # paths/old_path_claims), on the same footing as a locked slice's own fields.
  local any_open_review=0 lid
  for lid in "${locked_ids[@]}"; do
    [ -n "$lid" ] || continue
    local lstate
    lstate="$(printf '%s' "$durable_doc" | jq -r --arg id "$lid" '.slices[] | select(.id == $id) | .state // ""')"
    if [ "$lstate" = "pushed" ] || [ "$lstate" = "open" ]; then
      any_open_review=1
      break
    fi
  done
  if [ "$any_open_review" -eq 1 ]; then
    local durable_target candidate_target
    durable_target="$(printf '%s' "$durable_doc" | jq -c '.target // {}')"
    candidate_target="$(printf '%s' "$SS_DOC" | jq -c '.target // {}')"
    if [ "$durable_target" != "$candidate_target" ]; then
      ss_refuse 29 locked_slice_paths "series '${series_id}' has a pushed/open/merged slice; its declared target is immutable and cannot be redeclared by a re-cut"
    fi
  fi

  local id
  for id in "${locked_ids[@]}"; do
    [ -n "$id" ] || continue
    if printf '%s' "$SS_DOC" | jq -e --arg id "$id" '.slices[] | select(.id == $id)' >/dev/null 2>&1; then
      # depends_on is locked on the same footing as paths/old_path_claims for any locked id --
      # a re-cut changing which slices this one builds on top of is the "change dependencies"
      # class 866's decision-record bullet names, never admitted by the narrow
      # deletion-superset allowance below (paths/old_path_claims only).
      local durable_deps candidate_deps
      durable_deps="$(printf '%s' "$durable_doc" | jq -c --arg id "$id" '
        [.slices[] | select(.id == $id) | (.depends_on // [])[]] | sort')"
      candidate_deps="$(printf '%s' "$SS_DOC" | jq -c --arg id "$id" '
        [.slices[] | select(.id == $id) | (.depends_on // [])[]] | sort')"
      if [ "$durable_deps" != "$candidate_deps" ]; then
        ss_refuse 29 locked_slice_paths "slice '${id}' is pushed/open/merged; its declared depends_on is immutable and cannot be redeclared by a re-cut"
      fi
      # cut_commit is immutable on the same footing as paths/old_path_claims/depends_on for any
      # locked id -- 880's commit-cut addition. Composes with, never bypasses, the narrow
      # deletion-superset allowance below, which is about paths/old_path_claims only (a
      # cut_commit-bearing slice never declares paths at all, by the mixed-series refusal).
      local durable_cut candidate_cut
      durable_cut="$(printf '%s' "$durable_doc" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .cut_commit // ""')"
      candidate_cut="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .cut_commit // ""')"
      if [ "$durable_cut" != "$candidate_cut" ]; then
        ss_refuse 29 locked_slice_paths "slice '${id}' is pushed/open/merged; its declared cut_commit is immutable and cannot be redeclared by a re-cut"
      fi
      # Still declared -- its paths may not be redeclared, whatever its locked state, UNLESS the
      # narrow 866 allowance above admits the redeclaration (pushed/open only; superset-by-
      # deletion-only; nothing dropped).
      local durable_paths candidate_paths durable_old_claims candidate_old_claims durable_state
      durable_paths="$(printf '%s' "$durable_doc" | jq -c --arg id "$id" '
        [.slices[] | select(.id == $id) | (.paths // [])[]] | sort')"
      candidate_paths="$(printf '%s' "$SS_DOC" | jq -c --arg id "$id" '
        [.slices[] | select(.id == $id) | (.paths // [])[]] | sort')"
      durable_old_claims="$(printf '%s' "$durable_doc" | jq -c --arg id "$id" '
        [.slices[] | select(.id == $id) | (.old_path_claims // [])[]] | sort')"
      candidate_old_claims="$(printf '%s' "$SS_DOC" | jq -c --arg id "$id" '
        [.slices[] | select(.id == $id) | (.old_path_claims // [])[]] | sort')"
      durable_state="$(printf '%s' "$durable_doc" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .state // ""')"

      if [ "$durable_paths" = "$candidate_paths" ] && [ "$durable_old_claims" = "$candidate_old_claims" ]; then
        : # unchanged, nothing to check
      else
        local allowed=0 added_union="[]"
        if [ "$durable_state" = "pushed" ] || [ "$durable_state" = "open" ]; then
          local dropped_paths added_paths dropped_claims added_claims
          dropped_paths="$(jq -cn --argjson d "$durable_paths" --argjson c "$candidate_paths" '$d - $c')"
          added_paths="$(jq -cn --argjson d "$durable_paths" --argjson c "$candidate_paths" '$c - $d')"
          dropped_claims="$(jq -cn --argjson d "$durable_old_claims" --argjson c "$candidate_old_claims" '$d - $c')"
          added_claims="$(jq -cn --argjson d "$durable_old_claims" --argjson c "$candidate_old_claims" '$c - $d')"
          if [ "$dropped_paths" = "[]" ] && [ "$dropped_claims" = "[]" ] \
            && { [ "$added_paths" != "[]" ] || [ "$added_claims" != "[]" ]; }; then
            # Nothing dropped, something added (a superset). Confirm every added entry is
            # deletion-shaped before admitting it. `paths` entries are globs, checked against
            # the plain (no rename-detection) --name-only enumeration ss_check_assignment_and_globs
            # itself uses: EVERY diff path the new glob matches must be a deletion, not merely
            # one of them (a glob that also reaches a live modification is not deletion-shaped).
            # `old_path_claims` entries are literal, checked by exact membership in the
            # find-renames-aware deletion-shaped set (D or a rename's OLD half), the same
            # semantics ss_check_no_unclaimed_deletions already gives old_path_claims elsewhere.
            local -a plain_diff_paths deletion_shaped
            mapfile -d '' -t plain_diff_paths < <(git diff --name-only -z "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT")
            mapfile -d '' -t deletion_shaped < <(_ss_deletion_shaped_paths)
            local all_deletion_shaped=1
            local added_entry
            while IFS= read -r added_entry; do
              [ -n "$added_entry" ] || continue
              local matched_any=0 entry_all_del=1 dpath is_del dp
              for dpath in "${plain_diff_paths[@]}"; do
                [ -n "$dpath" ] || continue
                if _ss_path_matches_glob "$dpath" "$added_entry"; then
                  matched_any=1
                  is_del=0
                  for dp in "${deletion_shaped[@]}"; do
                    [ "$dp" = "$dpath" ] && is_del=1 && break
                  done
                  [ "$is_del" -eq 1 ] || entry_all_del=0
                fi
              done
              { [ "$matched_any" -eq 1 ] && [ "$entry_all_del" -eq 1 ]; } || all_deletion_shaped=0
            done < <(printf '%s' "$added_paths" | jq -r '.[]')
            while IFS= read -r added_entry; do
              [ -n "$added_entry" ] || continue
              local is_del=0 dp
              for dp in "${deletion_shaped[@]}"; do
                [ "$dp" = "$added_entry" ] && is_del=1 && break
              done
              [ "$is_del" -eq 1 ] || all_deletion_shaped=0
            done < <(printf '%s' "$added_claims" | jq -r '.[]')
            if [ "$all_deletion_shaped" -eq 1 ]; then
              allowed=1
              added_union="$(jq -cn --argjson p "$added_paths" --argjson c "$added_claims" '$p + $c')"
            fi
          fi
        fi
        if [ "$allowed" -eq 1 ]; then
          SS_SUPERSESSION_ADDED["$id"]="$added_union"
        else
          if [ "$durable_paths" != "$candidate_paths" ]; then
            ss_refuse 29 locked_slice_paths "slice '${id}' is pushed/open/merged; its declared paths are immutable and cannot be redeclared by a re-cut"
          fi
          if [ "$durable_old_claims" != "$candidate_old_claims" ]; then
            ss_refuse 29 locked_slice_paths "slice '${id}' is pushed/open/merged; its declared old_path_claims are immutable and cannot be redeclared by a re-cut"
          fi
        fi
      fi
    else
      # Dropped entirely. A MERGED slice is exempt from this branch: once its content has
      # landed on the target and its milestone is closed, the milestone drafter never
      # redrafts it and the target..work_ref diff already excludes its paths on its own (no
      # glob is declared for it, so there is nothing to assign or leave unassigned) -- dropping
      # it from a fresh re-cut is the normal, expected continuation, not a loss of review.
      # `pushed`/`open` have no such exemption: an outstanding request's reviewer is still
      # looking at a boundary this would silently redraw out from under them.
      local durable_state
      durable_state="$(printf '%s' "$durable_doc" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .state // ""')"
      if [ "$durable_state" != "merged" ]; then
        ss_refuse 29 locked_slice_paths "slice '${id}' is pushed/open in the durable series document and cannot be dropped by a re-cut; close its request on the forge, then run 'abandon' on the whole series instead"
      fi
    fi
  done
}

# ss_print_degraded_notes -- prints one line per SS_NOTLAND_DEGRADED entry (populated by
# ss_check_assignment_and_globs above): a declared not_landing glob matching zero difference
# paths is a reported no-op, never a refusal -- any path the glob failed to hold back still
# trips the path_unassigned backstop (23). Called from both ss_cmd_check and ss_cmd_build so the
# note is disclosed on every run that reaches validation. Prints nothing when the array is empty.
ss_print_degraded_notes() {
  local entry pattern reason
  for entry in "${SS_NOTLAND_DEGRADED[@]:-}"; do
    [ -n "$entry" ] || continue
    IFS=$'\x1f' read -r pattern reason <<<"$entry"
    echo "not_landing_degraded=${pattern} (${reason}; zero matches treated as a no-op)"
  done
}

# ss_print_standing_line -- always-present disclosure of the SS_STANDING_NOT_LANDING holdback's
# hit count (SS_STANDING_HITS, set by ss_check_assignment_and_globs above), zeros shown as zeros
# so an operator reading the proposal table sees the standing exclusion is in force even when it
# held nothing back this run. Called from both ss_cmd_check and ss_cmd_build.
ss_print_standing_line() {
  echo "not_landing_standing=specs/** hits=${SS_STANDING_HITS} (standing exclusion; task artifacts never land in a slice)"
}

# ss_print_unfinished_milestone_notes -- for each cut_commit-bearing slice (SS_CUT_IDS, set by
# ss_check_cut_commit_mode), cross-references the milestone its slice id names (the same
# milestone-by-id lookup ss_write_pr_body_if_absent already performs, inlined again here for the
# same static-source-assertion reason) against specs/state.json's roadmap_milestones member task
# statuses, and prints one disclosure line naming any member whose task is not yet terminal
# ([COMPLETED]/[ABANDONED]/[EXPANDED]). Parallel to ss_print_standing_line/ss_print_degraded_notes:
# a disclosure, never a refusal, called from both ss_cmd_check and ss_cmd_build. Degrades
# silently to no line at all -- not even a zeros-shown-as-zeros line -- when no milestone
# resolves for a slice id (the same degrade ss_write_pr_body_if_absent already takes for a
# legacy letter-id series) or when this document declares no cut_commit-bearing slice at all.
ss_print_unfinished_milestone_notes() {
  [ "${#SS_CUT_IDS[@]}" -gt 0 ] || return 0
  local state_file="specs/state.json"
  [ -f "$state_file" ] && jq -e 'type == "object"' "$state_file" >/dev/null 2>&1 || return 0
  local archive_file="specs/archive/state.json"
  local arch_arg="/dev/null"
  if [ -f "$archive_file" ] && jq -e 'type == "object"' "$archive_file" >/dev/null 2>&1; then
    arch_arg="$archive_file"
  fi

  local id
  for id in "${SS_CUT_IDS[@]}"; do
    [ -n "$id" ] || continue
    local m_title
    m_title="$(jq -r --arg id "$id" '(.roadmap_milestones // [])[] | select((.id | tostring) == $id) | .title // ""' "$state_file" 2>/dev/null)"
    [ -n "$m_title" ] || continue

    local -a unfinished=()
    mapfile -d '' -t unfinished < <(jq -j --arg id "$id" --slurpfile arch "$arch_arg" '
      ($arch[0] // {}) as $a
      | ( [ ($a.archived_projects // [])[].project_number,
            ($a.completed_projects // [])[].project_number,
            ($a.abandoned_projects // [])[].project_number ] ) as $archived_ids
      | (.active_projects // []) as $ap
      | ( (.roadmap_milestones // []) | map(select((.id | tostring) == $id)) | .[0] ) as $m
      | ( [ ($m.batches // [])[] | (.task_ids // [])[] ] ) as $mids
      | ( reduce $mids[] as $mid ([]; if any(.[]; . == $mid) then . else . + [$mid] end) ) as $ordered
      | $ordered[] as $mid
      | if any($archived_ids[]?; . == $mid) then empty
        else ( $ap[] | select(.project_number == $mid)
             | select(((.status // "") | ascii_downcase) as $s | ["completed","abandoned","expanded"] | index($s) | not)
             | $mid )
        end
      | tostring
      | . + "\u0000"
    ' "$state_file" 2>/dev/null)

    if [ "${#unfinished[@]}" -gt 0 ]; then
      local joined
      joined="$(IFS=,; echo "${unfinished[*]}")"
      echo "unfinished_milestone=${id} members_not_terminal=${joined}"
    fi
  done
}

# ss_check_depends_on -- validates (d): every depends_on entry names a declared slice id, and
# the edge set has no cycle. Bounded DFS with a visited/in-progress marker; no persisted order,
# no component analysis. Refuses 26/27.
ss_check_depends_on() {
  local -a ids
  mapfile -d '' -t ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')

  local -A ss_state=()
  local id
  for id in "${ids[@]}"; do
    [ -n "$id" ] && ss_state["$id"]=0
  done

  ss_depends_on_dfs() {
    local node="$1"
    case "${ss_state[$node]:-0}" in
      1) ss_refuse 27 depends_on_cycle "a cycle exists in depends_on involving slice '${node}'" ;;
      2) return 0 ;;
    esac
    ss_state["$node"]=1
    local -a deps
    mapfile -d '' -t deps < <(printf '%s' "$SS_DOC" | jq -j --arg id "$node" '
      .slices[] | select(.id == $id) | (.depends_on // [])[] | . + "\u0000"')
    local dep
    for dep in "${deps[@]}"; do
      [ -n "$dep" ] || continue
      if [ -z "${ss_state[$dep]+x}" ]; then
        ss_refuse 26 depends_on_unknown "slice '${node}' depends_on unknown slice '${dep}'"
      fi
      ss_depends_on_dfs "$dep"
    done
    ss_state["$node"]=2
  }

  for id in "${ids[@]}"; do
    [ -n "$id" ] || continue
    if [ "${ss_state[$id]}" = 0 ]; then
      ss_depends_on_dfs "$id"
    fi
  done
}

# SS_GENERATED_HITS -- total count of diff paths excluded from some slice's lines= sum this
# invocation because they matched a declared generated_paths glob (655). Accumulated across every
# slice's own numstat scan in ss_check_bar below; safe to sum directly (no double-count risk)
# because ss_check_assignment_and_globs already proved each diff path belongs to at most one
# slice. Read by ss_print_generated_line's disclosure count.
SS_GENERATED_HITS=0
# ss_check_bar -- measures (e): whether every slice is at or under the bar. Refuses nothing: an
# over-bar slice is reported per-row via the printed "SLICE ..." line (over=yes), carrying any
# declared over_bar_reason ("single_file" | "generated_tree") through unchanged, and both check
# and build proceed past it. The proposal prompt is where an unannotated over-bar row is signed
# off, not here.
ss_check_bar() {
  local bar_lines bar_files
  bar_lines="$(printf '%s' "$SS_DOC" | jq -r '.bar.lines // 0')"
  bar_files="$(printf '%s' "$SS_DOC" | jq -r '.bar.files // 0')"

  # generated_globs -- document-level, 655's exclusion set. Read once, applied to every slice's
  # own lines= sum below; never affects files=, assignment, or not_landing.
  local -a generated_globs
  mapfile -d '' -t generated_globs < <(printf '%s' "$SS_DOC" | jq -j '
    (.generated_paths // [])[] | . + "\u0000"')

  # not_landing_globs -- document-level not_landing, consulted ONLY by the commit-cut
  # measurement branch below (never by the path-grain branch, whose pathspec-filtered numstat
  # never even sees a not_landing path): a commit-cut slice's whole-tree diff against its
  # parent DOES include every not-landing path unless explicitly excluded here, since there is
  # no per-slice pathspec filter to keep them out in the first place.
  local -a not_landing_globs
  mapfile -d '' -t not_landing_globs < <(printf '%s' "$SS_DOC" | jq -j '
    (.not_landing // [])[] | . + "\u0000"')

  local -a ids
  mapfile -d '' -t ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')

  local id
  for id in "${ids[@]}"; do
    [ -n "$id" ] || continue
    local files=0 lines=0 numstat reason over="no"
    reason="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '
      .slices[] | select(.id == $id) | (.over_bar_reason // "")')"

    if [ -n "${SS_CUT_PARENT[$id]+_}" ]; then
      # 880: a commit-cut slice's bar measurement is the cut commit against its own parent
      # (chained the same way the build primitive chains, per SS_CUT_PARENT), less the
      # not-landing set (both the document's own and the standing specs/** holdback) -- the
      # same subtraction the built tree itself performs, so the measurement matches what
      # actually lands. 655's generated_paths exclusion applies to the resulting lines= sum on
      # the same footing as the path-grain branch below.
      local cc parent
      cc="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .cut_commit // ""')"
      parent="${SS_CUT_PARENT[$id]}"
      numstat="$(git diff --numstat "$parent" "$cc" 2>/dev/null || true)"
      if [ -n "$numstat" ]; then
        local added removed path_field
        # shellcheck disable=SC2034 # removed (numstat's 2nd column) is read to position
        # path_field correctly but deliberately never consulted -- only added lines count here.
        while IFS=$'\t' read -r added removed path_field; do
          [ -n "$path_field" ] || continue
          local is_notland=0 nlg
          for nlg in "${not_landing_globs[@]}" "${SS_STANDING_NOT_LANDING[@]}"; do
            [ -n "$nlg" ] || continue
            if _ss_path_matches_glob "$path_field" "$nlg"; then
              is_notland=1
              break
            fi
          done
          [ "$is_notland" -eq 1 ] && continue
          files=$((files + 1))
          local is_generated=0 gg
          for gg in "${generated_globs[@]}"; do
            [ -n "$gg" ] || continue
            if _ss_path_matches_glob "$path_field" "$gg"; then
              is_generated=1
              SS_GENERATED_HITS=$((SS_GENERATED_HITS + 1))
              break
            fi
          done
          if [ "$is_generated" -eq 0 ] && [[ "$added" =~ ^[0-9]+$ ]]; then
            lines=$((lines + added))
          fi
        done <<<"$numstat"
      fi
    else
      local -a globs pathspecs
      mapfile -d '' -t globs < <(printf '%s' "$SS_DOC" | jq -j --arg id "$id" '
        .slices[] | select(.id == $id) | (.paths // [])[] | . + "\u0000"')
      pathspecs=()
      local g
      for g in "${globs[@]}"; do
        [ -n "$g" ] || continue
        pathspecs+=(":(glob)${g}")
      done

      if [ "${#pathspecs[@]}" -gt 0 ]; then
        numstat="$(git diff --numstat "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT" -- "${pathspecs[@]}" 2>/dev/null || true)"
        if [ -n "$numstat" ]; then
          files="$(printf '%s\n' "$numstat" | grep -c '.')"
          # 655: a path matching a declared generated_paths glob is excluded from this lines=
          # sum only -- files= above is already computed and stays the full count, matching the
          # decision record's "excluded from the line count and still listed" wording verbatim.
          lines=0
          local added removed path_field
          # shellcheck disable=SC2034 # removed (numstat's 2nd column) is read to position
          # path_field correctly but deliberately never consulted -- only added lines count here.
          while IFS=$'\t' read -r added removed path_field; do
            [ -n "$added" ] || continue
            local is_generated=0 gg
            for gg in "${generated_globs[@]}"; do
              [ -n "$gg" ] || continue
              if _ss_path_matches_glob "$path_field" "$gg"; then
                is_generated=1
                SS_GENERATED_HITS=$((SS_GENERATED_HITS + 1))
                break
              fi
            done
            if [ "$is_generated" -eq 0 ] && [[ "$added" =~ ^[0-9]+$ ]]; then
              lines=$((lines + added))
            fi
          done <<<"$numstat"
        fi
      fi
    fi

    if [ "$files" -gt "$bar_files" ] || [ "$lines" -gt "$bar_lines" ]; then
      over="yes"
    fi
    echo "SLICE ${id} files=${files} lines=${lines} bar_files=${bar_files} bar_lines=${bar_lines} over=${over} reason=${reason:--}"
  done
}

# ss_print_generated_line -- always-present disclosure of 655's generated_paths exclusion,
# mirroring ss_print_standing_line's "zeros shown as zeros" convention: a document declaring no
# generated_paths still prints an explicit "none declared" line (the pre-655 placeholder text,
# preserved verbatim for that case), never a blank one. Called from both ss_cmd_check and
# ss_cmd_build, after ss_check_bar has populated SS_GENERATED_HITS.
ss_print_generated_line() {
  local -a generated_globs
  mapfile -d '' -t generated_globs < <(printf '%s' "$SS_DOC" | jq -j '
    (.generated_paths // [])[] | . + "\u0000"')
  local declared=0 gg
  for gg in "${generated_globs[@]}"; do
    [ -n "$gg" ] && declared=$((declared + 1))
  done
  if [ "$declared" -eq 0 ]; then
    echo "not_landing_generated=none declared; every path counts toward the bar"
  else
    echo "not_landing_generated=${SS_GENERATED_HITS} paths excluded from the line count (declared: ${generated_globs[*]})"
  fi
}

# ss_cmd_check <document-path|-> -- the full validation entry point (a)-(e), plus the counts a
# proposal prompt needs. `build` routes through this same function rather than duplicating it.
ss_cmd_check() {
  ss_load_document "$1"
  ss_check_landing_mode
  ss_resolve_commits
  ss_check_ancestor
  ss_check_cut_commit_mode
  ss_check_no_unclaimed_deletions
  ss_check_assignment_and_globs
  ss_check_locked_slice_paths
  ss_check_depends_on
  echo "OK"
  echo "target=${SS_TARGET_COMMIT} work_ref=${SS_WORK_COMMIT}"
  echo "diff_total=${SS_DIFF_TOTAL}"
  echo "assigned=${SS_ASSIGNED} unassigned=${SS_UNASSIGNED} in_two_slices=${SS_TWO} not_landing=${SS_NOTLAND}"
  ss_print_degraded_notes
  ss_print_standing_line
  ss_print_unfinished_milestone_notes
  ss_check_bar
  ss_print_generated_line
}

# ss_slice_diff_entries <id> -- NUL-delimited "<status>\0<path>\0..." pairs: this slice's own
# subset of the target->work_ref difference (git diff --name-status over the slice's own
# glob pathspecs, plus its own old_path_claims literal paths -- see below). Caller reads two
# NUL-delimited tokens at a time.
#
# old_path_claims entries are appended as `:(literal)` pathspecs, never `:(glob)`: they are
# declared non-glob literal old paths (the slices schema's old_path_claims key), and under
# `--no-renames` a claimed OLD path that no longer exists at the work commit surfaces as its own
# `D` record for exactly the same reason the paragraph below explains for an ordinary deletion --
# this is what lets ss_overlay_slice_tree force-remove the stale blob for a rename whose old and
# new names share no common substring, without widening this slice's own `paths` glob.
#
# `--no-renames` is load-bearing, not incidental: rename detection is git's own default
# (diff.renames, on since git 2.9), and a detected rename emits a THREE-token record
# (`R###`\0old\0new) into a stream this function's one consumer, ss_overlay_slice_tree, reads
# two tokens at a time. Without the flag a single rename desynchronizes every subsequent record
# for that slice -- and the rename record itself silently no-ops, because `R###` is not `D`, so
# the overlay's else branch runs `git ls-tree` against the OLD path, which does not exist at the
# work commit: the old path is never removed and the new path is never added. Suppressing
# detection instead decomposes each rename into the ordinary `D` old / `A` new pair this
# function's own documented two-token contract above already describes, which is exactly what
# the overlay wants to apply. Do NOT reuse this enumeration for a caller that needs rename
# identity -- ss_check_no_unclaimed_deletions deliberately runs its own `--find-renames`
# invocation for that reason.
ss_slice_diff_entries() {
  local id="$1"
  local -a globs old_claims pathspecs
  mapfile -d '' -t globs < <(printf '%s' "$SS_DOC" | jq -j --arg id "$id" '
    .slices[] | select(.id == $id) | (.paths // [])[] | . + "\u0000"')
  # old_path_claims -- this slice's own literal old-path claims, appended as `:(literal)`
  # pathspecs (never `:(glob)`) so the OLD half of a rename this slice claims actually reaches
  # the `--no-renames` diff below as a `D` line, letting ss_overlay_slice_tree's
  # `update-index --force-remove` arm drop the stale blob from the overlaid tree. Without this,
  # a slice declaring only the NEW name in `paths` would build a tree retaining both blobs.
  mapfile -d '' -t old_claims < <(printf '%s' "$SS_DOC" | jq -j --arg id "$id" '
    .slices[] | select(.id == $id) | (.old_path_claims // [])[] | . + "\u0000"')
  pathspecs=()
  local g
  for g in "${globs[@]}"; do
    [ -n "$g" ] || continue
    pathspecs+=(":(glob)${g}")
  done
  for g in "${old_claims[@]}"; do
    [ -n "$g" ] || continue
    pathspecs+=(":(literal)${g}")
  done
  [ "${#pathspecs[@]}" -gt 0 ] || return 0
  git diff --no-renames --name-status -z "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT" -- "${pathspecs[@]}" 2>/dev/null
}

# ss_overlay_slice_tree <id> <base-treeish> -- the overlay primitive, written fresh and
# self-contained (no `source` of, no extraction from, scripts/review-stack-prepare.sh): a
# private GIT_INDEX_FILE (a mktemp file removed immediately after write-tree), `read-tree` of
# the base tree, then per this slice's own difference path either `update-index --cacheinfo`
# with that path's mode and object id at the work ref, or `update-index --force-remove` for a
# path the work ref deletes. Echoes the resulting tree object id. Touches no real repo state:
# HEAD, the shared index, and the working tree are untouched by every command here.
ss_overlay_slice_tree() {
  local id="$1" base_treeish="$2"
  local idx
  idx="$(mktemp)"
  GIT_INDEX_FILE="$idx" git read-tree "$base_treeish" >/dev/null
  local status path
  while IFS= read -r -d '' status && IFS= read -r -d '' path; do
    [ -n "$path" ] || continue
    if [ "$status" = "D" ]; then
      GIT_INDEX_FILE="$idx" git update-index --force-remove -- "$path" >/dev/null
    else
      local line mode oid
      line="$(git ls-tree "$SS_WORK_COMMIT" -- "$path")"
      mode="$(printf '%s' "$line" | awk '{print $1}')"
      oid="$(printf '%s' "$line" | awk '{print $3}')"
      if [ -n "$mode" ] && [ -n "$oid" ]; then
        GIT_INDEX_FILE="$idx" git update-index --add --cacheinfo "${mode},${oid},${path}" >/dev/null
      fi
    fi
  done < <(ss_slice_diff_entries "$id")
  local tree
  tree="$(GIT_INDEX_FILE="$idx" git write-tree)"
  rm -f "$idx"
  printf '%s' "$tree"
}

# ss_cut_commit_tree <id> <cut-commit> -- 880's commit-cut tree primitive, a strict
# simplification of ss_overlay_slice_tree above: a private GIT_INDEX_FILE, one `read-tree` of
# the named commit (the WHOLE tree arrives from this one read -- no per-path add/replace branch
# is needed, unlike the overlay primitive, because a commit-cut slice's content IS the named
# commit's own tree), then `update-index --force-remove` for every tracked path matching this
# document's own `not_landing` globs or the standing SS_STANDING_NOT_LANDING set, then
# `write-tree`. Touches no real repo state: HEAD, the shared index, and the working tree stay
# untouched, exactly as for every other command in this script. The caller passes the chained
# build parent separately (never this function) -- `cut-commit` here is only the tree SOURCE,
# not the resulting commit's parent.
ss_cut_commit_tree() {
  local id="$1" cut_commit="$2"
  local idx
  idx="$(mktemp)"
  GIT_INDEX_FILE="$idx" git read-tree "$cut_commit" >/dev/null

  local -a not_landing_globs
  mapfile -d '' -t not_landing_globs < <(printf '%s' "$SS_DOC" | jq -j '
    (.not_landing // [])[] | . + "\u0000"')

  local -a tracked
  mapfile -d '' -t tracked < <(GIT_INDEX_FILE="$idx" git ls-files -z)

  local path
  for path in "${tracked[@]}"; do
    [ -n "$path" ] || continue
    local hit=0 g
    for g in "${not_landing_globs[@]}" "${SS_STANDING_NOT_LANDING[@]}"; do
      [ -n "$g" ] || continue
      if _ss_path_matches_glob "$path" "$g"; then
        hit=1
        break
      fi
    done
    if [ "$hit" -eq 1 ]; then
      GIT_INDEX_FILE="$idx" git update-index --force-remove -- "$path" >/dev/null
    fi
  done

  local tree
  tree="$(GIT_INDEX_FILE="$idx" git write-tree)"
  rm -f "$idx"
  printf '%s' "$tree"
}

# ss_write_pr_body_if_absent <series-id> <slice-id> <title> -- writes the pull-request body
# beside the series document at specs/.orchestration/slices/<series-id>/<slice-id>.md, only if
# the file is absent. An existing body is left untouched (it is editable until the request is
# opened) -- that write-once guard is unchanged by anything below.
#
# The body is assembled mechanically (jq reads plus printf; no agent dispatch, no model call, no
# summarization) from the roadmap milestone the slice id names in specs/state.json: the
# milestone's own title, aim, and gate; one entry per member task's own title (title, not
# description -- description is long unfiltered prose that is not safe to quote into a
# deliverable read outside specs/**); and the repository's declared closing-gate command. The
# slice id and series id collapse to a single trailing provenance line rather than being the
# body's only content. $title is read only on the degrade path below; the derived body never
# uses it, since the milestone carries its own richer title.
#
# Degrades to the original three-line stub, byte-identical, when no milestone resolves for this
# slice id: a missing/unparseable specs/state.json, no roadmap_milestones entry matching the id,
# or a matched milestone with no resolvable members. This keeps a legacy letter-id series (and
# the suite's own base fixture, whose ids can never match a milestone) working unchanged.
ss_write_pr_body_if_absent() {
  local series_id="$1" id="$2" title="$3"
  local dir="specs/.orchestration/slices/${series_id}"
  local path="${dir}/${id}.md"
  [ -f "$path" ] && return 0
  mkdir -p "$dir"

  local state_file="specs/state.json"
  local archive_file="specs/archive/state.json"
  local m_title="" m_aim="" m_gate=""

  if [ -f "$state_file" ] && jq -e 'type == "object"' "$state_file" >/dev/null 2>&1; then
    # The un-headed twin of milestone_maturity_candidate's milestone-by-id lookup in
    # lib/milestone-maturity-lib.sh -- inlined rather than sourced because sourcing that library
    # would trip this suite's own static source assertion (Decision D7, same precedent as
    # ss_cmd_next's own inlined milestone read above).
    m_title="$(jq -r --arg id "$id" '(.roadmap_milestones // [])[] | select((.id | tostring) == $id) | .title // ""' "$state_file" 2>/dev/null)"
  fi

  local -a member_titles=()
  if [ -n "$m_title" ]; then
    m_aim="$(jq -r --arg id "$id" '(.roadmap_milestones // [])[] | select((.id | tostring) == $id) | .aim // ""' "$state_file" 2>/dev/null)"
    m_gate="$(jq -r --arg id "$id" '(.roadmap_milestones // [])[] | select((.id | tostring) == $id) | .gate // ""' "$state_file" 2>/dev/null)"

    local arch_arg="/dev/null"
    if [ -f "$archive_file" ] && jq -e 'type == "object"' "$archive_file" >/dev/null 2>&1; then
      arch_arg="$archive_file"
    fi

    # Member titles, in the milestone's own declared batches[].task_ids order, de-duplicated
    # without re-sorting -- unlike milestone_maturity_member_file_scope's `unique | sort`, member
    # order here is the milestone's declared order, not an alphabetized union. Each id is
    # resolved from active_projects first and the flattened archive second, mirroring
    # milestone_maturity_member_file_scope's own two-source shape with .title in place of
    # .file_scope[]; an id resolving to nothing is skipped rather than rendered as a bare number.
    mapfile -d '' -t member_titles < <(jq -j --arg id "$id" --slurpfile arch "$arch_arg" '
      ($arch[0] // {}) as $a
      | [ ($a.archived_projects // [])[], ($a.completed_projects // [])[], ($a.abandoned_projects // [])[] ] as $archived
      | (.active_projects // []) as $ap
      | ( (.roadmap_milestones // []) | map(select((.id | tostring) == $id)) | .[0] ) as $m
      | ( [ ($m.batches // [])[] | (.task_ids // [])[] ] ) as $mids
      | ( reduce $mids[] as $mid ([]; if any(.[]; . == $mid) then . else . + [$mid] end) ) as $ordered
      | $ordered[] as $mid
      | first( ($ap[] | select(.project_number == $mid) | .title),
               ($archived[] | select(.project_number == $mid) | .title) )
      | . + "\u0000"
    ' "$state_file" 2>/dev/null)
  fi

  if [ -z "$m_title" ] || [ "${#member_titles[@]}" -eq 0 ]; then
    printf '# %s\n\nSlice: %s\nSeries: %s\n' "$title" "$id" "$series_id" >"$path"
    return 0
  fi

  # D4: the repository's declared closing-gate command, read the same way
  # verification_scope_closing_gate (lib/verification-scope-lib.sh) reads it -- inlined for the
  # same static-source-assertion reason as the lookups above -- falling back to that function's
  # own documented default when the declaration is absent, empty, or not a string.
  local ext_file=".claude-extensions.json"
  local gate_cmd=""
  if [ -f "$ext_file" ]; then
    gate_cmd="$(jq -r 'if (.verification_scope.closing_gate | type) == "string" then .verification_scope.closing_gate else "" end' "$ext_file" 2>/dev/null)"
  fi
  [ -n "$gate_cmd" ] || gate_cmd="bash .claude/scripts/verify-deploy.sh"

  local -a lines=(
    "# ${m_title}"
    ""
    "${m_aim}"
    ""
    "**Gate this request claims to satisfy**: ${m_gate}"
    ""
    "## What this request carries"
    ""
  )
  local mt
  for mt in "${member_titles[@]}"; do
    lines+=("- ${mt}")
  done
  lines+=(
    ""
    "## How to check it"
    ""
    "\`${gate_cmd}\` is what this repository's own close asserts over the merged result."
    "No per-slice check ran: this request's commit was not built or tested in isolation."
    ""
    "---"
    "Slice ${id} of series ${series_id}"
  )
  printf '%s\n' "${lines[@]}" >"$path"
}

# ss_resolve_unmerged_base <id> <commit-map-name> <dep...> -- resolves the base among a
# non-empty set of unmerged dependency ids declared by slice <id>. Each dependency's commit is
# looked up first in the associative array named by <commit-map-name> (a live map the caller
# has been building this invocation, e.g. `build`'s own `commit_for`; pass "-" when the caller
# has no such map, e.g. `status`, which never builds anything), falling back to the document's
# own recorded `.commit` field for any id not found there -- the same two-step lookup the
# single-dependency arm already used. Exactly one candidate short-circuits to `resolved` without
# any ancestor test. Two or more candidates are tested with `git merge-base --is-ancestor`: the
# one candidate whose commit has every other candidate's commit as an ancestor is the resolved
# base (the first such candidate in <dep...> order wins a tie where two candidates share a
# commit); no such candidate is a genuine diamond, reported as `ambiguous`. Performs no write
# and no forge call -- pure resolution over commits already known.
#
# Echoes exactly one line, three space-separated fields (an echoed commit is a hex string and an
# echoed id/id-list is never space-containing, so a plain `read` on the result is safe):
#   resolved <commit> <owning-dependency-id>
#   waiting  -        <first-unresolvable-dependency-id>
#   ambiguous -       <candidate-ids, comma-joined, in <dep...> order>
ss_resolve_unmerged_base() {
  local id="$1" map_name="$2"
  shift 2
  local -a deps=("$@")
  local -a candidate_ids=() candidate_commits=()
  local d c
  for d in "${deps[@]}"; do
    c=""
    if [ "$map_name" != "-" ]; then
      local -n _ss_commit_map="$map_name"
      c="${_ss_commit_map[$d]:-}"
      unset -n _ss_commit_map
    fi
    if [ -z "$c" ]; then
      c="$(printf '%s' "$SS_DOC" | jq -r --arg id "$d" '.slices[] | select(.id == $id) | .commit // ""')"
    fi
    if [ -z "$c" ]; then
      echo "waiting - ${d}"
      return 0
    fi
    candidate_ids+=("$d")
    candidate_commits+=("$c")
  done

  if [ "${#candidate_ids[@]}" -eq 1 ]; then
    echo "resolved ${candidate_commits[0]} ${candidate_ids[0]}"
    return 0
  fi

  local i j is_tip tip_idx=-1
  for ((i = 0; i < ${#candidate_ids[@]}; i++)); do
    is_tip=1
    for ((j = 0; j < ${#candidate_ids[@]}; j++)); do
      [ "$i" -eq "$j" ] && continue
      if ! git merge-base --is-ancestor "${candidate_commits[$j]}" "${candidate_commits[$i]}" 2>/dev/null; then
        is_tip=0
        break
      fi
    done
    if [ "$is_tip" -eq 1 ]; then
      tip_idx="$i"
      break
    fi
  done

  if [ "$tip_idx" -ge 0 ]; then
    echo "resolved ${candidate_commits[$tip_idx]} ${candidate_ids[$tip_idx]}"
  else
    local joined
    joined="$(
      IFS=,
      echo "${candidate_ids[*]}"
    )"
    echo "ambiguous - ${joined}"
  fi
}

# ss_cmd_build <document-path|-> [only-id] -- turns an approved series document into one commit
# per buildable slice and moves each slice's ref by compare-and-swap. Refuses whatever `check`
# refuses by calling the exact same validation functions `check` uses, never a duplicated
# reimplementation. Processes slices in document order; "re-derive, never rebase" means every
# non-merged slice is freshly overlaid every invocation, with no three-way merge anywhere.
#
# With a non-empty [only-id] (the `--only <id>` selector), materializes exactly that one slice:
# every other slice is skipped by one early `continue` inside the loop below, so parent
# resolution, the overlay, compare-and-swap, the per-slice jq document update, and
# ss_write_pr_body_if_absent are all untouched for them -- their recorded fields stay
# byte-identical. An [only-id] not declared in the document is a named refusal (31,
# only_slice_unknown) before the loop runs, writing nothing (D3).
#
# TEST HOOK (used only by the suite): if SS_TEST_PRE_SWAP_HOOK names an executable, it is run
# with the ref name as its one argument immediately after the compare-and-swap "old" value is
# captured and immediately before the swap is attempted -- the seam a synchronous test needs to
# simulate a ref moved concurrently between read and write. Unset in ordinary use.
ss_cmd_build() {
  local input_path="$1"
  local only_id="${2:-}"
  ss_load_document "$input_path"
  ss_check_landing_mode
  ss_resolve_commits
  ss_check_ancestor
  ss_check_cut_commit_mode
  ss_check_no_unclaimed_deletions
  ss_check_assignment_and_globs
  ss_check_locked_slice_paths
  ss_print_degraded_notes
  ss_print_standing_line
  ss_print_unfinished_milestone_notes
  ss_check_depends_on
  ss_check_bar
  ss_print_generated_line

  local series_id
  series_id="$(printf '%s' "$SS_DOC" | jq -r '.series_id')"

  local landing_mode
  landing_mode="$(printf '%s' "$SS_DOC" | jq -r '.landing_mode // "pr"')"

  if [ -n "$only_id" ]; then
    if ! printf '%s' "$SS_DOC" | jq -e --arg id "$only_id" '.slices[] | select(.id == $id)' >/dev/null 2>&1; then
      ss_refuse 31 only_slice_unknown "--only '${only_id}' is not declared in the given document"
    fi
  fi

  SS_OUT_DOC="$SS_DOC"

  local -a ids
  mapfile -d '' -t ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')

  local -A commit_for=()

  local id
  for id in "${ids[@]}"; do
    [ -n "$id" ] || continue
    if [ -n "$only_id" ] && [ "$id" != "$only_id" ]; then
      continue
    fi
    local state
    state="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .state // ""')"
    if [ "$state" = "merged" ]; then
      echo "SLICE ${id} already merged; skipped"
      continue
    fi

    local parent="" base_slice="" tree=""
    if [ -n "${SS_CUT_PARENT[$id]+_}" ]; then
      # 880: a commit-cut slice's BUILD-TIME chaining is positional among the document's own
      # cut_commit-bearing ids (SS_CUT_IDS, set by ss_check_cut_commit_mode), never
      # depends_on-driven -- a commit-cut slice typically declares no depends_on at all. The
      # predecessor is the immediately-prior id in SS_CUT_IDS; this slice's commit-tree parent
      # is that predecessor's own BUILT commit (chained, matching "slice 2's parent is slice
      # 1's own built commit and not the series target"), not SS_CUT_PARENT itself -- that map
      # (built by ss_check_cut_commit_mode) holds the predecessor's CUT_COMMIT sha, which is
      # only what the ancestry/ordering refusals and ss_check_bar's measurement need, never the
      # actual build parent.
      local cut_predecessor="" cid
      for cid in "${SS_CUT_IDS[@]}"; do
        [ "$cid" = "$id" ] && break
        cut_predecessor="$cid"
      done
      if [ -z "$cut_predecessor" ]; then
        parent="$SS_TARGET_COMMIT"
      else
        local pred_commit="${commit_for[$cut_predecessor]:-}"
        if [ -z "$pred_commit" ]; then
          pred_commit="$(printf '%s' "$SS_DOC" | jq -r --arg id "$cut_predecessor" '.slices[] | select(.id == $id) | .commit // ""')"
        fi
        if [ -z "$pred_commit" ]; then
          echo "SLICE ${id} waiting unmerged_depends_on=${cut_predecessor}"
          continue
        fi
        parent="$pred_commit"
        base_slice="$cut_predecessor"
      fi
      local cc
      cc="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .cut_commit // ""')"
      tree="$(ss_cut_commit_tree "$id" "$cc")"
    else
      local -a deps
      mapfile -d '' -t deps < <(printf '%s' "$SS_DOC" | jq -j --arg id "$id" '
        .slices[] | select(.id == $id) | (.depends_on // [])[] | . + "\u0000"')

      local -a unmerged_deps=()
      local d dstate
      for d in "${deps[@]}"; do
        [ -n "$d" ] || continue
        dstate="$(printf '%s' "$SS_DOC" | jq -r --arg id "$d" '.slices[] | select(.id == $id) | .state // ""')"
        [ "$dstate" = "merged" ] || unmerged_deps+=("$d")
      done

      # Squash-mode no-stack gate (910): a squash-mode series lands each slice directly on the
      # target, so a dependency that has not landed yet must never be resolved as a stacked
      # base -- that would build this slice on top of an unmerged ref instead of on the target
      # itself. Report the same `waiting` output `ss_resolve_unmerged_base` would have reported
      # for an unresolvable dependency, and skip this slice entirely, never calling
      # ss_resolve_unmerged_base. The `pr` path below is byte-unchanged.
      if [ "$landing_mode" = "squash" ] && [ "${#unmerged_deps[@]}" -gt 0 ]; then
        echo "SLICE ${id} waiting unmerged_depends_on=${unmerged_deps[0]}"
        continue
      fi

      if [ "${#unmerged_deps[@]}" -gt 0 ]; then
        local resolution outcome rcommit rowner
        resolution="$(ss_resolve_unmerged_base "$id" commit_for "${unmerged_deps[@]}")"
        read -r outcome rcommit rowner <<<"$resolution"
        case "$outcome" in
        waiting)
          echo "SLICE ${id} waiting unmerged_depends_on=${rowner}"
          continue
          ;;
        ambiguous)
          echo "SLICE ${id} blocked ambiguous_base=${rowner}"
          continue
          ;;
        *)
          parent="$rcommit"
          base_slice="$rowner"
          ;;
        esac
      else
        parent="$SS_TARGET_COMMIT"
      fi
      tree="$(ss_overlay_slice_tree "$id" "$parent")"
    fi

    local title
    title="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .title // ""')"
    local new_commit
    new_commit="$(printf '%s\n' "$title" | git commit-tree "$tree" -p "$parent")"

    local ref="refs/heads/slice/${series_id}/${id}"
    local old
    old="$(git rev-parse -q --verify "$ref" 2>/dev/null || true)"
    if [ -z "$old" ]; then
      old="$(printf '0%.0s' $(seq 1 "${#SS_TARGET_COMMIT}"))"
    fi

    if [ -n "${SS_TEST_PRE_SWAP_HOOK:-}" ] && [ -x "${SS_TEST_PRE_SWAP_HOOK}" ]; then
      "${SS_TEST_PRE_SWAP_HOOK}" "$ref" || true
    fi

    local caserr
    caserr="$(mktemp)"
    if ! git update-ref "$ref" "$new_commit" "$old" 2>"$caserr"; then
      local errmsg
      errmsg="$(cat "$caserr" 2>/dev/null)"
      rm -f "$caserr"
      ss_refuse 30 ref_compare_and_swap_conflict "ref '${ref}' moved concurrently since it was read: ${errmsg}"
    fi
    rm -f "$caserr"

    # shellcheck disable=SC2034 # read via ss_resolve_unmerged_base's nameref indirection, not directly
    commit_for["$id"]="$new_commit"

    local new_state="$state"
    [ "$new_state" = "proposed" ] && new_state="built"

    SS_OUT_DOC="$(printf '%s' "$SS_OUT_DOC" | jq --arg id "$id" --arg commit "$new_commit" \
      --arg base "$parent" --arg base_slice "$base_slice" --arg ref "$ref" --arg state "$new_state" '
      .slices |= map(if .id == $id then
        .commit = $commit | .base_commit = $base | .base_slice = $base_slice | .ref = $ref | .state = $state
      else . end)')"

    # 866: if this id was admitted by the narrow re-cut-in-place allowance
    # (ss_check_locked_slice_paths populated SS_SUPERSESSION_ADDED for it), record the
    # supersession now, while both the pre-repair commit (this slice's own `.commit` as SS_DOC
    # still had it, before the jq update two lines above) and the post-repair commit
    # ($new_commit) are in hand. Overwrites any prior `supersession` -- only the most recent
    # repair is named.
    if [ -n "${SS_SUPERSESSION_ADDED[$id]:-}" ]; then
      local prior_commit
      prior_commit="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .commit // ""')"
      SS_OUT_DOC="$(printf '%s' "$SS_OUT_DOC" | jq --arg id "$id" --arg prior "$prior_commit" \
        --argjson added "${SS_SUPERSESSION_ADDED[$id]}" '
        .slices |= map(if .id == $id then
          .supersession = {
            prior_commit: $prior,
            paths_added: $added,
            reason: "re-cut in place: pushed/open slice gained a declared deletion"
          }
        else . end)')"
      echo "SLICE ${id} supersession recorded prior_commit=${prior_commit} paths_added=${SS_SUPERSESSION_ADDED[$id]}"
    fi

    ss_write_pr_body_if_absent "$series_id" "$id" "$title"

    echo "SLICE ${id} built commit=${new_commit} ref=${ref} base_commit=${parent} base_slice=${base_slice:--}"
  done

  if [ "$input_path" != "-" ]; then
    printf '%s\n' "$SS_OUT_DOC" >"$input_path"
  else
    echo "document_not_persisted=stdin candidate document has no durable path; updated document follows"
    printf '%s\n' "$SS_OUT_DOC"
  fi
}

# ss_slice_content_matches_target <id> <slice-commit> -- the content-based merged test: true
# (exit 0) when this slice's own declared paths are byte-identical at the slice's own built
# commit and at the target's current tip. A content test, never a commit-ancestry test, so a
# squash merge (no shared history, identical resulting content) is recognised.
ss_slice_content_matches_target() {
  local id="$1" slice_commit="$2"
  local -a globs pathspecs
  mapfile -d '' -t globs < <(printf '%s' "$SS_DOC" | jq -j --arg id "$id" '
    .slices[] | select(.id == $id) | (.paths // [])[] | . + "\u0000"')
  pathspecs=()
  local g
  for g in "${globs[@]}"; do
    [ -n "$g" ] || continue
    pathspecs+=(":(glob)${g}")
  done
  [ "${#pathspecs[@]}" -gt 0 ] || return 1
  local diff_out
  diff_out="$(git diff --name-only "$slice_commit" "$SS_TARGET_COMMIT" -- "${pathspecs[@]}" 2>/dev/null)"
  [ -z "$diff_out" ]
}

# ss_slice_content_matches_work_ref <id> <slice-commit> -- the own-path drift test: true (exit
# 0) when this slice's own declared paths are byte-identical at the slice's own built commit and
# at the current WORK REF (never the target -- that is ss_slice_content_matches_target's job).
# Structurally identical to that function, differing only in which commit it diffs against;
# false means the slice's own declared paths have drifted on the work ref since it was built.
ss_slice_content_matches_work_ref() {
  local id="$1" slice_commit="$2"
  local -a globs pathspecs
  mapfile -d '' -t globs < <(printf '%s' "$SS_DOC" | jq -j --arg id "$id" '
    .slices[] | select(.id == $id) | (.paths // [])[] | . + "\u0000"')
  pathspecs=()
  local g
  for g in "${globs[@]}"; do
    [ -n "$g" ] || continue
    pathspecs+=(":(glob)${g}")
  done
  [ "${#pathspecs[@]}" -gt 0 ] || return 1
  local diff_out
  diff_out="$(git diff --name-only "$slice_commit" "$SS_WORK_COMMIT" -- "${pathspecs[@]}" 2>/dev/null)"
  [ -z "$diff_out" ]
}

# ss_cmd_status <document-path|-> -- per slice: the local ref and the remote tracking ref
# against the recorded commit, plus the content-based merged test. Purely a report: never
# writes to the document, never refuses on a condition `build`/`check` would refuse on (e.g.
# target not an ancestor of work_ref), since the whole point of `status` is to inform the
# caller about current reality -- including a reality `commands/slice.md`'s continue step must
# react to -- without blocking on it. No push, no merge, ever performed here.
ss_cmd_status() {
  ss_load_document "$1"
  ss_resolve_commits

  local series_id remote
  series_id="$(printf '%s' "$SS_DOC" | jq -r '.series_id')"
  remote="$(printf '%s' "$SS_DOC" | jq -r '.target.remote // empty')"

  local -a ids
  mapfile -d '' -t ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')

  local id
  for id in "${ids[@]}"; do
    [ -n "$id" ] || continue
    local state ref rec_commit rec_base open_deferred open_deferred_at
    state="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .state // ""')"
    ref="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .ref // ""')"
    [ -n "$ref" ] || ref="refs/heads/slice/${series_id}/${id}"
    rec_commit="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .commit // ""')"
    rec_base="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .base_commit // ""')"
    open_deferred="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | (.open_deferred // false)')"
    open_deferred_at="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | (.open_deferred_at // "")')"

    local local_ref_state="absent" local_commit="" local_match="n/a"
    local_commit="$(git rev-parse -q --verify "$ref" 2>/dev/null || true)"
    if [ -n "$local_commit" ]; then
      local_ref_state="exists"
      if [ -n "$rec_commit" ]; then
        if [ "$local_commit" = "$rec_commit" ]; then
          local_match="yes"
        else
          local_match="no"
        fi
      fi
    fi

    local remote_ref_state="no_remote" remote_commit="" remote_match="n/a"
    if [ -n "$remote" ]; then
      remote_ref_state="absent"
      remote_commit="$(git rev-parse -q --verify "refs/remotes/${remote}/slice/${series_id}/${id}" 2>/dev/null || true)"
      if [ -n "$remote_commit" ]; then
        remote_ref_state="exists"
        if [ -n "$rec_commit" ]; then
          if [ "$remote_commit" = "$rec_commit" ]; then
            remote_match="yes"
          else
            remote_match="no"
          fi
        fi
      fi
    fi

    local merged="no"
    if [ -n "$local_commit" ] && ss_slice_content_matches_target "$id" "$local_commit"; then
      merged="yes"
    fi

    # Base resolution: shared with `build` via Phase 1's ss_resolve_unmerged_base, passed "-"
    # (no live commit map here -- status never builds anything this invocation) so it falls
    # back to the document's own recorded .commit for every candidate, exactly as the old
    # single-dependency-only branch did. Computed regardless of `merged`, so base_state/
    # base_slice always carry a real value on the STATUS line (D5); only rebuild_due itself is
    # gated on `merged != yes` (D7), unchanged below.
    local -a deps
    mapfile -d '' -t deps < <(printf '%s' "$SS_DOC" | jq -j --arg id "$id" '
      .slices[] | select(.id == $id) | (.depends_on // [])[] | . + "\u0000"')
    local -a unmerged_deps=()
    local d dstate
    for d in "${deps[@]}"; do
      [ -n "$d" ] || continue
      dstate="$(printf '%s' "$SS_DOC" | jq -r --arg id "$d" '.slices[] | select(.id == $id) | .state // ""')"
      [ "$dstate" = "merged" ] || unmerged_deps+=("$d")
    done

    local current_base="" base_state="resolved" base_slice="-"
    if [ "${#unmerged_deps[@]}" -eq 0 ]; then
      current_base="$SS_TARGET_COMMIT"
    else
      local resolution outcome rcommit rowner
      resolution="$(ss_resolve_unmerged_base "$id" - "${unmerged_deps[@]}")"
      read -r outcome rcommit rowner <<<"$resolution"
      case "$outcome" in
      waiting)
        base_state="waiting"
        ;;
      ambiguous)
        base_state="ambiguous"
        ;;
      *)
        current_base="$rcommit"
        base_slice="$rowner"
        ;;
      esac
    fi

    # Own-path drift (D2/D3/D7): a built slice whose own declared paths have changed on the
    # work ref since it was built, compared by content over the identical glob-to-pathspec
    # construction the builder itself uses -- never when merged (nothing left to re-derive) and
    # never when there is no local commit to diff from.
    local own_path_drift="no"
    if [ "$merged" != "yes" ] && [ -n "$local_commit" ] \
      && ! ss_slice_content_matches_work_ref "$id" "$local_commit"; then
      own_path_drift="yes"
    fi

    local rebuild_due="no"
    if [ "$merged" != "yes" ]; then
      if { [ -n "$current_base" ] && [ -n "$rec_base" ] && [ "$current_base" != "$rec_base" ]; } \
        || [ "$own_path_drift" = "yes" ]; then
        rebuild_due="yes"
      fi
    fi

    echo "STATUS ${id} state=${state} local_ref=${local_ref_state} local_commit=${local_commit:--} local_matches_recorded=${local_match} remote_ref=${remote_ref_state} remote_commit=${remote_commit:--} remote_matches_recorded=${remote_match} merged=${merged} rebuild_due=${rebuild_due} own_path_drift=${own_path_drift} base_slice=${base_slice} base_state=${base_state} open_deferred=${open_deferred} open_deferred_at=${open_deferred_at:--}"
  done
}

# ss_cmd_next <document-path|-> -- reports the single next uncovered slice, selected by
# specs/state.json's roadmap_milestones array order and nothing else (no ranking heuristic is
# computed anywhere in this function). Coverage is read from the given document's own
# slices[].state: "merged" means covered, nothing else does (D4) -- a stale request_url on an
# "open" slice is deliberately not treated as coverage. Performs no git resolution (D8: no
# ss_resolve_commits, no ss_check_ancestor, no ss_check_*) and writes nothing, exactly like
# ss_cmd_status's own read-only discipline.
# Series-order fallback: when no slice id anywhere in the document equals any open milestone
# id (a wholly content-keyed document), the milestone walk below would report declared=no for
# every milestone and never drive the document, so this falls back instead to the first
# non-merged slice in the document's own array order. A milestone-keyed or mixed document (at
# least one slice id matches an open milestone id) keeps the milestone-walk result below
# byte-identical to before this fallback existed.
ss_cmd_next() {
  ss_load_document "$1"

  local state_file="specs/state.json"
  [ -f "$state_file" ] || return 0

  # The un-head-ed twin of milestone_maturity_candidate in
  # lib/milestone-maturity-lib.sh -- that function is the single other place this status
  # literal ("closed") is also spelled. Inlined rather than sourced: sourcing that library
  # would trip this suite's own static source assertion (Decision D7).
  local -a milestone_ids
  mapfile -d '' -t milestone_ids < <(jq -j '
    (.roadmap_milestones // [])[] | select((.progress.status // "") != "closed") | (.id | tostring) + "\u0000"
  ' "$state_file" 2>/dev/null)

  # Document-level fallback guard, computed once here -- never per milestone, never inside
  # either loop below -- by comparing the full declared slice-id set against the full
  # milestone_ids set in a single jq call. An absent/empty roadmap_milestones (no open
  # milestone to compare against at all) is its own pre-existing D5 case -- "prints nothing,
  # exits 0" -- and must keep taking the milestone-walk branch below (which trivially iterates
  # zero times) rather than ever reaching the fallback.
  local mids_json
  mids_json="$(printf '%s\n' "${milestone_ids[@]}" | jq -R -s -c 'split("\n") | map(select(length > 0))')"
  local any_milestone_match="no"
  if [ "${#milestone_ids[@]}" -eq 0 ]; then
    any_milestone_match="yes"
  elif printf '%s' "$SS_DOC" | jq -e --argjson mids "$mids_json" '
    ([.slices[]?.id | tostring]) as $sids | any($mids[]; . as $m | $sids | index($m) != null)
  ' >/dev/null 2>&1; then
    any_milestone_match="yes"
  fi

  if [ "$any_milestone_match" = "yes" ]; then
    local mid
    for mid in "${milestone_ids[@]}"; do
      [ -n "$mid" ] || continue
      local declared slice_state
      if printf '%s' "$SS_DOC" | jq -e --arg id "$mid" '.slices[] | select(.id == $id)' >/dev/null 2>&1; then
        declared="yes"
        slice_state="$(printf '%s' "$SS_DOC" | jq -r --arg id "$mid" '.slices[] | select(.id == $id) | .state // ""')"
      else
        declared="no"
        slice_state=""
      fi
      if [ "$declared" = "yes" ] && [ "$slice_state" = "merged" ]; then
        continue
      fi
      echo "NEXT ${mid} declared=${declared} state=${slice_state:--}"
      return 0
    done
    return 0
  fi

  # Fallback path: iterate the document's own slices in array order and report the first one
  # that is not merged.
  local -a fallback_ids
  mapfile -d '' -t fallback_ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')

  local fid
  for fid in "${fallback_ids[@]}"; do
    [ -n "$fid" ] || continue
    local fallback_state
    fallback_state="$(printf '%s' "$SS_DOC" | jq -r --arg id "$fid" '.slices[] | select(.id == $id) | .state // ""')"
    if [ "$fallback_state" = "merged" ]; then
      continue
    fi
    echo "NEXT ${fid} declared=yes state=${fallback_state:--}"
    return 0
  done
  return 0
}

# ss_forge_request_reconciled <request_url> -- Decision D9's `abandon` escape: read-only
# reconciliation only, consulted ONLY from inside ss_cmd_abandon's pass-1
# `request_url` refusal branch below. Echoes "reconciled" when a live forge query unambiguously
# reports the request CLOSED or MERGED; echoes "unreconciled" -- fail CLOSED -- on every other
# outcome: the forge CLI is absent on PATH, the call exits non-zero, its output is empty or does
# not parse, or the reported state is anything else (including still open). Performs no forge
# write of any kind -- no `gh pr close`/`merge`/`edit`, no `glab mr close`/`merge`/`update`, no
# `git push` -- closing the request on the forge stays the operator's job, never this script's.
# A GitLab URL (matched by "*gitlab*", mirroring the forge dispatch already used elsewhere in
# this extension) queries `glab mr view`; every other URL queries `gh pr view`, matching the
# plan's own two named commands.
ss_forge_request_reconciled() {
  local url="$1"
  local out="" state=""
  case "$url" in
    *gitlab*)
      if ! command -v glab >/dev/null 2>&1; then
        echo "unreconciled"
        return 0
      fi
      out="$(glab mr view "$url" -F json 2>/dev/null)" || {
        echo "unreconciled"
        return 0
      }
      ;;
    *)
      if ! command -v gh >/dev/null 2>&1; then
        echo "unreconciled"
        return 0
      fi
      out="$(gh pr view "$url" --json state 2>/dev/null)" || {
        echo "unreconciled"
        return 0
      }
      ;;
  esac
  [ -n "$out" ] || {
    echo "unreconciled"
    return 0
  }
  state="$(printf '%s' "$out" | jq -r '.state // empty' 2>/dev/null)"
  case "${state^^}" in
    CLOSED | MERGED)
      echo "reconciled"
      ;;
    *)
      echo "unreconciled"
      ;;
  esac
}

# ss_cmd_abandon <document-path> -- deletes a discarded series: every local ref the document
# records, then the document itself, printing one line per removal. Two explicit passes over
# the same slice-id list, not one combined check-and-delete loop: pass 1 is read-only and
# refuses on the first slice carrying an open request (a resolvable remote ref, or a recorded
# request_url) UNLESS Decision D9's ss_forge_request_reconciled confirms a recorded request_url is
# already closed/merged on the forge, in which case pass 1 clears that slice and moves on; pass 2
# runs only if pass 1 completed clean, so a refusal never leaves an earlier slice's ref deleted
# out from under a request that is still open. `-` is rejected before anything is loaded -- there
# is no durable path to delete for a document that only ever existed on stdin. Closing an open
# request is the operator's job; this script only refuses, reconciles read-only, and names the
# offending slice -- it never writes to a forge.
ss_cmd_abandon() {
  local input_path="$1"
  [ "$input_path" != "-" ] || ss_refuse 32 abandon_stdin_unsupported "abandon requires a document path on disk, not stdin"

  ss_load_document "$input_path"

  local series_id remote
  series_id="$(printf '%s' "$SS_DOC" | jq -r '.series_id')"
  remote="$(printf '%s' "$SS_DOC" | jq -r '.target.remote // empty')"

  local -a ids
  mapfile -d '' -t ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')

  # Pass 1: read-only. Refuses on the first slice that is not purely local.
  local id
  for id in "${ids[@]}"; do
    [ -n "$id" ] || continue
    local request_url
    request_url="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .request_url // ""')"
    if [ -n "$request_url" ]; then
      if [ "$(ss_forge_request_reconciled "$request_url")" = "reconciled" ]; then
        echo "ABANDON ${id} reconciled request_url=${request_url} (forge reports closed/merged; proceeding)"
      else
        ss_refuse 33 abandon_open_request "slice '${id}' has a recorded request_url (${request_url}); close the request before abandoning"
      fi
    fi
    if [ -n "$remote" ] && git rev-parse -q --verify "refs/remotes/${remote}/slice/${series_id}/${id}" >/dev/null 2>&1; then
      ss_refuse 33 abandon_open_request "slice '${id}' has a remote ref refs/remotes/${remote}/slice/${series_id}/${id}; close the request before abandoning, or run 'git fetch --prune ${remote}' first if the request is already closed and this tracking ref is merely stale"
    fi
  done

  # Pass 2: every slice cleared pass 1 -- safe to delete.
  for id in "${ids[@]}"; do
    [ -n "$id" ] || continue
    local ref
    ref="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .ref // ""')"
    [ -n "$ref" ] || ref="refs/heads/slice/${series_id}/${id}"
    if git rev-parse -q --verify "$ref" >/dev/null 2>&1; then
      git update-ref -d "$ref"
      echo "ABANDON ${id} removed ref=${ref}"
    else
      echo "ABANDON ${id} no local ref to remove (${ref})"
    fi
  done

  rm -f "$input_path"
  echo "ABANDON document removed path=${input_path}"
}

# ss_cmd_defer <document-path> <id> [--clear] -- a jq read-modify-write over the named slice
# only, setting (or, under --clear, removing) open_deferred/open_deferred_at. Reads and writes
# no field but these two, touches no other slice, reads and writes no other document (never
# specs/state.json), and performs no git ref operation -- unlike every other subcommand in this
# script, it resolves no commit and runs no ancestry check. Does not accept `-` (34): the whole
# point of `defer` is a mutation a later invocation reads back, which a document that only ever
# existed on stdin cannot provide -- the same rationale ss_cmd_abandon already applies to itself.
ss_cmd_defer() {
  local input_path="$1" id="$2" clear_flag="${3:-}"
  [ "$input_path" != "-" ] || ss_refuse 34 defer_stdin_unsupported "defer requires a document path on disk, not stdin"

  ss_load_document "$input_path"

  if ! printf '%s' "$SS_DOC" | jq -e --arg id "$id" '.slices[] | select(.id == $id)' >/dev/null 2>&1; then
    ss_refuse 35 defer_slice_unknown "'${id}' is not declared in the given document"
  fi

  if [ "$clear_flag" = "--clear" ]; then
    SS_OUT_DOC="$(printf '%s' "$SS_DOC" | jq --arg id "$id" '
      .slices |= map(if .id == $id then del(.open_deferred, .open_deferred_at) else . end)')"
    printf '%s\n' "$SS_OUT_DOC" >"$input_path"
    echo "DEFER ${id} cleared"
  else
    local now
    now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    SS_OUT_DOC="$(printf '%s' "$SS_DOC" | jq --arg id "$id" --arg at "$now" '
      .slices |= map(if .id == $id then .open_deferred = true | .open_deferred_at = $at else . end)')"
    printf '%s\n' "$SS_OUT_DOC" >"$input_path"
    echo "DEFER ${id} open_deferred=true open_deferred_at=${now}"
  fi
}

# ss_cmd_reconcile -- brings the slice and milestone layers up to date BEFORE anything reads
# them; see this subcommand's own doc comment at the top of this file for the full contract.
# Takes no argument. Never calls ss_refuse: every malformed/unresolvable document is a silent
# degrade-and-skip, mirroring ss_cmd_status's own never-refuse-on-report philosophy, because the
# whole point of this subcommand is to run unconditionally on every invocation without ever
# being the reason `/slice` stops.
ss_cmd_reconcile() {
  local current_commit=""
  current_commit="$(git rev-parse HEAD 2>/dev/null || true)"

  local -a doc_files=()
  shopt -s nullglob
  doc_files=(specs/.orchestration/slices/*.json)
  shopt -u nullglob

  local -a report_lines=()
  local -a merged_ids=()

  local f
  for f in "${doc_files[@]}"; do
    [ -f "$f" ] || continue

    local raw=""
    raw="$(cat "$f" 2>/dev/null)" || continue
    if ! printf '%s' "$raw" | jq -e 'type == "object"' >/dev/null 2>&1; then
      continue
    fi
    local missing=""
    missing="$(printf '%s' "$raw" | jq -r '
      ["series_id","target","work_ref","slices"] - keys | .[]' 2>/dev/null)"
    [ -z "$missing" ] || continue

    SS_DOC="$raw"
    local target_commit="" work_commit=""
    target_commit="$(ss_resolve_target_commit)"
    [ -n "$target_commit" ] || continue
    work_commit="$(ss_resolve_work_ref_commit)"
    [ -n "$work_commit" ] || continue
    [ -n "$current_commit" ] && [ "$work_commit" = "$current_commit" ] || continue

    SS_TARGET_COMMIT="$target_commit"
    SS_WORK_COMMIT="$work_commit"

    local series_id=""
    series_id="$(printf '%s' "$SS_DOC" | jq -r '.series_id // ""')"

    local -a ids=()
    mapfile -d '' -t ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')

    local doc_changed=0
    local id
    for id in "${ids[@]}"; do
      [ -n "$id" ] || continue
      local state=""
      state="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .state // ""')"
      if [ "$state" != "merged" ]; then
        local ref="" local_commit=""
        ref="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .ref // ""')"
        [ -n "$ref" ] || ref="refs/heads/slice/${series_id}/${id}"
        local_commit="$(git rev-parse -q --verify "$ref" 2>/dev/null || true)"
        if [ -n "$local_commit" ] && ss_slice_content_matches_target "$id" "$local_commit"; then
          SS_DOC="$(printf '%s' "$SS_DOC" | jq --arg id "$id" '
            .slices |= map(if .id == $id then .state = "merged" else . end)')"
          state="merged"
          doc_changed=1
          report_lines+=("SLICE ${series_id} ${id} marked merged")
        fi
      fi
      [ "$state" = "merged" ] && merged_ids+=("$id")
    done

    [ "$doc_changed" -eq 1 ] && printf '%s\n' "$SS_DOC" >"$f"
  done

  # Milestone closing: only reached when at least one merged slice id exists to test, and only
  # when a state.json is present at all -- a repository with neither has nothing to close.
  local -a close_ids=()
  if [ "${#merged_ids[@]}" -gt 0 ] && [ -f "specs/state.json" ]; then
    # shellcheck source=lib/milestone-maturity-lib.sh disable=SC1091
    source "${SCRIPT_DIR}/lib/milestone-maturity-lib.sh"

    local archive_file="specs/archive/state.json"
    [ -f "$archive_file" ] || archive_file="/dev/null"

    local merged_ids_json=""
    merged_ids_json="$(printf '%s\n' "${merged_ids[@]}" | sort -u | jq -R -s -c 'split("\n") | map(select(length > 0))')"

    local candidates_json=""
    candidates_json="$(jq -c --argjson ids "$merged_ids_json" --slurpfile arch "$archive_file" "${MILESTONE_MATURITY_JQ_DEFS}"'
      def terminal: ["completed","abandoned","expanded"];
      ($arch[0] // {}) as $a
      | (.active_projects // []) as $ap
      | milestone_maturity_done_open($a; $ap; terminal) as $mm
      | [ (.roadmap_milestones // [])[]
          | select((.progress.status // "") != "closed")
          | select((.id | tostring) as $mid | $ids | index($mid) != null)
          | . as $m
          | ([($m.batches // [])[] | (.task_ids // [])[]] | unique) as $members
          | select(($members | length) > 0)
          | select(($members - $mm.done) | length == 0)
          | (.id | tostring)
        ]
    ' "specs/state.json" 2>/dev/null)"

    if [ -n "$candidates_json" ] && [ "$candidates_json" != "null" ]; then
      mapfile -t close_ids < <(printf '%s' "$candidates_json" | jq -r '.[]' 2>/dev/null)
    fi
  fi

  if [ "${#close_ids[@]}" -gt 0 ]; then
    local close_ids_json="" today="" session_id=""
    close_ids_json="$(printf '%s\n' "${close_ids[@]}" | jq -R -s -c 'split("\n") | map(select(length > 0))')"
    today="$(common_timestamp_date)"
    session_id="$(common_session_id)"
    if bash "${SCRIPT_DIR}/state-write.sh" \
      '(.roadmap_milestones[] | select((.id|tostring) as $i | $ids | index($i) != null)).progress.status = "closed"
       | (.roadmap_milestones[] | select((.id|tostring) as $i | $ids | index($i) != null)).review = {"state": "merged", "updated": $today}' \
      --session-id "$session_id" \
      --argjson ids "$close_ids_json" --arg today "$today" \
      --regen-todo >/dev/null 2>&1; then
      local mid
      for mid in "${close_ids[@]}"; do
        [ -n "$mid" ] || continue
        report_lines+=("MILESTONE ${mid} closed")
      done
    else
      echo "WARNING: slice-series.sh: reconcile: state-write.sh failed; milestone close(s) not persisted this invocation" >&2
    fi
  fi

  if [ "${#report_lines[@]}" -eq 0 ]; then
    echo "RECONCILE nothing stale"
  else
    local line
    for line in "${report_lines[@]}"; do
      echo "$line"
    done
  fi
}

# SS_LANDING_MODE_RECORD -- the per-repo landing-mode preference record, CWD-relative (the same
# posture ss_cmd_reconcile already reads/writes series documents from under
# specs/.orchestration/). Gitignored, machine-written, per-checkout; absent means "pr".
SS_LANDING_MODE_RECORD="specs/.orchestration/slice-landing-mode.json"

# ss_cmd_landing_mode <get|set> [mode] -- `get` reads SS_LANDING_MODE_RECORD and prints one
# line, `mode=<pr|squash> source=<last-used|default>`; it never refuses and never writes,
# degrading to `mode=pr source=default` when the record is absent, unreadable, not a JSON
# object, or holds an unrecognised `mode`. `set <pr|squash>` creates specs/.orchestration/ if
# absent and writes `{"mode": "<value>"}` with the same plain `printf '%s\n' ... >"$f"`
# convention ss_cmd_reconcile already uses for series documents; an unrecognised value refuses
# with the existing exit `2 usage_error`.
ss_cmd_landing_mode() {
  local action="$1"
  case "$action" in
  get)
    local mode="pr" source="default"
    if [ -f "$SS_LANDING_MODE_RECORD" ]; then
      local raw=""
      raw="$(cat "$SS_LANDING_MODE_RECORD" 2>/dev/null || true)"
      if printf '%s' "$raw" | jq -e 'type == "object"' >/dev/null 2>&1; then
        local recorded=""
        recorded="$(printf '%s' "$raw" | jq -r '.mode // empty' 2>/dev/null)"
        case "$recorded" in
        pr | squash)
          mode="$recorded"
          source="last-used"
          ;;
        esac
      fi
    fi
    echo "mode=${mode} source=${source}"
    ;;
  set)
    local value="${2:-}"
    case "$value" in
    pr | squash) ;;
    *)
      ss_refuse 2 usage_error "landing-mode set requires pr or squash; got: ${value}"
      ;;
    esac
    mkdir -p "$(dirname "$SS_LANDING_MODE_RECORD")"
    printf '%s\n' "{\"mode\": \"${value}\"}" >"$SS_LANDING_MODE_RECORD"
    ;;
  *)
    ss_refuse 2 usage_error "landing-mode requires get or set; got: ${action}"
    ;;
  esac
}

ss_main() {
  local sub="${1:-}"
  case "$sub" in
    check)
      shift
      [ "$#" -ge 1 ] || ss_usage
      ss_cmd_check "$1"
      ;;
    build)
      shift
      local only_id=""
      if [ "${1:-}" = "--only" ]; then
        shift
        [ "$#" -ge 1 ] || ss_usage
        only_id="$1"
        shift
      fi
      [ "$#" -ge 1 ] || ss_usage
      ss_cmd_build "$1" "$only_id"
      ;;
    status)
      shift
      [ "$#" -ge 1 ] || ss_usage
      ss_cmd_status "$1"
      ;;
    next)
      shift
      [ "$#" -ge 1 ] || ss_usage
      ss_cmd_next "$1"
      ;;
    defer)
      shift
      [ "$#" -ge 2 ] || ss_usage
      local defer_doc="$1" defer_id="$2"
      shift 2
      local defer_clear=""
      if [ "${1:-}" = "--clear" ]; then
        defer_clear="--clear"
        shift
      fi
      ss_cmd_defer "$defer_doc" "$defer_id" "$defer_clear"
      ;;
    abandon)
      shift
      [ "$#" -ge 1 ] || ss_usage
      ss_cmd_abandon "$1"
      ;;
    reconcile)
      ss_cmd_reconcile
      ;;
    landing-mode)
      shift
      [ "$#" -ge 1 ] || ss_usage
      local lm_action="$1"
      shift
      ss_cmd_landing_mode "$lm_action" "${1:-}"
      ;;
    "")
      ss_refuse 2 usage_error "no subcommand given; expected one of: check, build, status, next, defer, abandon, reconcile, landing-mode"
      ;;
    *)
      ss_refuse 2 usage_error "unknown subcommand '${sub}'; expected one of: check, build, status, next, defer, abandon, reconcile, landing-mode"
      ;;
  esac
}

ss_main "$@"

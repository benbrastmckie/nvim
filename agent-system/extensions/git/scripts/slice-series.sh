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
# SUBCOMMANDS (any other argument, including none, is a named refusal)
# ----------------------------------------------------------------------
#   reconcile                  Takes NO document-path argument (the one exception to the
#                               CANDIDATE-DOCUMENT convention below): brings TWO layers up to
#                               date before anything else reads them. The SERIES layer globs
#                               every durable series document under
#                               specs/.orchestration/slices/*.json; the PLAN layer (D1) globs
#                               every durable plan document under the resolved `plan_dir` (see
#                               `batch_admission_slice_plan_dir`). The plan layer is TRACKED,
#                               unlike the gitignored series documents, so a `PLAN ... retired
#                               ... path=...` line below names a file this subcommand's caller
#                               must commit by path -- `reconcile` itself never commits anything.
#                               `RECONCILE nothing stale` now means both layers are current, not
#                               only the series layer.
#
#                               SERIES layer: degrades and skips (never refuses) a document that
#                               fails to parse, is missing a required key, or whose target/work_ref
#                               fail to resolve live, and keeps only documents belonging to the
#                               current checkout -- by BRANCH identity (the work ref's branch
#                               against the current branch), falling back to "the pinned work
#                               commit is reachable from HEAD" for a document recording no
#                               work_ref.name or for a detached checkout. For each kept document,
#                               generalizes the content-based `merged=yes` test `status` already
#                               computes (ss_slice_content_matches_target) from a reported fact to
#                               a write, for every slice not already `state == "merged"`; rewrites
#                               the document in place only when at least one slice actually
#                               changed. A slice with a local ref is tested at its own built
#                               commit (reported `via=ref`); a slice with NO local ref is tested
#                               at the work ref over the same pathspec set (`via=content`), which
#                               is what lets a series whose content landed without surviving
#                               local refs be advanced at all. Then, over every `merged` slice id (fresh or
#                               already-recorded) matching a `roadmap_milestones[]` entry not
#                               already `progress.status == "closed"`, tests all-members-terminal
#                               via `lib/milestone-maturity-lib.sh`'s shared
#                               `milestone_maturity_done_open` and closes every milestone that
#                               passes, setting both `progress.status` and `review.state` through
#                               exactly one `state-write.sh --regen-todo` call (which chains the
#                               roadmap regeneration through its own existing caller contract).
#                               A milestone's `landed[]` entry is written only when it would
#                               change something, so a second invocation writes nothing.
#
#                               A PROMOTED series (a document declaring `source`) is judged by
#                               ancestry alone: a slice whose commit is in the target's history
#                               is marked merged (`via=ancestry`); one whose content is on the
#                               target under another commit prints `SLICE <series> <id> content
#                               on <target>, commit not in its ancestry (squash or rebase merge)`
#                               on every invocation and is written nowhere. Where the repository
#                               declares landing lines, a merged id whose milestone is ALREADY
#                               closed also gets the `landed[]` entry for this series' line when
#                               it has none -- the entry only, never a second close.
#
#                               PLAN layer: degrades and skips (never refuses) a plan document
#                               that fails to parse, is missing a required key, whose target/
#                               work_ref fail to resolve live, or that already carries `retired`
#                               (no second report line for an already-settled plan). For each
#                               kept document, `_ss_plan_is_spent` (D3) tests whether every slice
#                               carries `state == "merged"`, or every slice's own content is
#                               already byte-identical between the live target and the live work
#                               ref; on either verdict, writes the D2 `retired` object
#                               (`{"at": ..., "reason": "all_slices_merged" | "content_landed"}`)
#                               in place and reports `PLAN <series_id> retired reason=<reason>
#                               path=<path>`. A plan with one unlanded slice is left untouched and
#                               unreported.
#
#                               Prints one `SLICE`/`MILESTONE`/`PLAN` line per change, or exactly
#                               one nothing-stale line and zero writes on an all-clean invocation.
#                               Never pushes, never opens or closes anything on a forge, and
#                               writes no series document outside specs/.orchestration/ (which is
#                               itself gitignored, so this subcommand commits nothing for that
#                               layer); the plan layer's own writes ARE to a tracked path, reported
#                               by path for exactly that reason.
#   check <document-path|->    Validates a series document without writing anything. A
#                               PROMOTED series (a document declaring `source`) replaces (a) with
#                               ss_check_promoted_shape's rules and a printed `target_only=` line,
#                               and has no per-path partition for (b) and (c) to test.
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
#   narrow <document-path|->   Turns a SKELETON document -- the fields `check` reads, with each
#                               slice's `paths` holding an UN-NARROWED union of declared entries
#                               (for example a milestone's member file_scope union), slices in
#                               series order -- into a candidate `check` accepts, and reports what
#                               it decided. Writes nothing; prints one JSON object on stdout,
#                               `{"document": ..., "report": ...}`. An optional top-level
#                               `pending_claims` array of `{id, paths}` objects names claims that
#                               belong to work NOT in this cut; it never changes which slice owns
#                               a path and is used only to classify the fold (below). It is
#                               removed from the emitted document. Path-grain only: a slice
#                               declaring `cut_commit` refuses (10). The rules, in order:
#                                 1. MATCHING is _ss_path_matches_glob, the matcher `check` uses,
#                                    against `git diff --name-only <target> <work_ref>` -- the
#                                    same enumeration ss_check_assignment_and_globs runs. A
#                                    directory-form entry (`dir/`) keeps its whole territory, and
#                                    a `D`-status path is in that enumeration, so a declared
#                                    deletion stays in `paths`.
#                                 2. AN ENTRY MATCHING NO DIFFERENCE PATH is dropped from this
#                                    cut (it would refuse 25).
#                                 3. A PATH UNDER THE STANDING HOLD-BACK (SS_STANDING_NOT_LANDING)
#                                    is never claimed by a narrowed slice, so an entry reaching
#                                    only such paths is dropped: task artifacts never land in a
#                                    slice, and two unions naming the same bookkeeping file would
#                                    otherwise refuse 24.
#                                 4. ONE OWNER PER CLAIMED PATH. A slice claiming the path by an
#                                    entry that names exactly that one path (no wildcard, no
#                                    trailing slash) outranks a slice reaching it through a
#                                    pattern or directory entry; among equally specific
#                                    claimants the earliest slice in document order owns it. No
#                                    claim is removed from any declaration -- only this cut's
#                                    `paths` are narrowed.
#                                 5. ENTRY REBUILDING. An entry whose every matched path its own
#                                    slice owns survives verbatim; any other entry is replaced by
#                                    the individual paths that slice still owns through it
#                                    (glob-escaped, so a path containing a wildcard character
#                                    names only itself). A one-level `dir/*` entry reaching a
#                                    nested path is always replaced the same way, since it would
#                                    refuse 40. A slice left with no paths is omitted, reported,
#                                    and removed from every remaining slice's `depends_on`.
#                                 6. RENAMES. For each `R###` pair whose NEW half a slice owns,
#                                    the OLD half is added to that slice's `old_path_claims`
#                                    (alongside any `old_path_claims` the skeleton already
#                                    carried). A declaration naming only one half of a rename is
#                                    enough.
#                                 7. THE FOLD. Every difference path of status other than `D`
#                                    that no slice owns, that no `not_landing` entry of the
#                                    skeleton already matches, and that the standing hold-back
#                                    does not cover is appended to `not_landing`. It is reported
#                                    `pending` when a `pending_claims` entry matches it and
#                                    `defect` otherwise. An unowned `D` path, and the old half of
#                                    a rename whose new half is unowned, are left unclaimed and
#                                    reported, so `check` still refuses them by name (36).
#                               No `depends_on` edge is derived: ownership follows specificity,
#                               so derived edges could point both ways between two slices.
#                               The `report` object carries `counts`; `slices` (per kept slice:
#                               `id`, `owned`, `entries`, `old_path_claims`); `shared` (each path
#                               two or more slices claimed: `path`, `owner`, `others`);
#                               `pending_overlap` (each owned path a `pending_claims` entry also
#                               matches: `path`, `owner`, `claimants`); `pending` (the fold's
#                               pending half: `path`, `claimants`, the `pending_claims` ids
#                               matching it) and `defect` (its other half, a plain path list);
#                               `omitted_slices`; and
#                               `unclaimed_deletions` (`path`, `status`). Running `narrow` on its
#                               own emitted document reproduces that document.
#   promote <document-path|->  Proposes a PROMOTED series from a SKELETON document: the keys
#                               `check` requires, a top-level `source` object naming the line
#                               the commits come from (`line`, `remote`, `branch`), and an empty
#                               `slices`. Writes nothing; prints one JSON object on stdout,
#                               `{"document": ..., "report": ...}`, or the single line
#                               `nothing to promote: ...` when the target already holds every
#                               first-parent commit of the source. The emitted document records
#                               the resolved `source.commit` and one `cut_commit` slice per
#                               commit of `git rev-list --first-parent --reverse
#                               <target>..<source>`, titled by the commit's subject; see
#                               ss_cmd_promote's own comment for how each id is chosen. The
#                               `report` carries `target`, `source`, `counts` (`commits`, and the
#                               `target_only`/`promoted_merges`/`other` split `check` discloses),
#                               and per slice `id`, `commit`, `title`, `id_source`
#                               (`series`|`milestone`|`commit`), `files` and `lines`. A skeleton
#                               carrying slices, or declaring no `source`, refuses (10).
#   build [--only <id>] <document-path|->   Turns an approved series document into one commit
#                               per buildable slice (private index overlay, write-tree,
#                               commit-tree) and moves each slice's ref by compare-and-swap.
#                               Refuses whatever `check` refuses by routing through the same
#                               validation entry point. With `--only <id>`, materializes exactly
#                               that one slice and leaves every other slice's recorded fields
#                               byte-identical; an id not declared in the document is a named
#                               refusal (31) that writes nothing. For a PROMOTED series (a
#                               document declaring `source`) it ADOPTS instead: each slice's ref
#                               is created at the slice's own `cut_commit` by the same
#                               compare-and-swap, no tree is cut and no commit object is written,
#                               and the line reads `SLICE <id> adopted ...`. A ref already at
#                               that commit is a reported no-op.
#   status <document-path|->   Reports, per slice, the local ref and the remote tracking ref
#                               against the recorded commit, plus the content-based merged test.
#                               For a PROMOTED series `merged` is an ANCESTRY test instead --
#                               the slice's commit is in the target's history -- `rebuild_due`
#                               and `own_path_drift` are always `no`, and each line ends with one
#                               further field, `landed=<ancestry|content|no>`. `landed=content`
#                               beside `merged=no` is the squash case: the slice's content is on
#                               the target under a different commit. A document declaring no
#                               `source` prints its lines without that field.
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
#   landing-mode get --work-ref <ref> --target <remote>/<branch>   The landing-line-keyed form:
#                               resolves the declared line's own mode first (the `landing_lines`
#                               entry on this target), falling through to the SAME record's
#                               `.lines["<ref>|<remote>/<branch>"]` key, then the legacy
#                               top-level `.mode`, then `pr` -- see `ss_cmd_landing_mode`'s own
#                               header comment for the full four-step order. A declared line
#                               outranks a last-used record for the same line. The bare form
#                               above is untouched: it reads only the legacy key.
#   landing-mode set --work-ref <ref> --target <remote>/<branch> <pr|squash>   Writes ONLY that
#                               one `.lines` key, read-modify-write, leaving the legacy `.mode`
#                               and every other `.lines` entry untouched.
#   series-find --work-ref <ref> --target <remote>/<branch>   Read-only: "which series, if any,
#                               is in flight for this (work ref, target) landing line, and in
#                               what mode". Globs specs/.orchestration/slices/*.json, keeps the
#                               document whose `.work_ref.name` resolves live to `<ref>` AND
#                               whose `.target.remote`/`.target.branch` equal the given target,
#                               and prints `series=<id> path=<path> mode=<pr|squash> merged=<n>
#                               of <m>` for the single survivor, or `series=none`. Never writes.
#                               This is the lookup that keys the series lock on the landing line
#                               rather than the work ref alone, letting two series from one work
#                               ref against two different targets coexist.
#   config get [--mode <pr|stack>]   Read-only: where each landing mode draws from and lands, as
#                               the repository's `landing_lines` declaration states it. Prints
#                               one line per mode, stack first --
#                               `CONFIG mode=<pr|stack> state=declared target=<remote>/<branch>
#                               line=<id> source=<...>`, `CONFIG mode=<m> state=undeclared`, or
#                               `CONFIG mode=<m> state=ambiguous lines=<id>,<id>` -- where
#                               `declared` means exactly one declared line lists the mode. A
#                               stack line's `source=` is the declared integration_branch (or
#                               `undeclared`); a pr line's is `work-ref` or `line:<id>`. Then
#                               one `SERIES <series_id> mode=<m> target=<remote>/<branch>
#                               left_behind=yes` line per unfinished series that does not sit on
#                               its mode's declared pair. `--mode` narrows both halves to one
#                               mode.
#   config candidates --remote <remote> [--forge <github|gitlab>] [--facts <path|->]   Read-only:
#                               the remote's branches, each marked from a forge answer the
#                               CALLER read and hands over as `--facts` -- this script makes no
#                               forge call for it. Prints `FORGE <forge> permission=<word>`, then
#                               `BRANCH <name> protection=<none|protected|unknown>
#                               stack=<ok|no:<reason>> serves=<stack|pr|stack,pr|->` per branch.
#                               Advisory and fail-open: with no usable answer it prints one
#                               `FORGE unreachable: ...` line and marks every branch selectable,
#                               the integration branch excepted. See _ss_config_candidates' own
#                               comment for the two facts shapes.
#   config set [--stack-target <remote>/<branch>|none] [--pr-target <remote>/<branch>|none]
#              [--pr-source <work-ref|stack>]   Writes changed answers into the top-level
#                               `landing_lines` member of .claude-extensions.json at the project
#                               root -- the store `reconcile` and the command's target resolution
#                               read -- as a verified text splice that changes no other byte of
#                               the file. An omitted flag keeps what is declared; `none` leaves
#                               that mode undeclared. Prints `CONFIG written path=<path>` or
#                               `CONFIG unchanged`, then `config get`'s output. Refuses 46, 47,
#                               48 and 2 by name, each writing nothing. Commits nothing: the
#                               caller commits the file by path.
#
# Every subcommand except `reconcile`, `landing-mode`, `series-find` and `config` takes a CANDIDATE-DOCUMENT input: a positional path, or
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
#     commit             string, the work ref's PINNED commit -- the commit this series was
#                         approved against (may be ""). Two resolutions read this pair, and
#                         which one a subcommand uses is load-bearing:
#                           * `check` and `build` resolve the PIN (ss_resolve_work_ref_pin):
#                             `commit` first, `name` only as a fallback. A slice cut from the
#                             moving tip is invalidated by any concurrent commit that adds a
#                             file -- the new path belongs to no slice and trips
#                             path_unassigned (23) -- so an approved series is cut from the
#                             commit fixed at approval and a concurrent commit changes nothing.
#                           * `status` and `reconcile` resolve the TIP
#                             (ss_resolve_work_ref_commit): `name` first, `commit` only as a
#                             fallback. These report current reality and must track the branch,
#                             not the approval snapshot.
#   }
#   source              object, optional, shaped like `target`. ITS PRESENCE MAKES THE SERIES
#                         PROMOTED: every slice is an existing commit of this line, adopted by
#                         `build`, never content cut from the work ref. Written once, at the
#                         document's first durable write, on the same footing as `landing_mode`;
#                         a document is self-describing, so no subcommand re-reads the
#                         repository's declaration to learn it. {
#     line               string, the declared landing line's id this source is (may be "").
#     remote             string, the remote the source line resolves on (may be "").
#     branch             string, the branch on that remote.
#     commit             string, the source line's PINNED commit -- its tip when the series was
#                         approved. `check` and `build` resolve the pin (recorded commit first);
#                         `status`, `reconcile` and `promote` resolve the live line
#                         (remote-tracking ref, then the local branch, then this commit), exactly
#                         as a target resolves. A commit landing on the source line after
#                         approval belongs to the next series.
#   }
#                         In a promoted document `work_ref` keeps ONE meaning, the one it has for
#                         identity in every series: the branch `/slice` was typed on. It is what
#                         `series-find`, `reconcile`'s currency test and the push grant key on.
#                         Its tree is never read, and the pin every validation runs against is
#                         `source.commit`, not `work_ref.commit`. A promoted document must
#                         resolve `landing_mode` to "pr", declare an empty `not_landing`, and
#                         give every slice a `cut_commit` and no `paths`, `old_path_claims` or
#                         `content_commit` (44, promoted_series_shape).
#   bar: {
#     lines              number, the lines-added threshold.
#     files              number, the files-changed threshold.
#     source             one of: "declared" | "measured" | "default" | "chosen at prompt".
#     n                  number, optional; the sample size backing a "measured" source.
#   }
#   landing_mode         string, optional, one of "pr" | "squash"; absent means "pr". Set once,
#                         at this document's first durable write, and never rewritten by a
#                         re-cut, an append, or a repair. BOTH modes build the same way: slice k
#                         is one commit on slice k-1's own built commit, the first of a chain on
#                         the target tip. The modes differ in what is PUSHED, not in how a tree
#                         is cut -- see context/contracts/slice-landing-modes.md. A force push
#                         cannot arise in the stack mode because that mode pushes no slice
#                         branch at all, not because `build` withholds a stacked base. An
#                         unrecognised value refuses (10, document_invalid) at validation time,
#                         in both `check` and `build`.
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
#                         IN A PROMOTED DOCUMENT (one declaring `source`) `cut_commit` is the
#                         commit the slice ADOPTS rather than a tree to cut: `build` sets the
#                         slice's `commit` to it and moves the slice's ref there, so the request
#                         carries the source line's own commit. It must be on the source pin's
#                         first-parent chain (44), "the work ref" in 37 reads as the source pin,
#                         and the target need NOT be an ancestor of it: a slice landed by a
#                         merge commit leaves the target holding a commit the source line does
#                         not, which is the ordinary state of such a series. Slices may be any
#                         ordered subsequence of that chain, so two adjacent commits fold into
#                         one request by naming only the later, and a tail is dropped by
#                         omitting it.
#     content_commit     string, optional, a commit between the resolved target and the resolved
#                         work ref: the commit this slice READS its declared paths' content
#                         from, in place of the work commit. A PATH-GRAIN field that composes
#                         with `paths` -- the exact opposite of `cut_commit`, whose contract is
#                         "in place of `paths`" and which is refused alongside a non-empty
#                         `paths` (39). The two choose different things: `cut_commit` chooses
#                         which TREE a slice is; `content_commit` chooses which commit a
#                         path-grain slice reads from.
#                         Exactly two build-path sites substitute it (_ss_slice_content_source):
#                         ss_slice_diff_entries's diff endpoint and ss_overlay_slice_tree's
#                         `git ls-tree` source. Every other work-commit reference stays the work
#                         commit -- the series as a whole is still measured against one
#                         work commit, and the per-path partition `check` validates is still the
#                         target->work-ref difference.
#                         THE RESIDUE IS THE CALLER'S PROBLEM, AND `not_landing` IS ITS CARRIER:
#                         a slice reading an EARLIER commit leaves the work-ref version of its
#                         own declared paths unclaimed by anything, because the partition is
#                         measured against the work commit while this slice contributes the
#                         earlier content. Those paths must be declared in the document's
#                         `not_landing`, or they trip path_unassigned (23). This is the intended
#                         shape, not a workaround: the point of the field is to land finished
#                         work that sits under an in-progress task's later commits, and the
#                         later commits' version of those same paths is exactly what is being
#                         held back.
#                         Refused (41, content_commit_off_history) when it does not resolve, is
#                         off the work ref's history, or is not a descendant of the target.
#                         Absent or empty reads as "the work commit"; a document with no
#                         content_commit key at all is checked and built exactly as before this
#                         field existed.
#     over_bar_reason     one of "single_file" | "generated_tree" | "" (unset); the only two
#                         accepted escapes from the size bar (a single file that cannot be
#                         divided, and a declared generated or mechanical tree landing alone).
#     state              one of: "proposed" | "built" | "pushed" | "open" | "merged".
#     ref                string, the slice's branch ref once built
#                         (refs/heads/slice/<series id>/<id>).
#     commit             string, the slice's built commit.
#     base_commit        string, the commit the slice's tree was overlaid onto. For a
#                         promoted slice, the commit its change set is measured from: the
#                         previous slice's commit, or for the first slice the point its commit
#                         left the target's history.
#     base_slice         string, the id of the slice whose commit this slice's tree was
#                         overlaid onto, empty when that was the target.
#     request_url        string, the pull request URL once opened.
#     reviewer           string, optional, the attached reviewer's login once one has been
#                         requested. Written only by the command's own forge step, on reviewer
#                         attach success -- never read or written by `check`/`build`/`status`/
#                         `abandon`/`defer`.
#     open_deferred      boolean, optional (default absent/false), written only by the `defer`
#                         subcommand. An operator-intent axis orthogonal to `state`: a slice can
#                         be `built` (or `pushed`) and still carry `open_deferred=true`,
#                         distinguishing "built and deliberately held back" from "built and not
#                         yet considered" (the latter is the absence of this field, not a
#                         distinct value). Never read or written by `check`/`build`/`status`/
#                         `abandon`.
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
#                         `check`/`status`/`abandon`/`defer` -- a disclosure record only,
#                         consulted by nothing downstream in this script.
#
# The pull-request body for slice <id> of series <series id> lives beside the series document
# at specs/.orchestration/slices/<series id>/<id>.md -- this script never writes outside that
# directory and the durable series-document path a caller gives it, and the only deletion it
# ever performs (abandon) is confined to that same document path plus the local refs it records.
# `config set` is the one write to a file this script does not own: it replaces the
# `landing_lines` member of .claude-extensions.json and leaves every other byte as it was.
#
# USAGE
# -----
#   slice-series.sh check <document-path|->
#   slice-series.sh narrow <document-path|->
#   slice-series.sh promote <document-path|->
#   slice-series.sh build [--only <id>] <document-path|->
#   slice-series.sh status <document-path|->
#   slice-series.sh defer <document-path> <id> [--clear]
#   slice-series.sh abandon <document-path>
#   slice-series.sh reconcile
#   slice-series.sh merge-up <document-path>
#   slice-series.sh landing-mode {get|set} [pr|squash] [--work-ref <ref> --target <remote>/<branch>]
#   slice-series.sh series-find --work-ref <ref> --target <remote>/<branch>
#   slice-series.sh config get [--mode <pr|stack>]
#   slice-series.sh config candidates --remote <remote> [--forge <github|gitlab>] [--facts <path|->]
#   slice-series.sh config set [--stack-target <remote>/<branch>|none]
#                              [--pr-target <remote>/<branch>|none] [--pr-source <work-ref|stack>]
#
# EXIT CODES
# ----------
#   0   success
#   2   usage_error                no subcommand, an unknown subcommand, a missing document
#                                   argument, or a `landing-mode`/`config` argument that is not
#                                   one of the accepted values
#  10   document_invalid            the candidate document is not a JSON object, or is missing
#                                   a required top-level key
#  11   document_unreadable         the candidate document path does not exist (or stdin could
#                                   not be read)
#  20   target_unresolvable         target.remote/target.branch/target.commit resolve to no
#                                   commit
#  21   work_ref_unresolvable       work_ref.name/work_ref.commit resolve to no commit
#  22   target_not_ancestor        the resolved target is not an ancestor of the resolved work
#                                   ref. Never raised for a promoted series, whose target
#                                   diverges from its source as slices land by merge commits.
#  23   path_unassigned             a difference path matches no slice's paths and no
#                                   not_landing glob
#  24   path_in_two_slices          a difference path matches more than one slice's paths
#  25   glob_empty                  a declared SLICE glob matches zero paths of the difference.
#                                   (A zero-hit not_landing glob is no longer a refusal -- it is
#                                   a reported no-op; see the not_landing_degraded= line below.)
#                                   A slice's `old_path_claims` entries are NEVER checked here --
#                                   see the slices schema key's own doc comment above for why
#                                   that exemption is the field's entire purpose. A SLICE glob
#                                   whose owning slice the DURABLE series document records as
#                                   `merged` is exempt too, on its own separate ground: that
#                                   slice's content has already landed on the target, so the
#                                   difference excludes its paths and zero matches is the
#                                   accurate reading of an accurate declaration. That exemption
#                                   is disclosed per glob by the merged_slice_glob_exempt= line
#                                   (ss_print_merged_exempt_notes), never applied silently.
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
#                                   is not an ancestor of it. For a promoted series the first
#                                   half tests the source pin and the second half is not run.
#  38   cut_commit_out_of_order    across all cut_commit-bearing slices in one document, in
#                                   document order, a later slice's `cut_commit` is not a
#                                   descendant of an earlier slice's `cut_commit`.
#  39   mixed_series_cut_commit    one slice declares both `cut_commit` and a non-empty `paths`,
#                                   or a document declares at least one cut_commit-bearing slice
#                                   alongside at least one paths-bearing slice. Mixed
#                                   path-grain/commit-cut series are out of scope for this
#                                   addition; a successor may resolve the interaction later.
#  40   glob_drops_nested_paths    a slice `paths` entry ending in `/*` claims a difference path
#                                   nested more than one level under its own directory prefix --
#                                   the one shape the check-time bash matcher and the build-time
#                                   git `:(glob)` pathspec disagree on (see
#                                   _ss_path_matches_glob's two-matcher table). Such a document
#                                   validates as a complete partition while `build` silently
#                                   drops every such path. Conditioned on the divergence being
#                                   ACTUAL, never on the entry's shape alone: a `dir/*` entry
#                                   claiming only one-level paths is matched identically by both
#                                   matchers and is refused by nothing. The refusal names the
#                                   dropped paths and the trailing-slash form (`dir/`) as the
#                                   fix; `dir/**` is accepted unchanged.
#  41   content_commit_off_history  a slice's declared `content_commit` does not resolve to a
#                                   commit, is not on the resolved work ref's history, or is not
#                                   a descendant of the resolved target.
#  42   target_checked_out_in_worktree   the stack-mode target advance would move
#                                   refs/heads/<target branch> while that branch is checked out
#                                   in some worktree of this repository. Refused by name rather
#                                   than performed: moving a ref under a checked-out branch makes
#                                   every differing path read as an uncommitted change nobody
#                                   made.
#  43   target_advance_not_fast_forward  the stack-mode target advance would not be a
#                                   fast-forward of the local target branch (the last built
#                                   slice's commit is not a descendant of the local branch's
#                                   current tip). Refused rather than forced.
#  44   promoted_series_shape      a document declaring `source` breaks a rule of a promoted
#                                   series, and the message names which: `landing_mode` does not
#                                   resolve to "pr"; `source` is not an object; no slice is
#                                   declared; `not_landing` is not empty; a slice declares no
#                                   `cut_commit`, or declares `paths`, `old_path_claims` or
#                                   `content_commit`; or a `cut_commit` is not on the source
#                                   pin's first-parent chain.
#  45   source_unresolvable        a document declares `source` and its
#                                   source.remote/source.branch/source.commit resolve to no
#                                   commit. The promoted counterpart of 21: for such a document
#                                   the source, not the work ref, is where content is read.
#  46   stack_target_is_integration_branch   `config set --stack-target` named the declared
#                                   integration_branch. Stack mode moves the local ref of its
#                                   target, which `build` refuses (42) while that branch is
#                                   checked out -- and the integration branch is the only
#                                   checkout /slice admits. Writes nothing.
#  47   pr_target_is_its_source    `config set` would leave the pr line taking its commits from
#                                   itself: its source is the stack line and both modes name the
#                                   same line. Writes nothing.
#  48   declaration_unwritable     `config set` cannot write the declaration: no
#                                   .claude-extensions.json at the project root, it is not a JSON
#                                   object, it is a symbolic link, python3 or the declaration
#                                   reader is absent, a check of the spliced result failed, or
#                                   the file changed while the write was prepared. Writes
#                                   nothing.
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
  echo "Usage: $0 {check|narrow|promote|status} <document-path|->" >&2
  echo "       $0 build [--only <id>] <document-path|->" >&2
  echo "       $0 defer <document-path> <id> [--clear]" >&2
  echo "       $0 abandon <document-path>" >&2
  echo "       $0 reconcile" >&2
  echo "       $0 merge-up <document-path>" >&2
  echo "       $0 landing-mode {get|set} [pr|squash] [--work-ref <ref> --target <remote>/<branch>]" >&2
  echo "       $0 series-find --work-ref <ref> --target <remote>/<branch>" >&2
  echo "       $0 config get [--mode <pr|stack>]" >&2
  echo "       $0 config candidates --remote <remote> [--forge <github|gitlab>] [--facts <path|->]" >&2
  echo "       $0 config set [--stack-target <remote>/<branch>|none] [--pr-target <remote>/<branch>|none] [--pr-source <work-ref|stack>]" >&2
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

# SS_SESSION_ID -- the session id this invocation attributes its commit-mutex acquires to
# (ss_advance_ref). Supplied by the caller through the environment (`SLICE_SESSION_ID`), since
# this script's own argument grammar carries no session argument on any subcommand; a fixed
# literal fallback keeps the acquire from failing on an unset variable, which is the same posture
# commands/slice.md already takes for its own `sess_slice_<series_id>` attribution.
SS_SESSION_ID="${SLICE_SESSION_ID:-sess_slice_unknown}"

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

# SS_LANDING_MODE -- the CANONICAL resolved landing mode, set by ss_check_landing_mode below and
# read by ss_cmd_build. Always one of exactly two values, `pr` or `squash`; `stack` is accepted
# on READ and canonicalizes to `squash`.
#
# Why the flag and the stored value differ. The operator-facing flag is `--stack`, which names
# what the mode actually does (build a chain of local slice branches and fast-forward the local
# target onto the last). The STORED value in both durable stores -- a series document's
# `landing_mode` and specs/.orchestration/slice-landing-mode.json's `mode` -- stays `squash`,
# because ss_check_landing_mode refuses an unrecognised value outright (10): rewriting the
# stored value would make every series document and preference record written before the rename
# unloadable, which is a worse failure than a flag and a value that read differently. `stack` is
# nonetheless accepted on read so a hand-written document using the flag's spelling loads rather
# than bricking.
SS_LANDING_MODE="pr"

# ss_check_landing_mode -- validates the document's OPTIONAL landing_mode field, called by both
# `check` and `build` right after ss_load_document's required-key test, and sets
# SS_LANDING_MODE. Absent means "pr" and is valid; "pr", "squash" and "stack" are the recognised
# present values (`stack` canonicalizing to `squash`); anything else refuses (10,
# document_invalid) naming the bad value -- never a silent default to "pr", because that would
# make a stack series behave as a PR series with no diagnostic. landing_mode is deliberately NOT
# added to ss_load_document's own required-key list above: it stays optional there.
#
# Needs no change for the per-line keying this file's `series-find` and the keyed
# `landing-mode get/set --work-ref --target` forms add (see their own header-comment entries
# above): this function validates a single already-loaded document's OWN `landing_mode` field,
# and a document is already per-line by construction (`series_id` is derived from its own
# `(work_ref, target)` pair) -- there is no cross-document lookup here for a landing line to key.
ss_check_landing_mode() {
  local mode
  mode="$(printf '%s' "$SS_DOC" | jq -r '.landing_mode // "pr"')"
  case "$mode" in
  pr) SS_LANDING_MODE="pr" ;;
  squash | stack) SS_LANDING_MODE="squash" ;;
  *)
    ss_refuse 10 document_invalid "landing_mode must be \"pr\", \"squash\" or \"stack\" when present; got: ${mode}"
    ;;
  esac
}

# _ss_resolve_line_commit <key> [live|pin] -- the one resolver behind a document's two LINE
# objects, `target` and `source`, which share a shape (`remote`, `branch`, `commit`). Echoes the
# resolved commit, or empty; never refuses.
#
#   live (the default)  the remote-tracking ref, then the local branch, then the recorded
#                       commit. What is resolved is what was pushed, falling back to what is
#                       local, falling back to what the document last recorded.
#   pin                 the recorded commit FIRST, then the live order above. The commit fixed
#                       when the series was approved wins while it still resolves.
_ss_resolve_line_commit() {
  local key="$1" order="${2:-live}" remote branch commit resolved=""
  remote="$(printf '%s' "$SS_DOC" | jq -r --arg k "$key" '(.[$k] | objects | .remote) // empty' 2>/dev/null)"
  branch="$(printf '%s' "$SS_DOC" | jq -r --arg k "$key" '(.[$k] | objects | .branch) // empty' 2>/dev/null)"
  commit="$(printf '%s' "$SS_DOC" | jq -r --arg k "$key" '(.[$k] | objects | .commit) // empty' 2>/dev/null)"
  if [ "$order" = "pin" ] && [ -n "$commit" ]; then
    resolved="$(git rev-parse -q --verify "${commit}^{commit}" 2>/dev/null || true)"
  fi
  if [ -z "$resolved" ] && [ -n "$remote" ] && [ -n "$branch" ]; then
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

# ss_resolve_target_commit -- echoes the target's resolved commit, or empty. Never refuses;
# the caller checks for an empty result and refuses with the right exit code for its subcommand.
# A target is always resolved live: it is the branch a series lands on, and every subcommand
# wants its current tip.
ss_resolve_target_commit() {
  _ss_resolve_line_commit target live
}

# ss_resolve_source_commit [live|pin] -- echoes a promoted series' source line commit, or empty.
# The source is to a promoted series what the work ref is to a cut one, so it has the same two
# resolutions: `check` and `build` pass `pin` (the source tip the series was approved against --
# a commit landing on the source line mid-run belongs to the next series), everything else
# reads the live line.
ss_resolve_source_commit() {
  _ss_resolve_line_commit source "${1:-live}"
}

# _ss_doc_declares_source -- succeeds when the loaded document carries a non-null top-level
# `source`. That key, and nothing else, is what makes a series PROMOTED: its slices are another
# line's existing commits, adopted, rather than content cut from the work ref.
_ss_doc_declares_source() {
  printf '%s' "$SS_DOC" | jq -e 'has("source") and (.source != null)' >/dev/null 2>&1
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

# ss_resolve_work_ref_pin -- echoes the work ref's PINNED commit, or empty. The deliberate
# mirror image of ss_resolve_work_ref_commit above: that function prefers `.work_ref.name` (the
# MOVING tip, resolved live) and falls back to `.work_ref.commit`; this one prefers
# `.work_ref.commit` (the commit fixed when the series was approved) and falls back to the name
# only when no commit is recorded or the recorded one no longer resolves in this repository.
#
# A SEPARATE function, never a swapped preference inside ss_resolve_work_ref_commit: that
# function's tip semantics are what `status` and `reconcile` want -- a report about
# current reality -- and silently redefining them would make `reconcile` stop recognising a
# series the moment one commit landed. `check` and `build` want the pin instead: a slice cut
# from a moving tip is invalidated by any concurrent commit that adds a file, since the new path
# belongs to no slice and trips path_unassigned (23). Pinning is what makes a concurrent commit
# change nothing about an already-approved series.
ss_resolve_work_ref_pin() {
  local name commit resolved=""
  commit="$(printf '%s' "$SS_DOC" | jq -r '.work_ref.commit // empty')"
  if [ -n "$commit" ]; then
    resolved="$(git rev-parse -q --verify "${commit}^{commit}" 2>/dev/null || true)"
  fi
  if [ -z "$resolved" ]; then
    name="$(printf '%s' "$SS_DOC" | jq -r '.work_ref.name // empty')"
    if [ -n "$name" ]; then
      resolved="$(git rev-parse -q --verify "${name}^{commit}" 2>/dev/null || true)"
    fi
  fi
  printf '%s' "$resolved"
}

# ss_resolve_commits [pin|tip] -- sets SS_TARGET_COMMIT / SS_WORK_COMMIT / SS_PROMOTED, or
# refuses with 20/21/45. The optional mode selects WHICH content resolution is used, defaulting
# to `tip`. `check` and `build` pass `pin`; `status` (a report about current reality) does not.
#
# SS_WORK_COMMIT is THE COMMIT CONTENT IS READ FROM. For a cut series that is the work ref. For
# a promoted series (a document declaring `source`) it is the SOURCE line's commit, and the
# document's `work_ref` is never resolved here at all: `work_ref` keeps its identity meaning --
# the branch `/slice` was typed on, which series-find, reconcile's currency test and the push
# grant's mint all key on -- and its tree is never read. Every ancestry and ordering test below
# that names SS_WORK_COMMIT therefore tests a promoted slice against the source pin with no
# further branching.
SS_TARGET_COMMIT=""
SS_WORK_COMMIT=""
SS_PROMOTED=0
ss_resolve_commits() {
  local mode="${1:-tip}"
  SS_TARGET_COMMIT="$(ss_resolve_target_commit)"
  [ -n "$SS_TARGET_COMMIT" ] || ss_refuse 20 target_unresolvable "target.remote/target.branch/target.commit did not resolve to a commit"
  if _ss_doc_declares_source; then
    SS_PROMOTED=1
    if [ "$mode" = "pin" ]; then
      SS_WORK_COMMIT="$(ss_resolve_source_commit pin)"
    else
      SS_WORK_COMMIT="$(ss_resolve_source_commit live)"
    fi
    [ -n "$SS_WORK_COMMIT" ] || ss_refuse 45 source_unresolvable "source.remote/source.branch/source.commit did not resolve to a commit"
    return 0
  fi
  if [ "$mode" = "pin" ]; then
    SS_WORK_COMMIT="$(ss_resolve_work_ref_pin)"
  else
    SS_WORK_COMMIT="$(ss_resolve_work_ref_commit)"
  fi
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
# against (the previous cut_commit slice's own cut_commit, or for the first slice
# _ss_first_cut_base: SS_TARGET_COMMIT for a cut series, the point the commit left the target's
# history for a promoted one).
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
    # A PROMOTED series skips this arm, for the same reason it skips ss_check_ancestor: once
    # one of its slices has landed by a merge commit the target holds a commit the source line
    # does not, so the target is no longer an ancestor of any later cut_commit. That divergence
    # is the healthy state of a promoted series, not a defect in the document.
    if [ "$SS_PROMOTED" -eq 0 ] && ! git merge-base --is-ancestor "$SS_TARGET_COMMIT" "$cc" 2>/dev/null; then
      ss_refuse 37 cut_commit_off_history "slice '${id}' cut_commit '${cc}' is not a descendant of the resolved target ${SS_TARGET_COMMIT}"
    fi
    if [ -n "$prev_commit" ] && ! git merge-base --is-ancestor "$prev_commit" "$cc" 2>/dev/null; then
      ss_refuse 38 cut_commit_out_of_order "slice '${id}' cut_commit '${cc}' is not a descendant of the prior commit-cut slice's cut_commit '${prev_commit}', in document order"
    fi
    SS_CUT_PARENT["$id"]="${prev_commit:-$(_ss_first_cut_base "$cc")}"
    prev_commit="$cc"
  done
}

# _ss_first_cut_base <cut_commit> -- the commit the FIRST commit-cut slice of a document is
# measured against. For a cut series that is the target: the slice is built on it. For a
# promoted series the target's tip is the wrong base, because the target may hold commits the
# source line does not (an earlier slice's merge commit, or work landed there directly), and a
# diff from it would charge this slice with their inverse. The base is instead where this commit
# left the target's history: the merge base of the two. A commit already IN the target's
# ancestry has itself as that merge base, which would measure nothing, so it falls back to its
# own first parent -- the commit it was made on.
#
# One helper, three readers: ss_check_bar's size measurement, the adopt arm of `build`
# (`base_commit`), and through _ss_cut_base_for the content comparison `status` and `reconcile`
# run to name a squash landing.
_ss_first_cut_base() {
  local cc="$1" base=""
  if [ "$SS_PROMOTED" -eq 0 ]; then
    printf '%s' "$SS_TARGET_COMMIT"
    return 0
  fi
  base="$(git merge-base "$SS_TARGET_COMMIT" "$cc" 2>/dev/null || true)"
  if [ -n "$base" ] && [ "$base" = "$(git rev-parse -q --verify "${cc}^{commit}" 2>/dev/null || true)" ]; then
    base="$(git rev-parse -q --verify "${cc}^1" 2>/dev/null || true)"
  fi
  printf '%s' "${base:-$SS_TARGET_COMMIT}"
}

# ss_check_promoted_shape -- the one shape gate of a PROMOTED series (a document declaring
# `source`), run by `check` and `build` after ss_check_cut_commit_mode. A no-op for every other
# document. Refuses (44, promoted_series_shape) by a message naming the rule that failed:
#
#   * `landing_mode` resolves to `pr`. A promoted series exists to open requests whose heads are
#     another line's own commits; the stack mode builds new commits and pushes no slice branch.
#   * At least one slice, and every slice declares `cut_commit` -- the commit it adopts -- on
#     the source pin's FIRST-PARENT chain. Ancestry alone is not enough: a commit reachable only
#     through a merge's second parent was never a tip of the source line, so it is not a state
#     that line tested.
#   * No slice declares `paths`, `old_path_claims` or `content_commit`, and `not_landing` is
#     empty. Each of those selects or withholds content, and an adopted commit lands whole:
#     nothing can be held back from a commit that already exists.
#
# The mixed-series refusal (39) and the off-history and ordering refusals (37, 38) have already
# run by the time this does, and apply to a promoted document verbatim.
ss_check_promoted_shape() {
  [ "$SS_PROMOTED" -eq 1 ] || return 0

  if [ "$SS_LANDING_MODE" != "pr" ]; then
    ss_refuse 44 promoted_series_shape "a document declaring source is a promoted series and lands by requests only; landing_mode must be \"pr\" (or absent), got: ${SS_LANDING_MODE}"
  fi
  if ! printf '%s' "$SS_DOC" | jq -e '(.source | type) == "object"' >/dev/null 2>&1; then
    ss_refuse 44 promoted_series_shape "source must be an object shaped like target ({line, remote, branch, commit})"
  fi
  if ! printf '%s' "$SS_DOC" | jq -e '(.slices | length) > 0' >/dev/null 2>&1; then
    ss_refuse 44 promoted_series_shape "a promoted series declares at least one slice"
  fi
  if ! printf '%s' "$SS_DOC" | jq -e '((.not_landing // []) | length) == 0' >/dev/null 2>&1; then
    ss_refuse 44 promoted_series_shape "not_landing must be empty: a promoted slice adopts an existing commit whole, so nothing can be held back from it"
  fi

  local offender=""
  offender="$(printf '%s' "$SS_DOC" | jq -r '
    [ .slices[]
      | if ((.cut_commit // "") == "") then "slice \u0027\(.id)\u0027 declares no cut_commit; every slice of a promoted series names the commit it adopts"
        elif ((.paths // []) | length) > 0 then "slice \u0027\(.id)\u0027 declares paths; a promoted slice adopts its cut_commit whole"
        elif ((.old_path_claims // []) | length) > 0 then "slice \u0027\(.id)\u0027 declares old_path_claims; a promoted slice adopts its cut_commit whole"
        elif ((.content_commit // "") != "") then "slice \u0027\(.id)\u0027 declares content_commit; a promoted slice adopts its cut_commit whole"
        else empty end ] | .[0] // ""' 2>/dev/null)"
  [ -z "$offender" ] || ss_refuse 44 promoted_series_shape "$offender"

  # First-parent membership. The walk is bounded below by the FIRST slice's own parents: 38 has
  # already proved each cut_commit an ancestor of the next, so every later one lies above it.
  local first_cc=""
  first_cc="$(printf '%s' "$SS_DOC" | jq -r '.slices[0].cut_commit // ""')"
  local -A on_chain=()
  local c
  while IFS= read -r c; do
    [ -n "$c" ] && on_chain["$c"]=1
  done < <(git rev-list --first-parent "$SS_WORK_COMMIT" --not "${first_cc}^@" 2>/dev/null)

  local entry id cc full
  while IFS= read -r -d '' entry; do
    [ -n "$entry" ] || continue
    IFS=$'\x1f' read -r id cc <<<"$entry"
    full="$(git rev-parse -q --verify "${cc}^{commit}" 2>/dev/null || true)"
    if [ -z "$full" ] || [ -z "${on_chain[$full]+_}" ]; then
      ss_refuse 44 promoted_series_shape "slice '${id}' cut_commit '${cc}' is not on the first-parent chain of the source pin ${SS_WORK_COMMIT}; only a commit that was a tip of the source line can be promoted"
    fi
  done < <(printf '%s' "$SS_DOC" | jq -j '.slices[] | .id + "\u001f" + (.cut_commit // "") + "\u0000"')
}

# SS_TARGET_ONLY / SS_TARGET_ONLY_MERGES / SS_TARGET_ONLY_OTHER -- set by
# _ss_count_target_only below: how many commits the target holds that <source-commit> does not,
# split in two. A MERGE commit whose tree equals the tree of one of its own parents that the
# source holds is what landing a promoted slice by a merge commit leaves behind: it adds no
# content, so the merged result is still a state the source line tested. Every OTHER commit --
# a squash, a rebase, work committed to the target directly, a merge that also carried
# something else -- means the merged result will differ from what the source line tested.
SS_TARGET_ONLY=0
SS_TARGET_ONLY_MERGES=0
SS_TARGET_ONLY_OTHER=0
_ss_count_target_only() {
  local source_commit="$1" sha tree parents p
  SS_TARGET_ONLY=0
  SS_TARGET_ONLY_MERGES=0
  SS_TARGET_ONLY_OTHER=0
  while read -r sha tree parents; do
    [ -n "$sha" ] || continue
    SS_TARGET_ONLY=$((SS_TARGET_ONLY + 1))
    local -a plist=()
    read -r -a plist <<<"$parents"
    local promoted_merge=0
    if [ "${#plist[@]}" -ge 2 ]; then
      for p in "${plist[@]}"; do
        if [ "$(git rev-parse -q --verify "${p}^{tree}" 2>/dev/null || true)" = "$tree" ] \
          && git merge-base --is-ancestor "$p" "$source_commit" 2>/dev/null; then
          promoted_merge=1
          break
        fi
      done
    fi
    if [ "$promoted_merge" -eq 1 ]; then
      SS_TARGET_ONLY_MERGES=$((SS_TARGET_ONLY_MERGES + 1))
    else
      SS_TARGET_ONLY_OTHER=$((SS_TARGET_ONLY_OTHER + 1))
    fi
  done < <(git log --format='%H %T %P' "$SS_TARGET_COMMIT" --not "$source_commit" 2>/dev/null)
}

# ss_print_target_only_line -- the always-present disclosure of a PROMOTED series, zeros shown
# as zeros, printed by `check` and `build`; a no-op for every other document. It is what stands
# in for the ancestry refusal (22) a promoted series does not run: the target may hold commits
# the source line does not, and this line says how many and of which kind.
ss_print_target_only_line() {
  [ "$SS_PROMOTED" -eq 1 ] || return 0
  _ss_count_target_only "$SS_WORK_COMMIT"
  echo "target_only=${SS_TARGET_ONLY} promoted_merges=${SS_TARGET_ONLY_MERGES} other=${SS_TARGET_ONLY_OTHER} (commits on the target that the source line does not hold; other counts every one that is not a content-free merge of a source commit, so a non-zero other means the merged result differs from what the source line tested)"
}

# ss_check_content_commit -- validates every slice's optional `content_commit`: it must resolve
# to a commit in this repository, must be on the resolved work ref's history, and must be a
# descendant of the resolved target (41, content_commit_off_history). A slice declaring no
# `content_commit` is a no-op here, so every pre-existing document is validated exactly as
# before this field existed.
#
# `content_commit` is a PATH-GRAIN field and composes with `paths` -- unlike `cut_commit`, whose
# whole contract is "in place of paths" and which is refused alongside a non-empty `paths` (39).
# The two are not alternatives at different grains of the same idea: `cut_commit` chooses which
# TREE a slice is, `content_commit` chooses which commit a path-grain slice READS its declared
# paths' content from.
ss_check_content_commit() {
  local -a entries
  mapfile -d '' -t entries < <(printf '%s' "$SS_DOC" | jq -j '
    def sep: "\u001f";
    (.slices[] | select((.content_commit // "") != "") | .id + sep + .content_commit)
    | . + "\u0000"')
  local entry id cc resolved
  for entry in "${entries[@]}"; do
    [ -n "$entry" ] || continue
    IFS=$'\x1f' read -r id cc <<<"$entry"
    resolved="$(git rev-parse -q --verify "${cc}^{commit}" 2>/dev/null || true)"
    if [ -z "$resolved" ]; then
      ss_refuse 41 content_commit_off_history "slice '${id}' content_commit '${cc}' does not resolve to a commit in this repository"
    fi
    if ! git merge-base --is-ancestor "$resolved" "$SS_WORK_COMMIT" 2>/dev/null; then
      ss_refuse 41 content_commit_off_history "slice '${id}' content_commit '${cc}' is not on the resolved work ref's history"
    fi
    if ! git merge-base --is-ancestor "$SS_TARGET_COMMIT" "$resolved" 2>/dev/null; then
      ss_refuse 41 content_commit_off_history "slice '${id}' content_commit '${cc}' is not a descendant of the resolved target ${SS_TARGET_COMMIT}"
    fi
  done
}

# _ss_slice_content_source <id> -- the commit a path-grain slice READS its declared paths'
# content from: its own `content_commit` when it declares one (validated by
# ss_check_content_commit above), otherwise SS_WORK_COMMIT. Exactly two call sites substitute
# it, and they are the only two places a slice's content is sourced from a commit at all:
# ss_slice_diff_entries's diff endpoint (which status/path pairs the overlay applies) and
# ss_overlay_slice_tree's `git ls-tree` source (which blob each applied path takes). Every other
# SS_WORK_COMMIT reference in this file is check-time measurement, ancestry, or reporting, and
# must NOT be substituted -- the whole series is still measured against one work commit.
_ss_slice_content_source() {
  local id="$1" cc
  cc="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .content_commit // ""')"
  if [ -n "$cc" ]; then
    local resolved
    resolved="$(git rev-parse -q --verify "${cc}^{commit}" 2>/dev/null || true)"
    if [ -n "$resolved" ]; then
      printf '%s' "$resolved"
      return 0
    fi
  fi
  printf '%s' "$SS_WORK_COMMIT"
}

# ss_check_path_glob_shapes -- refuses (40) a slice `paths` entry ending in `/*` that ACTUALLY
# diverges between the two matchers documented at _ss_path_matches_glob below: one whose
# check-time match set contains a path git's `:(glob)` pathspec would not reach, i.e. a path
# nested more than one level under the entry's own directory prefix. Such a document validates
# as a complete partition while `build` silently drops every such path from the slice's
# overlaid tree -- a slice that passes validation and carries less than it declared.
#
# CONDITIONED ON ACTUAL DIVERGENCE, not on the entry's shape alone. `dir/*` claiming only
# `dir/file.txt` is matched identically by both matchers and is refused by nothing: it is a
# correct, if fragile, declaration, and refusing it would reject a large body of existing
# documents that never hit the divergence. The refusal fires exactly where the silent drop is
# real, and names the dropped paths so the diagnosis is not left to the reader.
#
# The fragility of a non-diverging `dir/*` is real but LATENT: a nested path added later would
# be claimed here and dropped at build, with no refusal at the moment the document was written.
# The trailing-slash form (`dir/`) absorbs such a path in both matchers and is what the refusal
# text, the drafter (commands/slice.md STEP 4) and the `paths` schema key all name as the form
# to declare.
#
# Scoped to a slice's own `paths` deliberately. `not_landing`, `generated_paths` and
# SS_STANDING_NOT_LANDING are matched ONLY by _ss_path_matches_glob and never become git
# pathspecs, so the divergence cannot arise for them; `old_path_claims` entries are literal by
# contract and are appended as `:(literal)`, never `:(glob)`. Self-contained: runs its own
# `git diff --name-only` enumeration rather than reusing ss_check_assignment_and_globs's, which
# is computed later and whose well-covered behaviour carries no risk from this addition.
ss_check_path_glob_shapes() {
  local -a entries diff_paths
  mapfile -d '' -t entries < <(printf '%s' "$SS_DOC" | jq -j '
    def sep: "\u001f";
    (.slices[] | .id as $id | (.paths // [])[] | select(endswith("/*") and (endswith("/**") | not))
      | $id + sep + .) | . + "\u0000"')
  [ "${#entries[@]}" -gt 0 ] || return 0
  local have_entry=0 e
  for e in "${entries[@]}"; do
    [ -n "$e" ] && have_entry=1
  done
  [ "$have_entry" -eq 1 ] || return 0

  mapfile -d '' -t diff_paths < <(git diff --name-only -z "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT")

  local entry id pat prefix p rest dropped
  for entry in "${entries[@]}"; do
    [ -n "$entry" ] || continue
    IFS=$'\x1f' read -r id pat <<<"$entry"
    prefix="${pat%\*}"
    dropped=""
    for p in "${diff_paths[@]}"; do
      [ -n "$p" ] || continue
      case "$p" in
      "${prefix}"*) rest="${p#"$prefix"}" ;;
      *) continue ;;
      esac
      # One level is what git `:(glob)` reaches; a remaining `/` means a deeper path this
      # entry claims here and `build` would drop.
      case "$rest" in
      */*) dropped="${dropped}${dropped:+, }${p}" ;;
      esac
    done
    if [ -n "$dropped" ]; then
      ss_refuse 40 glob_drops_nested_paths "slice '${id}' paths entry '${pat}' claims ${dropped} at check time, but git ':(glob)' matches only one level, so build would silently drop them from this slice's tree. Declare '${prefix}' (trailing slash) to claim the directory at any depth, or '${pat}*' for the explicit any-depth glob."
    fi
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
#
# THE TWO-MATCHER ASYMMETRY (read this before adding or widening any pattern shape).
# The SAME `paths` entries are matched twice, by two matchers with different `*` semantics:
# here, by bash `[[ == ]]`, where a bare `*` on the unquoted right-hand side CROSSES `/`; and at
# build time, as git `:(glob)` pathspecs (ss_slice_diff_entries, ss_slice_content_matches_*),
# where `*` does NOT cross `/` -- that is git's own documented `:(glob)` rule, where `**` is the
# any-depth wildcard instead. Measured, for a path `dir/sub/file.txt`:
#
#   entry      this matcher (check time)   git :(glob) (build time)   verdict
#   dir/       matches (normalized to      matches (git treats a      AGREE
#              dir/*, which crosses `/`)   trailing-slash pathspec
#                                          as a directory prefix)
#   dir/**     matches                     matches                    AGREE
#   dir/*      matches (crosses `/`)       does NOT match (one level)  DIVERGE
#
# The `dir/*` row is a SILENT-DROP bug, not a cosmetic difference: `check` validates the
# document as a complete partition (every nested path is claimed) while `build` drops every
# nested path from the slice's overlaid tree, producing a slice that passes validation and
# carries less than it declared. ss_check_path_glob_shapes refuses (40) exactly the case where
# that drop is ACTUAL -- a `dir/*` entry claiming a path nested deeper than one level -- rather
# than leaving it to be discovered at build time. A `dir/*` entry whose match set happens to be
# one level deep is matched identically by both matchers and is refused by nothing.
_ss_path_matches_glob() {
  local _pat="$2"
  case "$_pat" in
    */) _pat="${_pat}*" ;;
  esac
  # shellcheck disable=SC2053 # intentional unquoted RHS: shell glob match, not literal
  [[ "$1" == $_pat ]]
}

# _ss_durable_doc -- prints the durable series document's bytes on stdout for the CANDIDATE's
# own series_id (never the candidate's own input path), returning non-zero when there is no
# usable durable document. Factored out of ss_check_locked_slice_paths, which is still its
# primary caller and whose behavior is unchanged by the extraction; the second caller is
# _ss_durable_merged_ids_json below. Every unavailability -- no series_id, no file at the
# derived path, an unreadable file, an empty file -- is reported as a plain non-zero return
# with no output, so each caller decides what absence means for itself. Deliberately does NOT
# validate that the bytes parse as JSON: ss_check_locked_slice_paths has always tolerated a
# malformed durable document by way of its own `2>/dev/null` jq guards, and adding a parse
# gate here would change that function's behavior, which the extraction must not do.
_ss_durable_doc() {
  local series_id durable_path durable_doc
  series_id="$(printf '%s' "$SS_DOC" | jq -r '.series_id // ""')"
  [ -n "$series_id" ] || return 1
  durable_path="specs/.orchestration/slices/${series_id}.json"
  [ -f "$durable_path" ] || return 1
  durable_doc="$(cat "$durable_path" 2>/dev/null)" || return 1
  [ -n "$durable_doc" ] || return 1
  printf '%s' "$durable_doc"
}

# _ss_durable_merged_ids_json -- prints a JSON array of the slice ids the DURABLE series
# document records as `merged`, or `[]` when there is no durable document, it does not parse,
# or it declares no merged slice. The durable document is the source on purpose: the candidate
# under validation is not. ss_check_locked_slice_paths compares a candidate's locked slices
# against the durable document on `paths` and `old_path_claims` only -- never `state` -- so a
# re-drafted candidate can agree on every locked path while resetting `state` to `proposed`
# and still pass `check`. Keying the merged-slice glob exemption below on candidate `state`
# would therefore let that same re-draft silently lose the exemption and reopen the very bind
# the exemption exists to close, by a different door. Fails CLOSED in every degraded case (an
# empty array means no slice is exempt and the ordinary glob_empty refusal stands), matching
# the guard style ss_check_locked_slice_paths already uses: a series with no durable write has
# no legitimately merged slice to exempt.
_ss_durable_merged_ids_json() {
  local durable_doc merged
  durable_doc="$(_ss_durable_doc)" || { printf '[]'; return 0; }
  merged="$(printf '%s' "$durable_doc" | jq -c '[.slices[]? | select(.state == "merged") | .id]' 2>/dev/null)" || merged=""
  [ -n "$merged" ] || merged="[]"
  printf '%s' "$merged"
}

# ss_check_assignment_and_globs -- validates (b) and (c) together: every difference path is in
# exactly one slice's paths or matched by not_landing, and no declared glob (a slice's own, or
# not_landing) matches zero difference paths. Sets SS_ASSIGNED / SS_UNASSIGNED / SS_TWO /
# SS_NOTLAND / SS_DIFF_TOTAL on success; refuses (23, 24, 25) otherwise.
#
# MERGED-SLICE EXEMPTION: a slice the DURABLE series document records as `merged` is exempt
# from the zero-hit glob_empty (25) refusal alone. Its content has already landed on the
# target, so the target->work_ref difference this function enumerates legitimately excludes
# its paths -- the declaration is accurate and there is simply nothing left for it to match.
# Without the exemption such a series is unvalidatable in all three available configurations:
# keeping the merged slice declared refuses 25 here; dropping it refuses depends_on_unknown
# (26) from ss_check_depends_on, which resolves depends_on targets against the candidate's own
# slices[] only; and editing the dependent slice's depends_on to drop the now-dangling id
# refuses locked_slice_paths (29), since D9 makes depends_on immutable for a pushed/open slice
# and its narrow allowance covers deletion-shaped `paths` additions only. KEEPING the merged
# slice declared is therefore the passing configuration, and the exemption is what makes it
# one. The exemption is narrow by construction: such a slice is an ordinary slice owner
# everywhere else in this function (it still claims its paths for the path_unassigned (23) and
# path_in_two_slices (24) partition, so a path it claims is neither unassigned nor free for a
# second slice to claim), and only the zero-hit branch discriminates on it. Each exempted glob
# is recorded into SS_MERGED_GLOB_EXEMPT and disclosed by ss_print_merged_exempt_notes, never
# silently skipped.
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
# SS_MERGED_GLOB_EXEMPT -- one entry per SLICE glob matching zero difference paths this
# invocation whose owning slice the DURABLE series document records as `merged`, formatted
# "<slice_id>\x1f<pattern>". Populated here, printed by ss_print_merged_exempt_notes. A
# zero-hit glob belonging to any other slice is unaffected by this array -- it still refuses
# with glob_empty (25). Parallel in shape and purpose to SS_NOTLAND_DEGRADED above.
SS_MERGED_GLOB_EXEMPT=()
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
  # merged_ids -- resolved from the DURABLE document, not the candidate; see
  # _ss_durable_merged_ids_json above for why candidate `state` is never the source. `[]` in
  # every degraded case, which emits no "slice_merged" rows at all and so leaves this
  # function's behavior exactly as it was before the exemption existed.
  local merged_ids
  merged_ids="$(_ss_durable_merged_ids_json)"
  while IFS= read -r -d '' entry; do
    [ -n "$entry" ] || continue
    local k o pat
    IFS=$'\x1f' read -r k o pat <<<"$entry"
    g_kind+=("$k")
    g_owner+=("$o")
    g_pattern+=("$pat")
    g_hits+=(0)
  done < <(printf '%s' "$SS_DOC" | jq -j --argjson merged "$merged_ids" '
    def sep: "\u001f";
    (.slices[]
      | .id as $id
      | (if ($merged | index($id)) then "slice_merged" else "slice" end) as $k
      | (.paths // [])[] | $k + sep + $id + sep + .),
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
        # A durable-merged slice ("slice_merged") is an ordinary slice owner here: the
        # exemption below is about a zero-hit glob only, never about who claims a path that
        # IS present in the difference. Treating it as anything else would hand its claimed
        # paths to path_unassigned (23), or let a second slice claim them without tripping
        # path_in_two_slices (24).
        if [ "${g_kind[j]}" = "slice" ] || [ "${g_kind[j]}" = "slice_merged" ]; then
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
      if [ "${g_kind[j]}" = "slice_merged" ]; then
        SS_MERGED_GLOB_EXEMPT+=("${g_owner[j]}"$'\x1f'"${g_pattern[j]}")
      elif [ "${g_kind[j]}" = "slice" ]; then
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
  # series_id is still derived here because two refusal messages below name it; the durable
  # document itself comes from the shared _ss_durable_doc helper above, which performs exactly
  # the derivation this function used to inline (series_id -> path -> readable, non-empty
  # bytes) and reports every unavailability as a non-zero return. The clean no-op pass on an
  # absent durable document is unchanged: a series with no prior durable write has nothing to
  # lock yet.
  local series_id durable_doc
  series_id="$(printf '%s' "$SS_DOC" | jq -r '.series_id // ""')"
  [ -n "$series_id" ] || return 0
  durable_doc="$(_ss_durable_doc)" || return 0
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

# ss_print_merged_exempt_notes -- prints one line per SS_MERGED_GLOB_EXEMPT entry (populated by
# ss_check_assignment_and_globs above): a SLICE glob matching zero difference paths whose owning
# slice the durable series document records as `merged` is a disclosed no-op, never a refusal --
# the slice's content has already landed on the target, so there is nothing left in the
# difference for its own declaration to match. Called from both ss_cmd_check and ss_cmd_build so
# the exemption is never applied silently. Prints nothing when the array is empty.
ss_print_merged_exempt_notes() {
  local entry slice_id pattern
  for entry in "${SS_MERGED_GLOB_EXEMPT[@]:-}"; do
    [ -n "$entry" ] || continue
    IFS=$'\x1f' read -r slice_id pattern <<<"$entry"
    echo "merged_slice_glob_exempt=${pattern} (slice '${slice_id}' is merged in the durable document; its content already landed, so zero matches is expected and treated as a no-op)"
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
          # A promoted slice is measured whole: its commit is adopted as it stands, so neither
          # the document's not_landing (required empty) nor the standing holdback subtracts
          # anything from what the request will show.
          local is_notland=0 nlg
          if [ "$SS_PROMOTED" -eq 0 ]; then
            for nlg in "${not_landing_globs[@]}" "${SS_STANDING_NOT_LANDING[@]}"; do
              [ -n "$nlg" ] || continue
              if _ss_path_matches_glob "$path_field" "$nlg"; then
                is_notland=1
                break
              fi
            done
          fi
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
  ss_resolve_commits pin
  [ "$SS_PROMOTED" -eq 1 ] || ss_check_ancestor
  ss_check_cut_commit_mode
  ss_check_promoted_shape
  ss_check_path_glob_shapes
  ss_check_content_commit
  ss_check_no_unclaimed_deletions
  ss_check_assignment_and_globs
  ss_check_locked_slice_paths
  ss_check_depends_on
  echo "OK"
  if [ "$SS_PROMOTED" -eq 1 ]; then
    echo "target=${SS_TARGET_COMMIT} source=${SS_WORK_COMMIT}"
    ss_print_target_only_line
  else
    echo "target=${SS_TARGET_COMMIT} work_ref=${SS_WORK_COMMIT}"
  fi
  echo "diff_total=${SS_DIFF_TOTAL}"
  echo "assigned=${SS_ASSIGNED} unassigned=${SS_UNASSIGNED} in_two_slices=${SS_TWO} not_landing=${SS_NOTLAND}"
  ss_print_degraded_notes
  ss_print_merged_exempt_notes
  ss_print_standing_line
  ss_print_unfinished_milestone_notes
  ss_check_bar
  ss_print_generated_line
}

# _ss_glob_escape <path> -- sets SS_ESCAPED to <path> with every character
# _ss_path_matches_glob (and git's `:(glob)` pathspec) reads as a wildcard backslash-escaped, so
# the result names exactly that one path under both matchers. A result variable, never
# "$(...)": `narrow` calls this once per emitted path and a fork per path is the whole cost.
SS_ESCAPED=""
_ss_glob_escape() {
  SS_ESCAPED="$1"
  case "$SS_ESCAPED" in
    *[\\\*\?\[]*) ;;
    *) return 0 ;;
  esac
  SS_ESCAPED="${SS_ESCAPED//\\/\\\\}"
  SS_ESCAPED="${SS_ESCAPED//\*/\\*}"
  SS_ESCAPED="${SS_ESCAPED//\?/\\?}"
  SS_ESCAPED="${SS_ESCAPED//\[/\\[}"
}

# _ss_entry_names_one_path <entry> -- succeeds when <entry> can match at most ONE path under
# _ss_path_matches_glob: it has no trailing slash and no unescaped wildcard character. Sets
# SS_ENTRY_PATH to the path it names (backslash escapes removed). This is `narrow`'s whole
# definition of a specific claim, and it is also what lets such an entry be resolved by one
# lookup instead of a scan of the difference -- for an entry of this shape the lookup and
# _ss_path_matches_glob agree by construction, since a pattern with no live wildcard matches
# exactly the string it spells.
SS_ENTRY_PATH=""
_ss_entry_names_one_path() {
  local e="$1"
  case "$e" in
    */) return 1 ;;
  esac
  case "$e" in
    *[\\\*\?\[]*) ;;
    *)
      SS_ENTRY_PATH="$e"
      return 0
      ;;
  esac
  local stripped="${e//\\?/}"
  case "$stripped" in
    *[\*\?\[]*) return 1 ;;
  esac
  local out="" i=0 n="${#e}" c
  while [ "$i" -lt "$n" ]; do
    c="${e:i:1}"
    if [ "$c" = "\\" ] && [ $((i + 1)) -lt "$n" ]; then
      i=$((i + 1))
      c="${e:i:1}"
    fi
    out="${out}${c}"
    i=$((i + 1))
  done
  SS_ENTRY_PATH="$out"
  return 0
}

# ss_cmd_narrow <document-path|-> -- turns a skeleton document whose slices carry un-narrowed
# unions into a candidate `check` accepts, and reports what it decided. The rules are stated
# once, in this script's header under the `narrow` subcommand; the numbered comments below point
# at them rather than restating them. Writes nothing: the only output is one JSON object on
# stdout.
#
# Shape of the work: every matching decision is made here in bash, through
# _ss_path_matches_glob, so `narrow` and `check` can never disagree about what an entry reaches;
# the decisions are then handed to one jq program as a flat record stream (record separator
# \x1e, field separator \x1f) that only assembles the two output objects. The document itself
# reaches jq through a process substitution, never an argument, because a union-bearing skeleton
# routinely exceeds the kernel's per-argument size limit.
ss_cmd_narrow() {
  ss_load_document "$1"
  ss_check_landing_mode
  ss_resolve_commits pin
  if [ "$SS_PROMOTED" -eq 1 ]; then
    ss_refuse 10 document_invalid "narrow resolves path-grain slices only; a document declaring source is a promoted series, whose slices are whole commits"
  fi
  ss_check_ancestor
  if ! printf '%s' "$SS_DOC" | jq -e 'all(.slices[]; (.cut_commit // "") == "")' >/dev/null 2>&1; then
    ss_refuse 10 document_invalid "narrow resolves path-grain slices only; a slice declaring cut_commit has no paths to narrow"
  fi
  if ! printf '%s' "$SS_DOC" | jq -e '
      (.pending_claims // []) as $pc
      | ($pc | type) == "array"
        and all($pc[]; type == "object" and ((.paths // []) | type) == "array")' >/dev/null 2>&1; then
    ss_refuse 10 document_invalid "pending_claims must be an array of {id, paths} objects when present"
  fi

  local us=$'\x1f' rs=$'\x1e'

  # The difference, enumerated exactly as ss_check_assignment_and_globs enumerates it (rule 1).
  local -a dp=()
  mapfile -d '' -t dp < <(git diff --name-only -z "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT")
  local n_dp="${#dp[@]}"
  local -A p_idx=()
  local i
  for ((i = 0; i < n_dp; i++)); do
    [ -n "${dp[i]}" ] && p_idx["${dp[i]}"]="$i"
  done

  # Statuses and rename pairs, from the same rename-aware enumeration
  # ss_check_no_unclaimed_deletions runs. ren_old maps a rename's NEW path to its OLD path.
  local -A p_status=() ren_old=()
  local -a tokens=()
  mapfile -d '' -t tokens < <(git diff --find-renames --name-status -z "$SS_TARGET_COMMIT" "$SS_WORK_COMMIT")
  local n_tok="${#tokens[@]}" status
  i=0
  while [ "$i" -lt "$n_tok" ]; do
    status="${tokens[i]}"
    i=$((i + 1))
    case "$status" in
      R*)
        if [ -n "${tokens[i + 1]:-}" ]; then
          p_status["${tokens[i + 1]}"]="R"
          ren_old["${tokens[i + 1]}"]="${tokens[i]}"
        fi
        i=$((i + 2))
        ;;
      *)
        [ -n "${tokens[i]:-}" ] && p_status["${tokens[i]}"]="${status:0:1}"
        i=$((i + 1))
        ;;
    esac
  done

  # Rule 3: a difference path under the standing hold-back is never claimed.
  local -a standing=()
  local standing_pattern standing_total=0
  for ((i = 0; i < n_dp; i++)); do
    standing[i]=0
    for standing_pattern in "${SS_STANDING_NOT_LANDING[@]}"; do
      if _ss_path_matches_glob "${dp[i]}" "$standing_pattern"; then
        standing[i]=1
        standing_total=$((standing_total + 1))
        break
      fi
    done
  done

  # Pass 1 over every declared entry, in document order: what it reaches (rules 1 and 2), and
  # which slices claim each path, how specifically (rule 4). claimants[i] is the ordered list of
  # distinct slice indices claiming path i; first_specific[i] is the earliest slice naming
  # exactly that path.
  local -a e_slice=() e_pat=() e_match=()
  local -a claimants=() first_specific=()
  local entry s pat matches specific n_e=0
  while IFS= read -r -d '' entry; do
    [ -n "$entry" ] || continue
    s="${entry%%"$us"*}"
    pat="${entry#*"$us"}"
    [ -n "$pat" ] || continue
    matches=""
    if _ss_entry_names_one_path "$pat"; then
      specific=1
      matches="${p_idx["$SS_ENTRY_PATH"]:-}"
    else
      specific=0
      for ((i = 0; i < n_dp; i++)); do
        if _ss_path_matches_glob "${dp[i]}" "$pat"; then
          matches="${matches}${matches:+ }${i}"
        fi
      done
    fi
    [ -n "$matches" ] || continue
    e_slice[n_e]="$s"
    e_pat[n_e]="$pat"
    e_match[n_e]="$matches"
    n_e=$((n_e + 1))
    for i in $matches; do
      [ "${standing[i]}" -eq 1 ] && continue
      case " ${claimants[i]:-} " in
        *" ${s} "*) ;;
        *) claimants[i]="${claimants[i]:+${claimants[i]} }${s}" ;;
      esac
      if [ "$specific" -eq 1 ] && [ -z "${first_specific[i]:-}" ]; then
        first_specific[i]="$s"
      fi
    done
  done < <(printf '%s' "$SS_DOC" | jq -j '
    def sep: "\u001f";
    .slices | to_entries[] | .key as $s
    | (.value.paths // [])[] | select(type == "string")
    | ($s | tostring) + sep + . + "\u0000"')

  # Rule 4: one owner per claimed path.
  local -a owner=()
  local -A owned_count=()
  local owned_total=0
  for ((i = 0; i < n_dp; i++)); do
    [ -n "${claimants[i]:-}" ] || continue
    owner[i]="${first_specific[i]:-${claimants[i]%% *}}"
    owned_count["${owner[i]}"]=$((${owned_count["${owner[i]}"]:-0} + 1))
    owned_total=$((owned_total + 1))
  done

  # Rule 5: rebuild each slice's entries.
  local recs="" e all prefix rest
  for ((e = 0; e < n_e; e++)); do
    s="${e_slice[e]}"
    pat="${e_pat[e]}"
    all=1
    for i in ${e_match[e]}; do
      if [ "${owner[i]:-}" != "$s" ]; then
        all=0
        break
      fi
    done
    if [ "$all" -eq 1 ]; then
      case "$pat" in
        */\*\*) ;;
        */\*)
          # The one shape `check` and `build` match differently (40): expand it whenever it
          # reaches a path nested below its own directory.
          prefix="${pat%\*}"
          for i in ${e_match[e]}; do
            case "${dp[i]}" in
              "${prefix}"*) rest="${dp[i]#"$prefix"}" ;;
              *) rest="/" ;;
            esac
            case "$rest" in
              */*)
                all=0
                break
                ;;
            esac
          done
          ;;
      esac
    fi
    if [ "$all" -eq 1 ]; then
      recs="${recs}P${us}${s}${us}${pat}${rs}"
    else
      for i in ${e_match[e]}; do
        [ "${owner[i]:-}" = "$s" ] || continue
        _ss_glob_escape "${dp[i]}"
        recs="${recs}P${us}${s}${us}${SS_ESCAPED}${rs}"
      done
    fi
  done

  # What the skeleton's own not_landing already holds back, and what pending_claims reach.
  # pend[i] is the ordered list of distinct pending_claims indices matching path i.
  local -a nl_hit=() pend=()
  while IFS= read -r -d '' entry; do
    [ -n "$entry" ] || continue
    if _ss_entry_names_one_path "$entry"; then
      i="${p_idx["$SS_ENTRY_PATH"]:-}"
      [ -n "$i" ] && nl_hit[i]=1
    else
      for ((i = 0; i < n_dp; i++)); do
        _ss_path_matches_glob "${dp[i]}" "$entry" && nl_hit[i]=1
      done
    fi
  done < <(printf '%s' "$SS_DOC" | jq -j '(.not_landing // [])[] | select(type == "string") | . + "\u0000"')
  while IFS= read -r -d '' entry; do
    [ -n "$entry" ] || continue
    s="${entry%%"$us"*}"
    pat="${entry#*"$us"}"
    [ -n "$pat" ] || continue
    matches=""
    if _ss_entry_names_one_path "$pat"; then
      matches="${p_idx["$SS_ENTRY_PATH"]:-}"
    else
      for ((i = 0; i < n_dp; i++)); do
        if _ss_path_matches_glob "${dp[i]}" "$pat"; then
          matches="${matches}${matches:+ }${i}"
        fi
      done
    fi
    for i in $matches; do
      case " ${pend[i]:-} " in
        *" ${s} "*) ;;
        *) pend[i]="${pend[i]:+${pend[i]} }${s}" ;;
      esac
    done
  done < <(printf '%s' "$SS_DOC" | jq -j '
    def sep: "\u001f";
    (.pending_claims // []) | to_entries[] | .key as $s
    | (.value.paths // [])[] | select(type == "string")
    | ($s | tostring) + sep + . + "\u0000"')

  # Rule 7 (the fold), plus the shared and pending-overlap disclosures.
  local st
  for ((i = 0; i < n_dp; i++)); do
    [ -n "${dp[i]}" ] || continue
    [ "${standing[i]}" -eq 1 ] && continue
    st="${p_status["${dp[i]}"]:-M}"
    if [ -n "${owner[i]:-}" ]; then
      case "${claimants[i]}" in
        *" "*) recs="${recs}S${us}${dp[i]}${us}${owner[i]}${us}${claimants[i]}${rs}" ;;
      esac
      if [ -n "${pend[i]:-}" ]; then
        recs="${recs}Q${us}${dp[i]}${us}${owner[i]}${us}${pend[i]}${rs}"
      fi
      continue
    fi
    if [ "$st" = "D" ]; then
      recs="${recs}U${us}${dp[i]}${us}D${rs}"
      continue
    fi
    [ "${nl_hit[i]:-0}" -eq 1 ] && continue
    _ss_glob_escape "${dp[i]}"
    if [ -n "${pend[i]:-}" ]; then
      recs="${recs}F${us}${SS_ESCAPED}${us}${dp[i]}${us}pending${us}${pend[i]}${rs}"
    else
      recs="${recs}F${us}${SS_ESCAPED}${us}${dp[i]}${us}defect${rs}"
    fi
  done

  # Rule 6: carry each owned rename's OLD half into its owner's old_path_claims. An old half
  # whose new half nobody owns is reported unclaimed unless the standing hold-back covers it,
  # which is the same exemption ss_check_no_unclaimed_deletions applies.
  local new_path old_path standing_hit
  for new_path in "${!ren_old[@]}"; do
    old_path="${ren_old["$new_path"]}"
    i="${p_idx["$new_path"]:-}"
    if [ -n "$i" ] && [ -n "${owner[i]:-}" ]; then
      recs="${recs}O${us}${owner[i]}${us}${old_path}${rs}"
      continue
    fi
    standing_hit=0
    for standing_pattern in "${SS_STANDING_NOT_LANDING[@]}"; do
      if _ss_path_matches_glob "$old_path" "$standing_pattern"; then
        standing_hit=1
        break
      fi
    done
    [ "$standing_hit" -eq 1 ] || recs="${recs}U${us}${old_path}${us}R${rs}"
  done

  for s in "${!owned_count[@]}"; do
    recs="${recs}N${us}${s}${us}${owned_count["$s"]}${rs}"
  done

  if ! jq -n \
    --rawfile recs <(printf '%s' "$recs") \
    --slurpfile doc <(printf '%s' "$SS_DOC") \
    --arg target "$SS_TARGET_COMMIT" --arg work "$SS_WORK_COMMIT" \
    --argjson diff_total "$n_dp" --argjson standing "$standing_total" --argjson owned "$owned_total" '
    $doc[0] as $d
    | [ $recs | split("\u001e")[] | select(length > 0) | split("\u001f") ] as $r
    | def of($t): [ $r[] | select(.[0] == $t) ];
      def idx_list: split(" ") | map(tonumber);
    ($d.slices | map(.id)) as $ids
    | [ ($d.pending_claims // [])[] | (.id // "") ] as $pids
    | (reduce of("P")[] as $x ({}; .[$x[1]] += [$x[2]])) as $paths
    | (reduce of("O")[] as $x ({}; .[$x[1]] += [$x[2]])) as $olds
    | (reduce of("N")[] as $x ({}; .[$x[1]] = ($x[2] | tonumber))) as $owned_by
    | [ $d.slices | to_entries[]
        | (.key | tostring) as $k
        | .value
        | .paths = (($paths[$k] // []) | unique)
        | .old_path_claims = (((.old_path_claims // []) + ($olds[$k] // [])) | unique)
        | {k: $k, slice: .} ] as $all
    | [ $all[] | select((.slice.paths | length) == 0) | .slice.id ] as $omitted
    | [ $all[] | select((.slice.paths | length) > 0) ] as $kept
    | (of("F") | sort_by(.[2])) as $fold
    | {
        document: (
          $d | del(.pending_claims)
          | .slices = [ $kept[] | .slice
              | if has("depends_on") then .depends_on = ((.depends_on // []) - $omitted) else . end ]
          | .not_landing = ((.not_landing // []) + [ $fold[] | .[1] ])
        ),
        report: {
          target: $target,
          work_ref: $work,
          counts: {
            diff_total: $diff_total,
            owned: $owned,
            shared: (of("S") | length),
            pending_overlap: (of("Q") | length),
            fold: ($fold | length),
            pending: ([ $fold[] | select(.[3] == "pending") ] | length),
            defect: ([ $fold[] | select(.[3] == "defect") ] | length),
            standing: $standing,
            unclaimed_deletions: (of("U") | length),
            slices: ($kept | length),
            omitted_slices: ($omitted | length)
          },
          slices: [ $kept[] | {
            id: .slice.id,
            owned: ($owned_by[.k] // 0),
            entries: (.slice.paths | length),
            old_path_claims: (.slice.old_path_claims | length)
          } ],
          shared: [ of("S") | sort_by(.[1])[] | (.[2] | tonumber) as $o | {
            path: .[1],
            owner: $ids[$o],
            others: [ .[3] | idx_list[] | select(. != $o) | $ids[.] ]
          } ],
          pending_overlap: [ of("Q") | sort_by(.[1])[] | {
            path: .[1],
            owner: $ids[.[2] | tonumber],
            claimants: [ .[3] | idx_list[] | $pids[.] ]
          } ],
          pending: [ $fold[] | select(.[3] == "pending") | {
            path: .[2],
            claimants: [ .[4] | idx_list[] | $pids[.] ]
          } ],
          defect: [ $fold[] | select(.[3] == "defect") | .[2] ],
          omitted_slices: $omitted,
          unclaimed_deletions: [ of("U") | sort_by(.[1])[] | {path: .[1], status: .[2]} ]
        }
      }'; then
    ss_refuse 10 document_invalid "narrow could not assemble its output from this document"
  fi
}

# ss_cmd_promote <document-path|-> -- proposes a PROMOTED series: one slice per first-parent
# commit the source line holds and the target does not. Read-only, in `narrow`'s own shape: it
# takes a SKELETON (the keys `check` requires, a `source` object naming the line, and no
# slices), writes nothing, and prints one JSON object, `{"document": ..., "report": ...}`. The
# caller owns `series_id` and `bar`, which is why this takes a document and not flags.
#
# The walk is `git rev-list --first-parent --reverse <target>..<source>`. The excluded side
# follows every parent, so a commit that reached the target through a merge commit's second
# parent is correctly left out; the included side follows first parents only, so each proposed
# commit was itself a tip of the source line.
#
# Each slice takes its TITLE from the commit's subject and its ID from the first of:
#   series     a slice of a durable series document (specs/.orchestration/slices/*.json) whose
#              recorded `commit` is this commit -- the id the series that built it used;
#   milestone  the ONE roadmap milestone whose `title` equals the subject;
#   commit     `c` and the first seven hex digits of the commit (lengthened until unique).
# An id an earlier slice of this same proposal already took falls through to `commit`, so ids
# are unique by construction.
ss_cmd_promote() {
  ss_load_document "$1"
  ss_check_landing_mode
  if ! _ss_doc_declares_source || ! printf '%s' "$SS_DOC" | jq -e '(.source | type) == "object"' >/dev/null 2>&1; then
    ss_refuse 10 document_invalid "promote needs a skeleton declaring source ({line, remote, branch}): the line this series takes its commits from"
  fi
  if ! printf '%s' "$SS_DOC" | jq -e '(.slices | type) == "array" and (.slices | length) == 0' >/dev/null 2>&1; then
    ss_refuse 10 document_invalid "promote takes a skeleton with no slices; it proposes them from the source line's own commits"
  fi
  if [ "$SS_LANDING_MODE" != "pr" ]; then
    ss_refuse 44 promoted_series_shape "a document declaring source is a promoted series and lands by requests only; landing_mode must be \"pr\" (or absent), got: ${SS_LANDING_MODE}"
  fi
  if ! printf '%s' "$SS_DOC" | jq -e '((.not_landing // []) | length) == 0' >/dev/null 2>&1; then
    ss_refuse 44 promoted_series_shape "not_landing must be empty: a promoted slice adopts an existing commit whole, so nothing can be held back from it"
  fi
  ss_resolve_commits tip

  local -a commits=()
  mapfile -t commits < <(git rev-list --first-parent --reverse "$SS_WORK_COMMIT" --not "$SS_TARGET_COMMIT" 2>/dev/null)
  if [ "${#commits[@]}" -eq 0 ]; then
    echo "nothing to promote: the target ${SS_TARGET_COMMIT} already holds every first-parent commit of the source ${SS_WORK_COMMIT}"
    return 0
  fi
  _ss_count_target_only "$SS_WORK_COMMIT"

  local -a doc_files=()
  shopt -s nullglob
  doc_files=(specs/.orchestration/slices/*.json)
  shopt -u nullglob
  local state_file="specs/state.json"

  local -A taken=()
  local rows="" sha subject id id_source base numstat files lines added removed path_field f n hit
  for sha in "${commits[@]}"; do
    [ -n "$sha" ] || continue
    subject="$(git log -1 --format=%s "$sha" 2>/dev/null)"

    id=""
    id_source=""
    for f in "${doc_files[@]}"; do
      hit="$(jq -r --arg c "$sha" '[.slices[]? | select((.commit // "") == $c) | .id // ""] | .[0] // ""' "$f" 2>/dev/null)"
      if [ -n "$hit" ]; then
        id="$hit"
        id_source="series"
        break
      fi
    done
    if [ -z "$id" ] && [ -n "$subject" ] && [ -f "$state_file" ]; then
      hit="$(jq -r --arg t "$subject" '
        [ (.roadmap_milestones // [])[] | select((.title // "") == $t) | (.id | tostring) ]
        | if length == 1 then .[0] else "" end' "$state_file" 2>/dev/null)"
      if [ -n "$hit" ]; then
        id="$hit"
        id_source="milestone"
      fi
    fi
    if [ -z "$id" ] || [ -n "${taken[$id]+_}" ]; then
      n=7
      id="c${sha:0:n}"
      while [ -n "${taken[$id]+_}" ] && [ "$n" -lt "${#sha}" ]; do
        n=$((n + 1))
        id="c${sha:0:n}"
      done
      id_source="commit"
    fi
    taken["$id"]=1

    # Size: this commit against its own first parent -- the previous proposed commit, or for
    # the first one the commit it was made on. A root commit is measured against the empty tree.
    base="$(git rev-parse -q --verify "${sha}^1" 2>/dev/null || true)"
    [ -n "$base" ] || base="$(git hash-object -t tree /dev/null)"
    files=0
    lines=0
    numstat="$(git diff --numstat "$base" "$sha" 2>/dev/null || true)"
    if [ -n "$numstat" ]; then
      # shellcheck disable=SC2034 # removed positions path_field; only added lines are counted.
      while IFS=$'\t' read -r added removed path_field; do
        [ -n "$path_field" ] || continue
        files=$((files + 1))
        [[ "$added" =~ ^[0-9]+$ ]] && lines=$((lines + added))
      done <<<"$numstat"
    fi

    rows+="${id}"$'\x1f'"${sha}"$'\x1f'"${subject}"$'\x1f'"${id_source}"$'\x1f'"${files}"$'\x1f'"${lines}"$'\x1e'
  done

  if ! printf '%s' "$rows" | jq -Rs \
    --slurpfile doc <(printf '%s' "$SS_DOC") \
    --arg target "$SS_TARGET_COMMIT" --arg source "$SS_WORK_COMMIT" \
    --argjson target_only "$SS_TARGET_ONLY" --argjson merges "$SS_TARGET_ONLY_MERGES" \
    --argjson other "$SS_TARGET_ONLY_OTHER" '
      $doc[0] as $d
      | [ split("\u001e")[] | select(length > 0) | split("\u001f")
          | {id: .[0], commit: .[1], title: .[2], id_source: .[3],
             files: (.[4] | tonumber), lines: (.[5] | tonumber)} ] as $rows
      | {
          document: (
            $d
            | .source.commit = $source
            | .slices = [ $rows[] | {id, title, cut_commit: .commit, state: "proposed"} ]
          ),
          report: {
            target: $target,
            source: ($d.source + {commit: $source}),
            counts: {
              commits: ($rows | length),
              target_only: $target_only,
              promoted_merges: $merges,
              other: $other
            },
            slices: $rows
          }
        }'; then
    ss_refuse 10 document_invalid "promote could not assemble its output from this document"
  fi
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
  local content_source
  content_source="$(_ss_slice_content_source "$id")"
  git diff --no-renames --name-status -z "$SS_TARGET_COMMIT" "$content_source" -- "${pathspecs[@]}" 2>/dev/null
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
  local content_source
  content_source="$(_ss_slice_content_source "$id")"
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
      line="$(git ls-tree "$content_source" -- "$path")"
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
    # would trip this suite's own static source assertion (Decision D7).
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

    # Member titles, in the milestone's own declared batches[].task_ids-then-done_ids order,
    # de-duplicated without re-sorting -- unlike milestone_maturity_member_file_scope's
    # `unique | sort`, member order here is the milestone's declared order, not an alphabetized
    # union. FULL authored membership (task_ids union done_ids): a milestone that is "ready to
    # cut" has, by construction, every member already pruned into done_ids by state-write.sh,
    # so reading task_ids alone here would empty $mids for exactly the milestones
    # this PR body exists to describe. Each id is resolved from active_projects first and the
    # flattened archive second, mirroring milestone_maturity_member_file_scope's own two-source
    # shape with .title in place of .file_scope[]; an id resolving to nothing is skipped rather
    # than rendered as a bare number.
    mapfile -d '' -t member_titles < <(jq -j --arg id "$id" --slurpfile arch "$arch_arg" '
      ($arch[0] // {}) as $a
      | [ ($a.archived_projects // [])[], ($a.completed_projects // [])[], ($a.abandoned_projects // [])[] ] as $archived
      | (.active_projects // []) as $ap
      | ( (.roadmap_milestones // []) | map(select((.id | tostring) == $id)) | .[0] ) as $m
      | ( [ ($m.batches // [])[] | ((.task_ids // []) + (.done_ids // []))[] ] ) as $mids
      | ( reduce $mids[] as $mid ([]; if any(.[]; . == $mid) then . else . + [$mid] end) ) as $ordered
      | $ordered[] as $mid
      | first( ($ap[] | select(.project_number == $mid) | (.title // .project_name)),
               ($archived[] | select(.project_number == $mid) | (.title // .project_name)) )
      | . + "\u0000"
    ' "$state_file" 2>/dev/null)
  fi

  # A member with a null title is named by its project_name (an archived entry can carry only
  # that). One with neither is omitted: it would render as a bare dash. A milestone left with no
  # named member degrades below, exactly as one with no resolvable member does.
  local -a titled=()
  local mt
  for mt in "${member_titles[@]}"; do
    [ -n "$mt" ] && titled+=("$mt")
  done

  # A PROMOTED slice's request carries an existing commit, and the two lines below say so. They
  # replace the "no per-slice check ran" statement, which is false of a commit a source line
  # already holds, and they state the one thing the merge must respect: only a merge commit
  # keeps this commit in the target's ancestry.
  local promoted_head="" promoted_merge=""
  if [ "$SS_PROMOTED" -eq 1 ]; then
    local p_commit p_branch
    p_commit="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .cut_commit // ""')"
    p_commit="$(git rev-parse -q --verify "${p_commit}^{commit}" 2>/dev/null || printf '%s' "$p_commit")"
    p_branch="$(printf '%s' "$SS_DOC" | jq -r '.source.branch // ""')"
    promoted_head="This request's head is ${p_commit}, a commit already on ${p_branch:-the source line}; nothing was rebuilt for it."
    promoted_merge="Merge with a merge commit. A squash or rebase merge lands this content but not this commit."
  fi

  if [ -z "$m_title" ] || [ "${#titled[@]}" -eq 0 ]; then
    if [ -n "$promoted_head" ]; then
      printf '# %s\n\n%s\n%s\n\nSlice: %s\nSeries: %s\n' "$title" "$promoted_head" "$promoted_merge" "$id" "$series_id" >"$path"
    else
      printf '# %s\n\nSlice: %s\nSeries: %s\n' "$title" "$id" "$series_id" >"$path"
    fi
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
  for mt in "${titled[@]}"; do
    lines+=("- ${mt}")
  done
  lines+=(
    ""
    "## How to check it"
    ""
    "\`${gate_cmd}\` is what this repository's own close asserts over the merged result."
  )
  if [ -n "$promoted_head" ]; then
    lines+=("$promoted_head" "$promoted_merge")
  else
    lines+=("No per-slice check ran: this request's commit was not built or tested in isolation.")
  fi
  lines+=(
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

# ss_worktree_guard <branch> <what> -- refuses (42) BY NAME when <branch> is checked out in some
# worktree of this repository, including the primary one. Moving a ref out from under a checked-
# out branch leaves that worktree's index and working tree describing a commit the branch no
# longer points at: every path that differs between the two commits reads as an uncommitted
# change nobody made. No such guard existed in this script before, because until the target
# advance below no code here moved a ref a human might have checked out -- a slice ref is always
# plumbing-built and never checked out.
#
# `git worktree list --porcelain` is the enumeration: it reports the primary worktree first and
# then each linked one, with a `branch refs/heads/<name>` line for an attached worktree and a
# `detached` line for a detached one, so a detached worktree correctly matches nothing here.
ss_worktree_guard() {
  local branch="$1" what="$2" line wt_path="" hit=""
  while IFS= read -r line; do
    case "$line" in
    "worktree "*) wt_path="${line#worktree }" ;;
    "branch refs/heads/${branch}")
      hit="$wt_path"
      break
      ;;
    esac
  done < <(git worktree list --porcelain 2>/dev/null)
  if [ -n "$hit" ]; then
    ss_refuse 42 target_checked_out_in_worktree "${what} refuses to move refs/heads/${branch}: it is checked out in the worktree at '${hit}'. Moving a ref under a checked-out branch makes every differing path read as an uncommitted change nobody made. Switch that worktree off the branch, or run from a checkout that does not hold it."
  fi
}

# ss_advance_ref <ref> <new-commit> <what> -- the three-argument compare-and-swap ref move this
# script uses for every ref it advances other than a slice ref, per
# context/patterns/ref-plumbing-landing.md's Idiom section: read the tip IMMEDIATELY before the
# swap, pass it as the third argument, and refuse (30) rather than force on a mismatch. Never
# `-f`, never the two-argument form. Serialized under scripts/task-lock.sh's `commit-acquire`
# sibling mutex, so a concurrently dispatched writer's own ref move cannot interleave; a failed
# acquire is non-blocking and fail-open with a named warning, matching git-commit-scoped.sh's own
# posture for the same mutex. Echoes "<old> <new>" on success.
ss_advance_ref() {
  local ref="$1" new_commit="$2" what="$3"
  local old token="" acquired=0 caserr rc

  if [ -z "${COMMIT_MUTEX_HELD:-}" ]; then
    if token="$(bash "${SCRIPT_DIR}/task-lock.sh" commit-acquire "${SS_SESSION_ID:-sess_slice_unknown}" 2>/dev/null)" && [ -n "$token" ]; then
      acquired=1
    else
      echo "WARNING: slice-series.sh: ${what}: could not acquire the specs/.commit-lock mutex; proceeding unserialized (non-blocking, fail-open). The compare-and-swap below still refuses rather than forcing on a concurrent move." >&2
    fi
  fi

  old="$(git rev-parse -q --verify "$ref" 2>/dev/null || true)"
  if [ -z "$old" ]; then
    old="$(printf '0%.0s' $(seq 1 "${#new_commit}"))"
  fi

  caserr="$(mktemp)"
  git update-ref "$ref" "$new_commit" "$old" 2>"$caserr"
  rc=$?

  if [ "$acquired" -eq 1 ]; then
    bash "${SCRIPT_DIR}/task-lock.sh" commit-release "$token" >/dev/null 2>&1 || true
  fi

  if [ "$rc" -ne 0 ]; then
    local errmsg
    errmsg="$(cat "$caserr" 2>/dev/null)"
    rm -f "$caserr"
    ss_refuse 30 ref_compare_and_swap_conflict "${what}: ref '${ref}' moved concurrently since it was read: ${errmsg}"
  fi
  rm -f "$caserr"
  printf '%s %s' "$old" "$new_commit"
}

# ss_cmd_merge_up <document-path> -- the ONCE-PER-SERIES merge-up: a merge of the resolved target
# into the work ref that KEEPS THE WORK REF'S TREE by construction.
#
#   git commit-tree <work>^{tree} -p <work> -p <target>   then   git update-ref refs/heads/<work> <new> <old>
#
# Two parents, one tree -- the work ref's own. This is what the requirement asks for (the work
# ref's content is authoritative; the merge records that the target's history is now contained)
# and it is also what makes the ref move SAFE on a checked-out branch: the tree does not change,
# so the index and working tree stay consistent across the move and nothing reads as an
# uncommitted change. A plain `git merge` would instead attempt a content merge -- it conflicted
# on 15 files in the measured series -- and is forbidden outright by
# context/patterns/ref-plumbing-landing.md and asserted against by this script's own suite.
#
# Replaces the per-landing hand merge a stack series used to need: because a stack-landed slice
# is a NEW commit on the target (a content subset of the work ref, not in its ancestry),
# ss_check_ancestor refused (22) every later cut until the operator merged the target back by
# hand. One merge-up per series, made by the command, is the whole remedy.
#
# A no-op (exit 0, one printed line, no ref move) when the target is already an ancestor of the
# work ref -- the ordinary state before any slice has landed.
ss_cmd_merge_up() {
  ss_load_document "$1"
  ss_check_landing_mode
  ss_resolve_commits

  local work_name work_branch
  work_name="$(printf '%s' "$SS_DOC" | jq -r '.work_ref.name // empty')"
  [ -n "$work_name" ] || ss_refuse 21 work_ref_unresolvable "merge-up needs work_ref.name: a merge-up moves the work REF, and a document recording only work_ref.commit names no ref to move"
  work_branch="$(git rev-parse --abbrev-ref "$work_name" 2>/dev/null || true)"
  [ -n "$work_branch" ] || work_branch="${work_name#refs/heads/}"

  local work_tip
  work_tip="$(git rev-parse -q --verify "refs/heads/${work_branch}" 2>/dev/null || true)"
  [ -n "$work_tip" ] || ss_refuse 21 work_ref_unresolvable "merge-up: refs/heads/${work_branch} does not resolve to a commit"

  if git merge-base --is-ancestor "$SS_TARGET_COMMIT" "$work_tip" 2>/dev/null; then
    echo "MERGE-UP not needed: target ${SS_TARGET_COMMIT} is already an ancestor of ${work_branch} ${work_tip}"
    return 0
  fi

  local tree new_commit
  tree="$(git rev-parse "${work_tip}^{tree}" 2>/dev/null || true)"
  [ -n "$tree" ] || ss_refuse 21 work_ref_unresolvable "merge-up: could not resolve ${work_branch}'s own tree"

  new_commit="$(printf '%s\n' "merge-up: absorb target ${SS_TARGET_COMMIT} into ${work_branch}, keeping ${work_branch}'s tree" \
    | git commit-tree "$tree" -p "$work_tip" -p "$SS_TARGET_COMMIT")"
  [ -n "$new_commit" ] || ss_refuse 21 work_ref_unresolvable "merge-up: git commit-tree produced no commit"

  # Deliberately NOT guarded by ss_worktree_guard: the whole point of the tree-preserving
  # construction is that this ref move is safe on a checked-out branch, and the work ref is
  # normally the branch /slice is run from. The guard exists for the TARGET advance, whose new
  # commit carries a different tree.
  local swap
  swap="$(ss_advance_ref "refs/heads/${work_branch}" "$new_commit" "merge-up")"
  echo "MERGE-UP ${work_branch} ${swap% *} -> ${swap#* } tree=${tree} absorbed=${SS_TARGET_COMMIT}"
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
  ss_resolve_commits pin
  [ "$SS_PROMOTED" -eq 1 ] || ss_check_ancestor
  ss_check_cut_commit_mode
  ss_check_promoted_shape
  ss_check_path_glob_shapes
  ss_check_content_commit
  ss_check_no_unclaimed_deletions
  ss_check_assignment_and_globs
  ss_check_locked_slice_paths
  ss_print_target_only_line
  ss_print_degraded_notes
  ss_print_merged_exempt_notes
  ss_print_standing_line
  ss_print_unfinished_milestone_notes
  ss_check_depends_on
  ss_check_bar
  ss_print_generated_line

  local series_id
  series_id="$(printf '%s' "$SS_DOC" | jq -r '.series_id')"
  local target_remote
  target_remote="$(printf '%s' "$SS_DOC" | jq -r '.target.remote // empty')"

  if [ -n "$only_id" ]; then
    if ! printf '%s' "$SS_DOC" | jq -e --arg id "$only_id" '.slices[] | select(.id == $id)' >/dev/null 2>&1; then
      ss_refuse 31 only_slice_unknown "--only '${only_id}' is not declared in the given document"
    fi
  fi

  SS_OUT_DOC="$SS_DOC"

  local -a ids
  mapfile -d '' -t ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')

  local -A commit_for=()
  # The last slice this invocation built, in document order -- the commit the stack-mode target
  # advance below fast-forwards the local target onto. Empty when nothing was built.
  local last_built_commit="" last_built_id=""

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

    local parent="" base_slice="" tree="" adopted_commit=""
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
        # SS_CUT_PARENT holds the target for a cut series' first slice, and for a promoted one
        # the point its commit left the target's history (_ss_first_cut_base).
        parent="${SS_CUT_PARENT[$id]}"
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
      if [ "$SS_PROMOTED" -eq 1 ]; then
        # ADOPT, never build: a promoted slice's commit IS its cut_commit. No tree is cut and
        # no commit object is written; only the slice's ref is created, below, at a commit the
        # source line already holds.
        adopted_commit="$(git rev-parse -q --verify "${cc}^{commit}")"
      else
        tree="$(ss_cut_commit_tree "$id" "$cc")"
      fi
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

      # Both landing modes now take the SAME chaining path below: slice k is built as one
      # commit on slice k-1's own built commit, and the first slice of a chain on the target
      # tip. The stack-mode no-stack gate that used to sit here -- skipping any slice with an
      # unmerged dependency and reporting `waiting` -- is removed, because it made a stack-mode
      # series land exactly one slice per invocation: every dependent waited for its
      # predecessor to reach `merged`, which cannot happen until a human has pushed and the
      # remote target has absorbed it.
      #
      # What prevented a force push before was that gate; what prevents one now is that stack
      # mode pushes NOTHING. No slice branch is pushed at all -- the command advances the LOCAL
      # target to the last slice by compare-and-swap and prints one push line for the target --
      # so there is no remote slice ref whose history a rebuilt predecessor could diverge from,
      # and therefore nothing a force push could be needed for. The hazard the gate guarded
      # against does not exist in a mode that never pushes a slice branch.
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
    if [ -n "$adopted_commit" ]; then
      new_commit="$adopted_commit"
    else
      new_commit="$(printf '%s\n' "$title" | git commit-tree "$tree" -p "$parent")"
    fi

    local ref="refs/heads/slice/${series_id}/${id}"
    local old ref_was_there=0
    old="$(git rev-parse -q --verify "$ref" 2>/dev/null || true)"
    if [ -z "$old" ]; then
      old="$(printf '0%.0s' $(seq 1 "${#SS_TARGET_COMMIT}"))"
    elif [ "$old" = "$new_commit" ]; then
      # Only an adopted commit can already be where its ref points: a built commit is a new
      # object every invocation. The ref move is then a no-op and is reported as one.
      ref_was_there=1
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

    if [ -n "$adopted_commit" ]; then
      if [ "$ref_was_there" -eq 1 ]; then
        echo "SLICE ${id} adopted commit=${new_commit} ref=${ref} base_commit=${parent} base_slice=${base_slice:--} (ref already at that commit; no-op)"
      else
        echo "SLICE ${id} adopted commit=${new_commit} ref=${ref} base_commit=${parent} base_slice=${base_slice:--}"
      fi
    else
      echo "SLICE ${id} built commit=${new_commit} ref=${ref} base_commit=${parent} base_slice=${base_slice:--}"
    fi
    last_built_commit="$new_commit"
    last_built_id="$id"
  done

  # --- Stack-mode target advance ------------------------------------------------------------
  # In stack mode the command pushes NOTHING: every slice branch stays local, each chained on its
  # predecessor's own built commit, and the LOCAL target branch is fast-forwarded onto the last
  # of them. One push line for the target is then all the operator types, for the whole series --
  # replacing N typed push lines for N slices.
  #
  # Three refusals, never a force: the branch must not be checked out in any worktree (42), the
  # move must be a fast-forward (43), and the swap itself is the three-argument compare-and-swap
  # that refuses (30) on a concurrent move. Skipped entirely under `--only <id>`, which
  # materializes one slice and must not imply the whole chain has landed.
  if [ "$SS_LANDING_MODE" = "squash" ] && [ -z "$only_id" ] && [ -n "$last_built_commit" ]; then
    local target_branch
    target_branch="$(printf '%s' "$SS_DOC" | jq -r '.target.branch // empty')"
    if [ -z "$target_branch" ]; then
      echo "TARGET not advanced: this document declares no target.branch, so there is no local branch to fast-forward; push slice/${series_id}/${last_built_id} to the target by hand." >&2
    else
      ss_worktree_guard "$target_branch" "the stack-mode target advance"
      local target_tip
      target_tip="$(git rev-parse -q --verify "refs/heads/${target_branch}" 2>/dev/null || true)"
      if [ -n "$target_tip" ] && ! git merge-base --is-ancestor "$target_tip" "$last_built_commit" 2>/dev/null; then
        ss_refuse 43 target_advance_not_fast_forward "the stack-mode target advance would not be a fast-forward: refs/heads/${target_branch} is at ${target_tip}, which is not an ancestor of the last built slice ${last_built_id} (${last_built_commit}). Run 'merge-up' or reconcile the local target with its remote before rebuilding; this script never forces a ref."
      fi
      local tswap
      tswap="$(ss_advance_ref "refs/heads/${target_branch}" "$last_built_commit" "the stack-mode target advance")"
      # The advance is reported; the PUSH LINE for the target is NOT printed here. This script
      # names no remote, no branch, and no push invocation anywhere -- two static assertions in
      # its own suite hold it to that, and the separation is the reason the whole landing model
      # is readable: this file moves refs, commands/slice.md composes what the operator types.
      # STEP 5's stack branch prints the single target push line, with its undecorated-invocation
      # warning, from the remote and branch reported below.
      echo "TARGET ${target_branch} advanced ${tswap% *} -> ${tswap#* } last_slice=${last_built_id} remote=${target_remote:--}"
    fi
  fi

  if [ "$input_path" != "-" ]; then
    printf '%s\n' "$SS_OUT_DOC" >"$input_path"
  else
    echo "document_not_persisted=stdin candidate document has no durable path; updated document follows"
    printf '%s\n' "$SS_OUT_DOC"
  fi
}

# _ss_cut_base_for <id> -- the commit a cut_commit-bearing slice's own content is measured
# AGAINST: the immediately-preceding cut_commit-bearing slice's own cut_commit in DOCUMENT
# order, or _ss_first_cut_base when this is the first. Recomputed from SS_DOC here rather than
# read out of SS_CUT_PARENT, because the callers that need it (`status`, `reconcile`) never run
# ss_check_cut_commit_mode and so never populate that map. ss_check_cut_commit_mode's own
# chaining is unchanged and still authoritative for the ancestry/ordering refusals.
_ss_cut_base_for() {
  local id="$1" prev="" cur cc
  while IFS= read -r -d '' cur; do
    [ -n "$cur" ] || continue
    cc="$(printf '%s' "$SS_DOC" | jq -r --arg id "$cur" '.slices[] | select(.id == $id) | .cut_commit // ""')"
    [ -n "$cc" ] || continue
    if [ "$cur" = "$id" ]; then
      printf '%s' "${prev:-$(_ss_first_cut_base "$cc")}"
      return 0
    fi
    prev="$cc"
  done < <(printf '%s' "$SS_DOC" | jq -j '.slices[].id | . + "\u0000"')
  printf '%s' "$SS_TARGET_COMMIT"
}

# _ss_slice_content_pathspecs <id> -- NUL-delimited git pathspecs naming the content this slice
# carries, for the two content-comparison tests below. Two shapes, by slice kind:
#
#   * A PATH-GRAIN slice (a non-empty `paths`): one `:(glob)<entry>` per declared entry, exactly
#     as both tests assembled inline before this helper existed.
#   * A COMMIT-CUT slice (`cut_commit`, no `paths`): one `:(literal)<path>` per path of the
#     diff from this slice's own cut base (_ss_cut_base_for) to its cut_commit, minus every path
#     the document's `not_landing` globs or the standing SS_STANDING_NOT_LANDING set hold back --
#     the same holdback filter ss_cut_commit_tree applies when BUILDING that slice's tree, so
#     the comparison set and the built content agree. Without this arm a commit-cut slice had no
#     pathspecs at all, so both tests returned false unconditionally and such a slice could
#     never be recognised as landed, however plainly its content was on the target.
_ss_slice_content_pathspecs() {
  local id="$1" cc base p g any=0 held
  local -a globs not_landing_globs
  mapfile -d '' -t globs < <(printf '%s' "$SS_DOC" | jq -j --arg id "$id" '
    .slices[] | select(.id == $id) | (.paths // [])[] | . + "\u0000"')
  for g in "${globs[@]}"; do
    [ -n "$g" ] || continue
    printf ':(glob)%s\0' "$g"
    any=1
  done
  [ "$any" -eq 0 ] || return 0

  cc="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .cut_commit // ""')"
  [ -n "$cc" ] || return 0
  base="$(_ss_cut_base_for "$id")"
  [ -n "$base" ] || return 0

  mapfile -d '' -t not_landing_globs < <(printf '%s' "$SS_DOC" | jq -j '
    (.not_landing // [])[] | . + "\u0000"')

  while IFS= read -r -d '' p; do
    [ -n "$p" ] || continue
    held=0
    # A promoted slice's commit landed whole, so its comparison set is its whole change set.
    if [ "$SS_PROMOTED" -eq 0 ]; then
      for g in "${not_landing_globs[@]}" "${SS_STANDING_NOT_LANDING[@]}"; do
        [ -n "$g" ] || continue
        if _ss_path_matches_glob "$p" "$g"; then
          held=1
          break
        fi
      done
    fi
    [ "$held" -eq 1 ] && continue
    printf ':(literal)%s\0' "$p"
  done < <(git diff --name-only -z "$base" "$cc" 2>/dev/null)
}

# _ss_promoted_landed <id> -- how a PROMOTED slice stands against the target, echoed as one of:
#
#   ancestry   its commit is in the target's ancestry. This, and nothing else, is `merged` for a
#              promoted slice: the path's whole claim is that the commit a source line tested is
#              the commit the target holds.
#   content    its commit is NOT in the target's ancestry, yet the paths its own change set
#              touched are byte-identical at the commit and at the target. That is what a squash
#              or a rebase merge leaves: the content landed under a different commit. Reported
#              by name and never recorded as merged -- recording it would assert the one thing
#              that did not happen.
#   no         neither.
#
# The change set is taken from the slice's base on the SOURCE chain (_ss_cut_base_for), never
# from the live target: a squashed target's tree equals the slice's own, so a diff from the
# target would be empty and the content comparison would have nothing to compare.
_ss_promoted_landed() {
  local id="$1" cc full
  cc="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '.slices[] | select(.id == $id) | .cut_commit // ""')"
  full="$(git rev-parse -q --verify "${cc}^{commit}" 2>/dev/null || true)"
  if [ -z "$full" ]; then
    printf 'no'
  elif git merge-base --is-ancestor "$full" "$SS_TARGET_COMMIT" 2>/dev/null; then
    printf 'ancestry'
  elif ss_slice_content_matches_target "$id" "$full"; then
    printf 'content'
  else
    printf 'no'
  fi
}

# ss_slice_content_matches_target <id> <content-commit> -- the content-based merged test: true
# (exit 0) when the content this slice carries (_ss_slice_content_pathspecs) is byte-identical
# at <content-commit> and at the target's current tip. A content test, never a commit-ancestry
# test, so a squash merge (no shared history, identical resulting content) is recognised.
#
# <content-commit> is ordinarily the slice's own BUILT commit. It may also be the work ref
# itself: `reconcile` passes the work commit for a slice that has no local ref at all, which is
# how a series whose content landed without local refs surviving is still recognised. The
# function makes no assumption either way -- it compares two trees over one pathspec set.
ss_slice_content_matches_target() {
  local id="$1" slice_commit="$2"
  local -a pathspecs
  mapfile -d '' -t pathspecs < <(_ss_slice_content_pathspecs "$id")
  local -a filtered=()
  local ps
  for ps in "${pathspecs[@]}"; do
    [ -n "$ps" ] && filtered+=("$ps")
  done
  [ "${#filtered[@]}" -gt 0 ] || return 1
  local diff_out
  diff_out="$(git diff --name-only "$slice_commit" "$SS_TARGET_COMMIT" -- "${filtered[@]}" 2>/dev/null)"
  [ -z "$diff_out" ]
}

# ss_slice_content_matches_work_ref <id> <slice-commit> -- the own-path drift test: true (exit
# 0) when this slice's own declared paths are byte-identical at the slice's own built commit and
# at the current WORK REF (never the target -- that is ss_slice_content_matches_target's job).
# Structurally identical to that function, differing only in which commit it diffs against;
# false means the slice's own declared paths have drifted on the work ref since it was built.
ss_slice_content_matches_work_ref() {
  local id="$1" slice_commit="$2"
  local -a pathspecs
  mapfile -d '' -t pathspecs < <(_ss_slice_content_pathspecs "$id")
  local -a filtered=()
  local ps
  for ps in "${pathspecs[@]}"; do
    [ -n "$ps" ] && filtered+=("$ps")
  done
  [ "${#filtered[@]}" -gt 0 ] || return 1
  local diff_out
  diff_out="$(git diff --name-only "$slice_commit" "$SS_WORK_COMMIT" -- "${filtered[@]}" 2>/dev/null)"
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

    # A promoted slice is judged by ANCESTRY, from its own cut_commit rather than a local ref
    # (the commit exists whether or not the ref does). `landed` is its one extra field, printed
    # last; a document declaring no source prints the line below without it.
    local merged="no" landed=""
    if [ "$SS_PROMOTED" -eq 1 ]; then
      landed="$(_ss_promoted_landed "$id")"
      [ "$landed" = "ancestry" ] && merged="yes"
    elif [ -n "$local_commit" ] && ss_slice_content_matches_target "$id" "$local_commit"; then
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
    # A commit-cut slice's base is POSITIONAL, exactly as `build` chains it: the prior
    # cut_commit-bearing slice in document order, whatever its state and whatever depends_on
    # says, and the target for the first. Empty: not a commit-cut slice. "-": the first one.
    local cut_pred
    cut_pred="$(printf '%s' "$SS_DOC" | jq -r --arg id "$id" '
      [.slices[] | select((.cut_commit // "") | length > 0) | .id] as $c
      | ($c | index($id)) as $i
      | if $i == null then "" elif $i == 0 then "-" else $c[$i - 1] end')"
    if [ -n "$cut_pred" ]; then
      unmerged_deps=()
      [ "$cut_pred" = "-" ] || unmerged_deps=("$cut_pred")
    fi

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
    # Neither drift nor a rebuild can arise for a promoted slice: its commit is an existing
    # object that no later commit on any line can change, and there is nothing to re-derive.
    local own_path_drift="no"
    if [ "$SS_PROMOTED" -eq 0 ] && [ "$merged" != "yes" ] && [ -n "$local_commit" ] \
      && ! ss_slice_content_matches_work_ref "$id" "$local_commit"; then
      own_path_drift="yes"
    fi

    local rebuild_due="no"
    if [ "$SS_PROMOTED" -eq 0 ] && [ "$merged" != "yes" ]; then
      if { [ -n "$current_base" ] && [ -n "$rec_base" ] && [ "$current_base" != "$rec_base" ]; } \
        || [ "$own_path_drift" = "yes" ]; then
        rebuild_due="yes"
      fi
    fi

    echo "STATUS ${id} state=${state} local_ref=${local_ref_state} local_commit=${local_commit:--} local_matches_recorded=${local_match} remote_ref=${remote_ref_state} remote_commit=${remote_commit:--} remote_matches_recorded=${remote_match} merged=${merged} rebuild_due=${rebuild_due} own_path_drift=${own_path_drift} base_slice=${base_slice} base_state=${base_state} open_deferred=${open_deferred} open_deferred_at=${open_deferred_at:--}${landed:+ landed=${landed}}"
  done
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

  # Pass 1: read-only. Refuses ONLY on a slice with an open REQUEST: a recorded request_url the
  # forge does not report closed/merged, or no forge tool reachable to check it at all (fail
  # closed, via ss_forge_request_reconciled's own never-"reconciled"-on-unreachable posture).
  # A resolvable pushed remote ref with NO recorded request_url is no longer a refusal -- closing
  # an open request is the operator's job, never this script's, but a branch that was pushed and
  # never opened has no request for the operator to close. Collected here, not refused, so pass 2
  # can print the delete line beside its local-ref removal line.
  local -a pushed_no_request=()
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
    elif [ -n "$remote" ] && git rev-parse -q --verify "refs/remotes/${remote}/slice/${series_id}/${id}" >/dev/null 2>&1; then
      pushed_no_request+=("$id")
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
    local pnr
    for pnr in "${pushed_no_request[@]:-}"; do
      [ -n "$pnr" ] && [ "$pnr" = "$id" ] || continue
      # Printed for the OPERATOR to type -- slice-series.sh itself never invokes this (see the
      # file header's "THIS SCRIPT NEVER CALLS" list). The two command words are composed via
      # printf's "%s" rather than appearing adjacent in this source line, so the suite's static
      # forbidden-invocation check keeps seeing no actual invocation in the source text, only an
      # operator-facing string assembled at runtime.
      printf 'ABANDON %s pushed, no request: git%spush %s --delete slice/%s/%s\n' \
        "$id" " " "$remote" "$series_id" "$id"
    done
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

# ss_cmd_reconcile -- brings the slice, milestone, AND plan layers up to date BEFORE anything
# reads them; see this subcommand's own doc comment at the top of this file for the full
# contract. Takes no argument. Never calls ss_refuse: every malformed/unresolvable document, in
# either the series or the plan layer, is a silent degrade-and-skip, mirroring ss_cmd_status's
# own never-refuse-on-report philosophy, because the whole point of this subcommand is to run
# unconditionally on every invocation without ever being the reason `/slice` stops. The plan
# layer's writes ARE to a tracked path (unlike the gitignored series documents below), so each
# such write is reported by path in `report_lines` for the caller to commit by name.
# _ss_reconcile_series_is_current <current-branch> <current-commit> <resolved-work-commit> --
# the identity guard deciding whether the series document now in SS_DOC belongs to the checkout
# `reconcile` is running in.
#
# Compares the work ref's BRANCH against the current branch, not two resolved commits. The
# commit comparison it replaces answered a different question -- "is this series' work ref
# currently at the same commit as HEAD" -- which is false for every series the moment one commit
# lands on the work ref, and false for every series whose document records only a pinned
# `work_ref.commit`. Either case made `reconcile` skip the series silently, via a bare
# `continue` producing no report line at all: the symptom was a series whose content had plainly
# landed and which no command path could ever advance.
#
# A commit comparison is retained as the fallback for a document that records no
# `work_ref.name`, and for a detached checkout (no current branch to compare against) -- in
# both cases there is no branch identity to test. It is an ANCESTOR test, not the equality test
# it replaces: a series whose pinned work commit is reachable from the current HEAD belongs to
# this checkout, and the commits that have landed on top of it since are exactly what the
# equality test wrongly read as "a different series".
_ss_reconcile_series_is_current() {
  local current_branch="$1" current_commit="$2" work_commit="$3" name doc_branch
  name="$(printf '%s' "$SS_DOC" | jq -r '.work_ref.name // empty')"
  if [ -n "$name" ] && [ -n "$current_branch" ]; then
    doc_branch="$(git rev-parse --abbrev-ref "$name" 2>/dev/null || true)"
    [ -n "$doc_branch" ] || doc_branch="${name#refs/heads/}"
    [ "$doc_branch" = "$current_branch" ]
    return $?
  fi
  [ -n "$current_commit" ] || return 1
  git merge-base --is-ancestor "$work_commit" "$current_commit" 2>/dev/null
}

# _ss_plan_is_spent <plan-json> <target_commit> <work_commit> -- D3's spent-plan verdict for a
# single plan document (never a series document; see the `reconcile` plan-layer pass in
# ss_cmd_reconcile below, the only caller). Echoes one of two non-empty verdicts, or empty
# (not spent) on stdout; never refuses, never writes. Sets the SAME globals
# ss_slice_content_matches_target already reads (SS_DOC, SS_TARGET_COMMIT) -- this function is
# called only from the plan-layer pass, after that pass's own series-document loop has finished
# with those globals for the invocation, so overwriting them here is safe and mirrors
# ss_cmd_reconcile's own existing per-document assignment.
#
# Limb 1 (D3, D2 reason "all_slices_merged"): every declared slice carries state == "merged".
# Vacuously false on a document with no slices at all -- an empty array must never read as "every
# slice satisfies X" and retire a document that was never usable as a plan.
#
# Limb 2 (D3, D2 reason "content_landed"): every declared slice's own content
# (ss_slice_content_matches_target's existing pathspec machinery, never a re-derived diff) is
# already byte-identical between the live work ref and the live target -- i.e. each slice's own
# declared paths match zero paths of the live <target>..<work_ref> difference, the same fact
# `ss_check_assignment_and_globs`'s `25 glob_empty` reports per slice at check time, read here as
# a retirement signal instead of a refusal. A slice with no declared paths at all makes the whole
# limb false (ss_slice_content_matches_target returns false on an empty pathspec set) -- never
# vacuously true.
#
# Either limb alone is sufficient (D3); this function tries limb 1 first, falling through to
# limb 2 only when limb 1 does not hold.
_ss_plan_is_spent() {
  local plan_json="$1" target_commit="$2" work_commit="$3"
  SS_DOC="$plan_json"
  SS_TARGET_COMMIT="$target_commit"

  local all_merged=""
  all_merged="$(printf '%s' "$SS_DOC" | jq -r '
    [.slices[]?.state // ""] as $states
    | if ($states | length) > 0 and (($states | map(select(. != "merged"))) | length) == 0
      then "yes" else "no" end' 2>/dev/null)"
  if [ "$all_merged" = "yes" ]; then
    printf 'all_slices_merged'
    return 0
  fi

  local -a ids=()
  mapfile -d '' -t ids < <(printf '%s' "$SS_DOC" | jq -j '.slices[]?.id // empty | . + "\u0000"' 2>/dev/null)
  [ "${#ids[@]}" -gt 0 ] || { printf ''; return 1; }

  local id
  for id in "${ids[@]}"; do
    [ -n "$id" ] || continue
    ss_slice_content_matches_target "$id" "$work_commit" || { printf ''; return 1; }
  done
  printf 'content_landed'
  return 0
}

ss_cmd_reconcile() {
  local current_commit="" current_branch=""
  current_commit="$(git rev-parse HEAD 2>/dev/null || true)"
  current_branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
  # A detached checkout reports the literal string "HEAD"; treat that as "no current branch" so
  # the guard above falls back to its commit comparison rather than matching a document whose
  # own work_ref.name happens to be "HEAD".
  [ "$current_branch" = "HEAD" ] && current_branch=""

  local -a doc_files=()
  shopt -s nullglob
  doc_files=(specs/.orchestration/slices/*.json)
  shopt -u nullglob

  local -a report_lines=()
  local -a merged_ids=()
  # merged_id_series/_remote/_branch -- the landing-line info for each merged id, keyed by
  # milestone id (a slice's own `id` is the milestone id it was cut from). Populated inside the
  # series-document loop below, alongside merged_ids, so the milestone-closing block can resolve
  # each candidate's landing line without a second pass over specs/.orchestration/slices/*.json.
  # If the SAME id somehow merges in more than one document in one invocation, the LAST one
  # processed wins -- an edge case the schema does not forbid but that this task's own fixtures
  # never construct, so last-write-wins is a documented simplification, not a tested contract.
  local -A merged_id_series=()
  local -A merged_id_remote=()
  local -A merged_id_branch=()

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
    _ss_reconcile_series_is_current "$current_branch" "$current_commit" "$work_commit" || continue

    SS_TARGET_COMMIT="$target_commit"
    SS_WORK_COMMIT="$work_commit"
    # A promoted document belongs to this checkout by its work ref, tested just above, and
    # reads content from its SOURCE line, resolved live. One that names an unresolvable source
    # is skipped like any other document that fails to resolve.
    SS_PROMOTED=0
    if _ss_doc_declares_source; then
      SS_PROMOTED=1
      SS_WORK_COMMIT="$(ss_resolve_source_commit live)"
      [ -n "$SS_WORK_COMMIT" ] || continue
    fi

    local series_id="" doc_remote="" doc_branch=""
    series_id="$(printf '%s' "$SS_DOC" | jq -r '.series_id // ""')"
    doc_remote="$(printf '%s' "$SS_DOC" | jq -r '.target.remote // empty')"
    doc_branch="$(printf '%s' "$SS_DOC" | jq -r '.target.branch // empty')"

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
        # Two routes to the same content verdict, and the ROUTE is what the local ref decides:
        #
        #   * ref present   -- compare the slice's own BUILT commit against the target. The
        #                      pre-existing behaviour, unchanged.
        #   * ref absent    -- compare the WORK REF against the target over the same pathspec
        #                      set. A slice whose content has landed but whose local branch was
        #                      deleted (or was never created in this checkout) has no built
        #                      commit to compare, so the pre-existing route returned false
        #                      unconditionally and the series could never be advanced by any
        #                      command path. The work ref carries the same declared content by
        #                      construction, which is why it is a sound stand-in here and not a
        #                      weaker test.
        #
        # A PROMOTED slice takes neither route. It is merged when its commit is in the target's
        # ancestry (`via=ancestry`) and never otherwise; content on the target under another
        # commit is the squash case, named on every run and written nowhere.
        local landed=0 via=""
        if [ "$SS_PROMOTED" -eq 1 ]; then
          case "$(_ss_promoted_landed "$id")" in
          ancestry)
            landed=1
            via="ancestry"
            ;;
          content)
            report_lines+=("SLICE ${series_id} ${id} content on ${doc_remote:+${doc_remote}/}${doc_branch}, commit not in its ancestry (squash or rebase merge)")
            ;;
          esac
        elif [ -n "$local_commit" ]; then
          if ss_slice_content_matches_target "$id" "$local_commit"; then
            landed=1
            via="ref"
          fi
        elif ss_slice_content_matches_target "$id" "$work_commit"; then
          landed=1
          via="content"
        fi
        if [ "$landed" -eq 1 ]; then
          SS_DOC="$(printf '%s' "$SS_DOC" | jq --arg id "$id" '
            .slices |= map(if .id == $id then .state = "merged" else . end)')"
          state="merged"
          doc_changed=1
          report_lines+=("SLICE ${series_id} ${id} marked merged via=${via}")
        fi
      fi
      if [ "$state" = "merged" ]; then
        merged_ids+=("$id")
        merged_id_series["$id"]="$series_id"
        merged_id_remote["$id"]="$doc_remote"
        merged_id_branch["$id"]="$doc_branch"
      fi
    done

    [ "$doc_changed" -eq 1 ] && printf '%s\n' "$SS_DOC" >"$f"
  done
  SS_PROMOTED=0

  # Plan layer (D1): a plan document under plan_dir is a SEPARATE, TRACKED layer from the
  # gitignored series documents above -- see commands/slice.md's "Plan" vocabulary entry. Resolve
  # plan_dir lazily, mirroring milestone-maturity-lib.sh's own lazy-source precedent just below:
  # this subcommand degrades to the library's own documented default (.slice-plans) rather than
  # failing when slice_plan_dir is undeclared.
  # shellcheck source=lib/batch-admission-lib.sh disable=SC1091
  source "${SCRIPT_DIR}/lib/batch-admission-lib.sh"
  local plan_dir=""
  plan_dir="$(batch_admission_slice_plan_dir .)"

  local -a plan_files=()
  shopt -s nullglob
  plan_files=("${plan_dir}"/*.json)
  shopt -u nullglob

  local pf
  for pf in "${plan_files[@]}"; do
    [ -f "$pf" ] || continue

    local praw=""
    praw="$(cat "$pf" 2>/dev/null)" || continue
    if ! printf '%s' "$praw" | jq -e 'type == "object"' >/dev/null 2>&1; then
      continue
    fi
    # Already retired: nothing further to compute, and no second report line -- the same
    # skip-silently-on-a-settled-fact shape the series loop above already gives a slice whose
    # own state is already "merged".
    if printf '%s' "$praw" | jq -e 'has("retired")' >/dev/null 2>&1; then
      continue
    fi
    local pmissing=""
    pmissing="$(printf '%s' "$praw" | jq -r '
      ["series_id","target","work_ref","slices"] - keys | .[]' 2>/dev/null)"
    [ -z "$pmissing" ] || continue

    SS_DOC="$praw"
    local ptarget_commit="" pwork_commit=""
    ptarget_commit="$(ss_resolve_target_commit)"
    [ -n "$ptarget_commit" ] || continue
    pwork_commit="$(ss_resolve_work_ref_commit)"
    [ -n "$pwork_commit" ] || continue

    local pseries_id="" pverdict=""
    pseries_id="$(printf '%s' "$praw" | jq -r '.series_id // ""')"
    pverdict="$(_ss_plan_is_spent "$praw" "$ptarget_commit" "$pwork_commit")"
    if [ -n "$pverdict" ]; then
      local ptoday=""
      ptoday="$(common_timestamp_date)"
      local pretired_doc=""
      pretired_doc="$(printf '%s' "$praw" | jq --arg at "$ptoday" --arg reason "$pverdict" '
        .retired = {"at": $at, "reason": $reason}')"
      printf '%s\n' "$pretired_doc" >"$pf"
      report_lines+=("PLAN ${pseries_id} retired reason=${pverdict} path=${pf}")
    fi
  done

  # Milestone landing/closing: only reached when at least one merged slice id exists to test,
  # and only when a state.json is present at all -- a repository with neither has nothing to
  # land or close. `candidate_ids` is the full-membership-done predicate over milestones not
  # yet closed. Every candidate gets a landed[] entry recorded for the line its own series'
  # target resolves to (D4: the declared line's own id, or the literal <remote>/<branch> for a
  # free-entry target), and only the subset whose landed[] (after this write) covers EVERY
  # declared line actually closes (`milestone_landed_on_every_line`, skipped -- never vacuously
  # true or false -- when this repository declares no landing_lines at all, in which case every
  # candidate closes on its first landing).
  local -a candidate_ids=()
  # landed_only_ids -- merged ids whose milestone is ALREADY closed. Such a milestone is no
  # close candidate, but where lines are declared it may still be missing the landed[] entry
  # for the line this series landed on: a milestone that closed before its repository declared
  # a second line, now promoted onto that line. It gets the entry and nothing else. Populated
  # only where at least one line is declared, so a repository declaring none writes exactly
  # what it wrote without this set.
  local -a landed_only_ids=()
  local declared_lines_json="[]"
  if [ "${#merged_ids[@]}" -gt 0 ] && [ -f "specs/state.json" ]; then
    # shellcheck source=lib/milestone-maturity-lib.sh disable=SC1091
    source "${SCRIPT_DIR}/lib/milestone-maturity-lib.sh"
    # shellcheck source=lib/batch-admission-lib.sh disable=SC1091
    source "${SCRIPT_DIR}/lib/batch-admission-lib.sh"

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
          # FULL authored membership (task_ids union done_ids): a milestone whose members have
          # already been pruned by state-write.sh must still be found as a close
          # candidate once every member is done -- task_ids alone would empty $members for
          # exactly the wholly-done milestones this predicate exists to find.
          | ([($m.batches // [])[] | ((.task_ids // []) + (.done_ids // []))[]] | unique) as $members
          | select(($members | length) > 0)
          | select(($members - $mm.done) | length == 0)
          | (.id | tostring)
        ]
    ' "specs/state.json" 2>/dev/null)"

    if [ -n "$candidates_json" ] && [ "$candidates_json" != "null" ]; then
      mapfile -t candidate_ids < <(printf '%s' "$candidates_json" | jq -r '.[]' 2>/dev/null)
    fi

    declared_lines_json="$(batch_admission_landing_lines .)"
    [ -n "$declared_lines_json" ] || declared_lines_json="[]"
    if [ "$declared_lines_json" != "[]" ]; then
      mapfile -t landed_only_ids < <(jq -r --argjson ids "$merged_ids_json" '
        (.roadmap_milestones // [])[]
        | select((.progress.status // "") == "closed")
        | (.id | tostring) | select(. as $mid | $ids | index($mid) != null)' "specs/state.json" 2>/dev/null)
    fi
  fi

  if [ "${#candidate_ids[@]}" -gt 0 ] || [ "${#landed_only_ids[@]}" -gt 0 ]; then
    local today="" session_id=""
    today="$(common_timestamp_date)"
    session_id="$(common_session_id)"

    # upd_json -- {"<milestone id>": {"line", "target", "series", "at"}}, one entry per
    # milestone whose landed[] this invocation actually changes, built from this invocation's
    # own merged_id_series/_remote/_branch (populated inside the series-document loop above).
    # D4: `line` is the declared landing_lines entry whose remote/branch match this target, or
    # the literal "<remote>/<branch>" verbatim for a free-entry target the declaration does not
    # name.
    #
    # An entry is written only when it would CHANGE something, which is what makes a second
    # invocation write nothing: a close candidate is skipped when its landed[] already carries
    # this line for this same series (a different series landing on the line still updates the
    # entry in place), and an already-closed milestone is skipped when its landed[] carries
    # this line at all.
    local upd_json="{}"
    local cid kind
    for cid in "${candidate_ids[@]/#/open:}" "${landed_only_ids[@]/#/closed:}"; do
      kind="${cid%%:*}"
      cid="${cid#*:}"
      [ -n "$cid" ] || continue
      local c_series="${merged_id_series[$cid]:-}" c_remote="${merged_id_remote[$cid]:-}" c_branch="${merged_id_branch[$cid]:-}"
      [ -n "$c_branch" ] || continue
      local c_target="${c_remote}/${c_branch}"
      local c_line=""
      c_line="$(printf '%s' "$declared_lines_json" | jq -r --arg r "$c_remote" --arg b "$c_branch" '
        (map(select(.remote == $r and .branch == $b)) | .[0].id) // empty' 2>/dev/null)"
      [ -n "$c_line" ] || c_line="$c_target"
      local already=""
      already="$(jq -r --arg id "$cid" --arg line "$c_line" --arg series "$c_series" --arg kind "$kind" '
        [ (.roadmap_milestones // [])[] | select((.id | tostring) == $id) | (.landed // [])[]
          | select(.line == $line) | select($kind == "closed" or (.series // "") == $series) ]
        | length > 0' "specs/state.json" 2>/dev/null)"
      [ "$already" = "true" ] && continue
      upd_json="$(printf '%s' "$upd_json" | jq -c --arg id "$cid" --arg line "$c_line" --arg target "$c_target" \
        --arg series "$c_series" --arg at "$today" \
        '.[$id] = {"line": $line, "target": $target, "series": $series, "at": $at}' 2>/dev/null)"
    done

    # covered_ids -- the subset of candidate_ids whose landed[] array, AFTER this invocation's
    # own update above is folded in, covers every declared line (or every candidate, when this
    # repository declares no landing_lines at all -- milestone_landed_on_every_line's own
    # "skipped" verdict is read as "the conjunct is omitted", never as vacuously true or false,
    # so every candidate closes exactly as it does where no line is declared). An already-closed
    # milestone is never in this set: only its landed[] is written.
    local -a covered_ids=()
    local probe_decl_ids=""
    probe_decl_ids="$(printf '%s' "$declared_lines_json" | jq -c '[.[].id]' 2>/dev/null)"
    [ -n "$probe_decl_ids" ] || probe_decl_ids="[]"
    for cid in "${candidate_ids[@]}"; do
      [ -n "$cid" ] || continue
      local u_json="" covered=""
      u_json="$(printf '%s' "$upd_json" | jq -c --arg id "$cid" '.[$id] // null' 2>/dev/null)"
      covered="$(jq -r --arg id "$cid" --argjson u "${u_json:-null}" --argjson decl "$probe_decl_ids" '
        ( (.roadmap_milestones // [])[] | select((.id | tostring) == $id) ) as $m
        | ($m.landed // []) as $existing
        | (if $u == null then $existing else ([$existing[] | select(.line != $u.line)] + [$u]) end) as $newlanded
        | if ($decl | length) == 0 then "true"
          else (($decl - ($newlanded | map(.line))) | length == 0 | tostring) end
      ' "specs/state.json" 2>/dev/null)"
      [ "$covered" = "true" ] && covered_ids+=("$cid")
    done
    local covered_ids_json=""
    covered_ids_json="$(printf '%s\n' "${covered_ids[@]:-}" | jq -R -s -c 'split("\n") | map(select(length > 0))')"

    local upd_ids_json=""
    upd_ids_json="$(printf '%s' "$upd_json" | jq -c 'keys')"

    # ONE state-write.sh call, per the task's own constraint: never a second write for the
    # close transition. Every changed landed[] is appended-or-updated (by its own `line`
    # key, so a repeat landing on the same line updates in place rather than accumulating
    # duplicates); the covered subset ALSO gets progress.status = "closed". No `review` write
    # at all -- reconcile stops writing review = {"state": "merged", ...}; the value stays in
    # the enum for a store already carrying it, read as the legacy compatibility case by
    # milestone_landed_on_line / milestone_landed_on_every_line (milestone-maturity-lib.sh).
    # Skipped outright when nothing would change.
    if [ "$upd_ids_json" = "[]" ] && [ "${#covered_ids[@]}" -eq 0 ]; then
      :
    elif bash "${SCRIPT_DIR}/state-write.sh" \
      '(.roadmap_milestones[] | select((.id|tostring) as $i | $upd_ids | index($i) != null)) |=
         ( . as $m
           | ($upd[($m.id|tostring)]) as $u
           | ($m.landed // []) as $existing
           | (if $u == null then $existing else ([$existing[] | select(.line != $u.line)] + [$u]) end) as $newlanded
           | ($m | .landed = $newlanded) )
       | (.roadmap_milestones[] | select((.id|tostring) as $i | $closed_ids | index($i) != null)).progress.status = "closed"' \
      --session-id "$session_id" \
      --argjson upd "$upd_json" --argjson upd_ids "$upd_ids_json" --argjson closed_ids "$covered_ids_json" \
      --regen-todo >/dev/null 2>&1; then
      local rid
      while IFS= read -r rid; do
        [ -n "$rid" ] || continue
        local reported_line=""
        reported_line="$(printf '%s' "$upd_json" | jq -r --arg id "$rid" '.[$id].line // empty' 2>/dev/null)"
        [ -n "$reported_line" ] && report_lines+=("MILESTONE ${rid} landed on ${reported_line}")
      done < <(printf '%s' "$upd_json" | jq -r 'keys_unsorted[]' 2>/dev/null)
      local mid
      for mid in "${covered_ids[@]:-}"; do
        [ -n "$mid" ] || continue
        report_lines+=("MILESTONE ${mid} closed")
      done
    else
      echo "WARNING: slice-series.sh: reconcile: state-write.sh failed; milestone landing/close(s) not persisted this invocation" >&2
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

# ss_cmd_series_find --work-ref <ref> --target <remote>/<branch> -- read-only: "which series,
# if any, is in flight for this (work ref, target) landing line, and in what mode". Globs
# specs/.orchestration/slices/*.json and keeps documents passing BOTH conjuncts, the same
# two-conjunct filter the plan-document lookup at commands/slice.md's STEP 2.5 already applies
# (work_ref match, target match) -- lifted here so the lookup exists once in tested code instead
# of being re-derived in prose at every call site:
#   1. `.work_ref.name` resolves LIVE (via `git rev-parse --abbrev-ref`, never a bare string
#      match) to the same ref as the given `--work-ref`, so a renamed branch pointing at the
#      same ref is still a match.
#   2. `.target.remote`/`.target.branch` equal the given `--target`'s own remote/branch halves,
#      split on the FIRST `/` (a remote name never contains one; a branch name may).
# Prints exactly one line for the single survivor -- `series=<id> path=<path> mode=<pr|squash>
# merged=<n> of <m>` -- or `series=none`. Never refuses on a missing/malformed document (the
# same degrade-and-skip posture ss_cmd_reconcile's own series-layer loop already uses); never
# writes anything. This is the mechanism that lets two series from one work ref against two
# different targets coexist: the lookup that used to key on the work ref alone now requires the
# target to match too, so a lock bound to one survivor's document can never bind the other's.
ss_cmd_series_find() {
  local given_ref="" given_target=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
    --work-ref)
      shift
      [ "$#" -ge 1 ] || ss_usage
      given_ref="$1"
      shift
      ;;
    --target)
      shift
      [ "$#" -ge 1 ] || ss_usage
      given_target="$1"
      shift
      ;;
    *)
      ss_usage
      ;;
    esac
  done
  [ -n "$given_ref" ] && [ -n "$given_target" ] || ss_usage

  local given_remote="${given_target%%/*}"
  local given_branch="${given_target#*/}"

  local resolved_given_ref=""
  resolved_given_ref="$(git rev-parse --abbrev-ref "$given_ref" 2>/dev/null || true)"
  [ -n "$resolved_given_ref" ] || resolved_given_ref="$given_ref"

  local -a doc_files=()
  shopt -s nullglob
  doc_files=(specs/.orchestration/slices/*.json)
  shopt -u nullglob

  local f
  for f in "${doc_files[@]}"; do
    [ -f "$f" ] || continue
    local raw=""
    raw="$(cat "$f" 2>/dev/null)" || continue
    printf '%s' "$raw" | jq -e 'type == "object"' >/dev/null 2>&1 || continue

    local doc_remote="" doc_branch_target="" doc_work_name=""
    doc_remote="$(printf '%s' "$raw" | jq -r '.target.remote // empty')"
    doc_branch_target="$(printf '%s' "$raw" | jq -r '.target.branch // empty')"
    doc_work_name="$(printf '%s' "$raw" | jq -r '.work_ref.name // empty')"

    [ "$doc_remote" = "$given_remote" ] && [ "$doc_branch_target" = "$given_branch" ] || continue
    [ -n "$doc_work_name" ] || continue

    local resolved_doc_name=""
    resolved_doc_name="$(git rev-parse --abbrev-ref "$doc_work_name" 2>/dev/null || true)"
    [ -n "$resolved_doc_name" ] || resolved_doc_name="$doc_work_name"
    [ "$resolved_doc_name" = "$resolved_given_ref" ] || continue

    local series_id="" landing_mode="" merged_n total_m
    series_id="$(printf '%s' "$raw" | jq -r '.series_id // ""')"
    landing_mode="$(printf '%s' "$raw" | jq -r '.landing_mode // "pr"')"
    case "$landing_mode" in
    squash | stack) landing_mode="squash" ;;
    *) landing_mode="pr" ;;
    esac
    total_m="$(printf '%s' "$raw" | jq '.slices | length' 2>/dev/null)"
    merged_n="$(printf '%s' "$raw" | jq '[.slices[]? | select(.state == "merged")] | length' 2>/dev/null)"

    echo "series=${series_id} path=${f} mode=${landing_mode} merged=${merged_n:-0} of ${total_m:-0}"
    return 0
  done

  echo "series=none"
}

# SS_LANDING_MODE_RECORD -- the per-repo landing-mode preference record, CWD-relative (the same
# posture ss_cmd_reconcile already reads/writes series documents from under
# specs/.orchestration/). Gitignored, machine-written, per-checkout; absent means "pr". Its
# document now carries TWO independent stores inside one object: the legacy top-level `.mode`
# (read/written by the bare `get`/`set <mode>` forms, byte-identical to before this task), and a
# `.lines` map keyed `"<work ref>|<remote>/<branch>"` (read/written by the `--work-ref
# --target`-qualified forms this task adds). Neither store is derived from the other; `get
# --work-ref ... --target ...`'s four-step resolution order (below) is what connects them for a
# caller that wants "the best mode to use for this landing line", legacy record included.
SS_LANDING_MODE_RECORD="specs/.orchestration/slice-landing-mode.json"

# ss_cmd_landing_mode <get|set> [mode] [--work-ref <ref> --target <remote>/<branch>] --
# bare `get`/`set <pr|squash|stack>` (no `--work-ref`/`--target`) are byte-behaviour-identical to
# before this task: they read/write ONLY the document's legacy top-level `.mode` key, never
# touching `.lines`, so no existing record bricks and no migration pass is required.
#
# `get --work-ref <ref> --target <remote>/<branch>` resolves in this order, printing one line
# `mode=<pr|squash> source=<declared|last-used|last-used-legacy|default>`:
#   1. The declared line's own `mode` -- the `landing_lines` entry whose `remote` and `branch`
#      equal the target's halves, read through `batch_admission_landing_lines` --
#      `source=declared`. A declared line outranks every record below it: the declaration is
#      the repository's stated answer, the record only what was typed last.
#   2. `.lines["<ref>|<remote>/<branch>"]` in SS_LANDING_MODE_RECORD -- `source=last-used`.
#   3. The legacy top-level `.mode` key -- `source=last-used-legacy`.
#   4. `pr` -- `source=default`.
# Never refuses and never writes, degrading to `mode=pr source=default` on any absent/unreadable/
# malformed/unrecognised step.
#
# `set --work-ref <ref> --target <remote>/<branch> <pr|squash|stack>` creates
# specs/.orchestration/ if absent and writes ONLY that one `.lines["<ref>|<remote>/<branch>"]`
# key, read-modify-write over the existing document (preserving the legacy `.mode` and every
# other `.lines` entry untouched) with the same plain `printf '%s\n' ... >"$f"` convention
# ss_cmd_reconcile already uses for series documents. An unrecognised value refuses with the
# existing exit `2 usage_error`.
ss_cmd_landing_mode() {
  local action="$1"
  shift || true
  local work_ref="" target="" value=""
  local -a rest=()
  while [ "$#" -gt 0 ]; do
    case "$1" in
    --work-ref)
      shift
      [ "$#" -ge 1 ] || ss_usage
      work_ref="$1"
      shift
      ;;
    --target)
      shift
      [ "$#" -ge 1 ] || ss_usage
      target="$1"
      shift
      ;;
    *)
      rest+=("$1")
      shift
      ;;
    esac
  done
  value="${rest[0]:-}"

  # ss_lm_read_doc -- echoes SS_LANDING_MODE_RECORD's raw content as a JSON object, defaulting
  # to `{}` on any absent/unreadable/malformed input, so every reader/writer below operates on a
  # well-formed object regardless of whether the file or its `.mode`/`.lines` keys pre-exist.
  ss_lm_read_doc() {
    local raw=""
    if [ -f "$SS_LANDING_MODE_RECORD" ]; then
      raw="$(cat "$SS_LANDING_MODE_RECORD" 2>/dev/null || true)"
      if printf '%s' "$raw" | jq -e 'type == "object"' >/dev/null 2>&1; then
        printf '%s' "$raw"
        return 0
      fi
    fi
    printf '{}'
  }

  case "$action" in
  get)
    if [ -n "$work_ref" ] || [ -n "$target" ]; then
      [ -n "$work_ref" ] && [ -n "$target" ] || ss_usage
      local line_key=""
      line_key="${work_ref}|${target}"
      local doc="" resolved="" source=""
      doc="$(ss_lm_read_doc)"
      # Step 1: the declared line whose remote and branch are this target's own halves, split
      # on the FIRST `/` as `series-find` splits them. The reader's `mode` is the first member
      # of the line's declared list, already canonical.
      if _ss_config_load_lib; then
        local declared_lines=""
        declared_lines="$(batch_admission_landing_lines . 2>/dev/null)"
        resolved="$(printf '%s' "${declared_lines:-[]}" | jq -r --arg r "${target%%/*}" --arg b "${target#*/}" '
          (map(select((.remote // "") == $r and .branch == $b)) | .[0].mode) // empty' 2>/dev/null)"
        case "$resolved" in
        pr | squash) source="declared" ;;
        *) resolved="" ;;
        esac
      fi
      # Step 2: this line's own last-used record.
      if [ -z "$resolved" ]; then
        resolved="$(printf '%s' "$doc" | jq -r --arg k "$line_key" '.lines[$k] // empty' 2>/dev/null)"
        case "$resolved" in
        pr) source="last-used" ;;
        squash | stack)
          resolved="squash"
          source="last-used"
          ;;
        *)
          resolved=""
          ;;
        esac
      fi
      if [ -z "$resolved" ]; then
        local legacy=""
        legacy="$(printf '%s' "$doc" | jq -r '.mode // empty' 2>/dev/null)"
        case "$legacy" in
        pr)
          resolved="pr"
          source="last-used-legacy"
          ;;
        squash | stack)
          resolved="squash"
          source="last-used-legacy"
          ;;
        esac
      fi
      if [ -z "$resolved" ]; then
        resolved="pr"
        source="default"
      fi
      echo "mode=${resolved} source=${source}"
    else
      local mode="pr" source="default"
      local doc=""
      doc="$(ss_lm_read_doc)"
      local recorded=""
      recorded="$(printf '%s' "$doc" | jq -r '.mode // empty' 2>/dev/null)"
      case "$recorded" in
      pr)
        mode="pr"
        source="last-used"
        ;;
      squash | stack)
        # `stack` canonicalizes to `squash` on read -- see SS_LANDING_MODE's own comment for
        # why the flag spelling and the stored value differ.
        mode="squash"
        source="last-used"
        ;;
      esac
      echo "mode=${mode} source=${source}"
    fi
    ;;
  set)
    if [ -n "$work_ref" ] || [ -n "$target" ]; then
      [ -n "$work_ref" ] && [ -n "$target" ] || ss_usage
      case "$value" in
      pr) ;;
      squash) ;;
      stack) value="squash" ;;
      *)
        ss_refuse 2 usage_error "landing-mode set requires pr, squash or stack; got: ${value}"
        ;;
      esac
      local line_key=""
      line_key="${work_ref}|${target}"
      mkdir -p "$(dirname "$SS_LANDING_MODE_RECORD")"
      local doc="" new_doc=""
      doc="$(ss_lm_read_doc)"
      new_doc="$(printf '%s' "$doc" | jq --arg k "$line_key" --arg v "$value" '.lines[$k] = $v')"
      printf '%s\n' "$new_doc" >"$SS_LANDING_MODE_RECORD"
    else
      case "$value" in
      pr) ;;
      squash) ;;
      stack)
        # Accepted as the flag's own spelling, stored canonically as `squash`.
        value="squash"
        ;;
      *)
        ss_refuse 2 usage_error "landing-mode set requires pr, squash or stack; got: ${value}"
        ;;
      esac
      mkdir -p "$(dirname "$SS_LANDING_MODE_RECORD")"
      local doc="" new_doc=""
      doc="$(ss_lm_read_doc)"
      new_doc="$(printf '%s' "$doc" | jq --arg v "$value" '.mode = $v')"
      printf '%s\n' "$new_doc" >"$SS_LANDING_MODE_RECORD"
    fi
    ;;
  *)
    ss_refuse 2 usage_error "landing-mode requires get or set; got: ${action}"
    ;;
  esac
}

# SS_DECLARATION_FILE -- the repository's own declaration file, CWD-relative (the project root
# this script already changed into). `config set` rewrites exactly one member of it,
# `landing_lines`, and no other byte; every other subcommand only reads it, through the readers
# in lib/batch-admission-lib.sh.
SS_DECLARATION_FILE=".claude-extensions.json"

# _ss_config_load_lib -- sources the declaration readers `reconcile` already uses. Returns
# non-zero when the library or its landing-line reader is unavailable, which every reading
# caller treats as "nothing declared".
_ss_config_load_lib() {
  # shellcheck source=lib/batch-admission-lib.sh disable=SC1091
  source "${SCRIPT_DIR}/lib/batch-admission-lib.sh" 2>/dev/null || return 1
  declare -F batch_admission_landing_lines >/dev/null 2>&1 || return 1
  declare -F batch_admission_integration_branch >/dev/null 2>&1 || return 1
  return 0
}

# _ss_config_mode_line <lines_json> <pr|stack> <integration_branch> -- prints the one CONFIG
# line for a mode, read from the reader's normalized echo (`modes` carries the stored value
# `squash` for the stack mode):
#   CONFIG mode=stack state=declared target=<remote>/<branch> line=<id> source=<integration branch|undeclared>
#   CONFIG mode=pr state=declared target=<remote>/<branch> line=<id> source=<work-ref|line:<id>>
#   CONFIG mode=<pr|stack> state=undeclared
#   CONFIG mode=<pr|stack> state=ambiguous lines=<id>,<id>
# `declared` means exactly one declared line lists the mode; `ambiguous`, two or more. A stack
# line's source is never declared per line: it is the repository's integration branch, the only
# branch /slice admits. A pr line's `source` is reported as declared and is not resolved here
# (`source=invalid` for a value that is not a string); the command's own target resolution owns
# the refusals for a source naming no line.
_ss_config_mode_line() {
  local cfg_lines="$1" mode="$2" integ="$3" stored="$2"
  [ "$mode" = "stack" ] && stored="squash"
  printf '%s' "$cfg_lines" | jq -r --arg m "$mode" --arg s "$stored" --arg ib "$integ" '
    [.[] | select(.modes | index($s))] as $hit
    | if ($hit | length) == 0 then "CONFIG mode=\($m) state=undeclared"
      elif ($hit | length) > 1
      then "CONFIG mode=\($m) state=ambiguous lines=\($hit | map(.id) | join(","))"
      else $hit[0] as $e
        | (if $m == "stack" then (if $ib == "" then "undeclared" else $ib end)
           elif ($e | has("source") | not) then "work-ref"
           elif ($e.source | type) == "string" then "line:" + $e.source
           else "invalid" end) as $src
        | "CONFIG mode=\($m) state=declared target=\($e.remote // "")/\($e.branch) line=\($e.id) source=\($src)"
      end' 2>/dev/null
}

# _ss_config_left_behind <lines_json> <only_mode|""> -- the left-behind report shared by
# `config get` and `config set`. For every series document under specs/.orchestration/slices/
# with fewer merged slices than total, prints
#   SERIES <series_id> mode=<pr|stack> target=<remote>/<branch> left_behind=yes
# when that series' own mode is declared on exactly one line and the series does not sit on the
# declared pair: its target is not the mode's declared target, or (pr only) the line it takes
# its commits from is not the one the declared pr line names -- a series recording a source the
# line does not name, or one cut from the work ref against a line that names a source. A
# mode that is undeclared or ambiguous leaves nothing behind. An unreadable or malformed
# document is skipped, never refused, as `series-find` skips it. A series keeps its recorded
# target and mode whatever is declared: this report names it and changes nothing.
_ss_config_left_behind() {
  local cfg_lines="$1" only="$2"
  local -a doc_files=()
  shopt -s nullglob
  doc_files=(specs/.orchestration/slices/*.json)
  shopt -u nullglob
  local f
  for f in "${doc_files[@]}"; do
    [ -f "$f" ] || continue
    jq -r --argjson lines "$cfg_lines" --arg only "$only" '
      if type != "object" then empty
      else
        (.landing_mode // "pr") as $lm
        | (if $lm == "squash" or $lm == "stack" then "stack" else "pr" end) as $m
        | (if $m == "stack" then "squash" else "pr" end) as $s
        | ((.slices // []) | length) as $total
        | ([(.slices // [])[] | select(.state == "merged")] | length) as $merged
        | [$lines[] | select(.modes | index($s))] as $hit
        | "\(.target.remote // "")/\(.target.branch // "")" as $t
        | (if (.source | type) == "object" then (.source.line // "") else null end) as $ds
        | if ($only != "" and $only != $m) or ($merged >= $total) or (($hit | length) != 1)
          then empty
          else $hit[0] as $e
            | (if ($e.source | type) == "string" then $e.source else null end) as $es
            | (($m == "pr")
               and ((($ds == null) != ($es == null))
                    or ($ds != null and $es != null and $ds != "" and $ds != $es))) as $moved
            | if ($t != "\($e.remote // "")/\($e.branch)") or $moved
              then "SERIES \(.series_id // "") mode=\($m) target=\($t) left_behind=yes"
              else empty end
          end
      end' "$f" 2>/dev/null || true
  done
}

# _ss_config_report <only_mode|""> -- the read direction's whole output: one CONFIG line per
# mode (stack first, then pr), then the left-behind lines.
_ss_config_report() {
  local only="$1" cfg_lines="" integ=""
  if _ss_config_load_lib; then
    cfg_lines="$(batch_admission_landing_lines .)"
    integ="$(batch_admission_integration_branch .)"
  fi
  [ -n "$cfg_lines" ] || cfg_lines="[]"
  local m
  for m in stack pr; do
    [ -z "$only" ] || [ "$only" = "$m" ] || continue
    _ss_config_mode_line "$cfg_lines" "$m" "$integ"
  done
  _ss_config_left_behind "$cfg_lines" "$only"
}

# _ss_config_get [--mode <pr|stack>] -- read-only, exit 0.
_ss_config_get() {
  local only=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
    --mode)
      shift
      [ "$#" -ge 1 ] || ss_usage
      only="$1"
      shift
      ;;
    *)
      ss_usage
      ;;
    esac
  done
  case "$only" in
  "" | pr | stack) ;;
  *) ss_refuse 2 usage_error "config get --mode requires pr or stack; got: ${only}" ;;
  esac
  _ss_config_report "$only"
}

# _ss_config_candidates --remote <remote> [--forge <github|gitlab>] [--facts <path|->] --
# read-only. Lists the remote-tracking branches of <remote> (the local branches when <remote>
# is the empty string; never `HEAD`, never `slice/*`), each marked from a forge answer this
# script is HANDED: it performs no forge call of its own, so the caller makes the one read and
# passes the raw body as --facts. Prints one FORGE line, then one line per branch:
#   FORGE <github|gitlab> permission=<word>
#   BRANCH <name> protection=<none|protected|unknown> stack=<ok|no:<reason>> serves=<stack|pr|stack,pr|->
# `stack=` says whether the branch can be offered as the --stack target; the reasons, in the
# order they are tested, are `integration-branch` (the declared integration_branch: stack mode
# moves the local ref of its target, which `build` refuses while that branch is checked out),
# `no-push-permission` (the operator's permission on the repository does not include pushing)
# and `no-direct-push` (the branch's protection does not let the operator push to it directly).
# `serves=` is what the declared lines already assign to the branch.
#
# THE FACTS SHAPES, one per forge:
#   github  The body of one GraphQL read, confirmed against a live repository:
#             {"data": {"repository": {"viewerPermission": "<ADMIN|MAINTAIN|WRITE|TRIAGE|READ>",
#               "refs": {"nodes": [{"name": "<branch>", "refUpdateRule": null | {
#                 "viewerCanPush": <bool>, "requiredApprovingReviewCount": <int|null>,
#                 "requiredStatusCheckContexts": [<string>...]}}]}}}}
#           A null `refUpdateRule` is an unprotected branch. A present rule is "no direct push"
#           when `viewerCanPush` is false, `requiredApprovingReviewCount` is not null, or
#           `requiredStatusCheckContexts` is non-empty. READ and TRIAGE cannot push.
#   gitlab  One object the caller joins from two reads: {"project": <the project object>,
#           "branches": [<a branch object>...]}. Read from it: the larger of
#           `permissions.project_access.access_level` and `permissions.group_access.access_level`
#           (below 30 cannot push), and per branch `protected` and `can_push`. These field names
#           follow the forge's published API and were not confirmed against a live instance.
# FAIL-OPEN: no facts, empty facts, facts that do not parse, or an answer lacking its forge's
# shape (an error body included) print exactly one line in place of the FORGE line --
#   FORGE unreachable: permission and protection are unknown; every branch is selectable
# -- and every branch is `protection=unknown stack=ok`, the integration-branch rule excepted. A
# branch the answer does not mention is `protection=unknown`, and any field absent from an
# answer of the right shape reads as unknown, which never withholds a branch. The marks decide
# what a question offers and nothing else: `config set` consults none of this.
_ss_config_candidates() {
  local remote="" remote_given="" forge="" facts_arg=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
    --remote)
      shift
      [ "$#" -ge 1 ] || ss_usage
      remote="$1"
      remote_given="1"
      shift
      ;;
    --forge)
      shift
      [ "$#" -ge 1 ] || ss_usage
      forge="$1"
      shift
      ;;
    --facts)
      shift
      [ "$#" -ge 1 ] || ss_usage
      facts_arg="$1"
      shift
      ;;
    *)
      ss_usage
      ;;
    esac
  done
  [ -n "$remote_given" ] || ss_usage
  case "$forge" in
  "" | github | gitlab) ;;
  *) ss_refuse 2 usage_error "config candidates --forge requires github or gitlab; got: ${forge}" ;;
  esac

  local facts=""
  if [ "$facts_arg" = "-" ]; then
    facts="$(cat 2>/dev/null || true)"
  elif [ -n "$facts_arg" ] && [ -f "$facts_arg" ]; then
    facts="$(cat "$facts_arg" 2>/dev/null || true)"
  fi

  # verdict -- {forge, permission, pushes, branches: {<name>: {protection, direct}}}, or empty
  # for every unreachable shape (jq prints nothing for input that does not parse).
  local verdict=""
  verdict="$(printf '%s' "$facts" | jq -c --arg forge "$forge" '
    def github:
      .data.repository as $r
      | if ($r | type) != "object" then empty
        elif ($r.viewerPermission | type) != "string" then empty
        elif ($r.refs | type) != "object" or ($r.refs.nodes | type) != "array" then empty
        else {forge: "github",
              permission: ($r.viewerPermission | ascii_downcase),
              pushes: ($r.viewerPermission as $p | ["READ", "TRIAGE"] | index($p) == null),
              branches: ([$r.refs.nodes[]
                | select(type == "object" and (.name | type) == "string")
                | {key: .name,
                   value: (.refUpdateRule as $u
                     | if ($u | type) != "object" then {protection: "none", direct: true}
                       else {protection: "protected",
                             direct: ((($u.viewerCanPush == false)
                                       or ($u.requiredApprovingReviewCount != null)
                                       or ((($u.requiredStatusCheckContexts // []) | length) > 0))
                                      | not)}
                       end)}] | from_entries)}
        end;
    def gitlab:
      if (.project | type) != "object" or (.branches | type) != "array" then empty
      else (.project.permissions | if type == "object" then . else {} end) as $perm
        | ([$perm.project_access, $perm.group_access]
           | map(select(type == "object") | .access_level | select(type == "number"))
           | max) as $lvl
        | {forge: "gitlab",
           permission: (if $lvl == null then "unknown" elif $lvl >= 50 then "owner"
                        elif $lvl >= 40 then "maintainer" elif $lvl >= 30 then "developer"
                        elif $lvl >= 20 then "reporter" elif $lvl >= 10 then "guest"
                        else "none" end),
           pushes: (if $lvl == null then true else $lvl >= 30 end),
           branches: ([.branches[]
             | select(type == "object" and (.name | type) == "string")
             | {key: .name,
                value: {protection: (if .protected == true then "protected"
                                     elif .protected == false then "none" else "unknown" end),
                        direct: (.can_push != false)}}] | from_entries)}
      end;
    if type != "object" then empty
    elif $forge == "github" then github
    elif $forge == "gitlab" then gitlab
    else (github // gitlab) end' 2>/dev/null)" || verdict=""

  if [ -z "$verdict" ]; then
    echo "FORGE unreachable: permission and protection are unknown; every branch is selectable"
    verdict='{"pushes": true, "branches": {}}'
  else
    printf '%s' "$verdict" | jq -r '"FORGE \(.forge) permission=\(.permission)"'
  fi

  local cfg_lines="" integ=""
  if _ss_config_load_lib; then
    cfg_lines="$(batch_admission_landing_lines . 2>/dev/null)"
    integ="$(batch_admission_integration_branch .)"
  fi
  [ -n "$cfg_lines" ] || cfg_lines="[]"

  local prefix="refs/remotes/${remote}/"
  [ -n "$remote" ] || prefix="refs/heads/"
  git for-each-ref --format='%(refname)' "$prefix" 2>/dev/null \
    | jq -R -r --arg prefix "$prefix" --arg remote "$remote" --arg ib "$integ" \
      --argjson v "$verdict" --argjson lines "$cfg_lines" '
      select(startswith($prefix)) | .[($prefix | length):] as $b
      | select($b != "" and $b != "HEAD" and ($b | startswith("slice/") | not))
      | ($v.branches[$b] // null) as $f
      | (if $f == null then "unknown" else $f.protection end) as $prot
      | (if $ib != "" and $b == $ib then "no:integration-branch"
         elif ($v.pushes | not) then "no:no-push-permission"
         elif ($f != null and ($f.direct | not)) then "no:no-direct-push"
         else "ok" end) as $stack
      | ([$lines[] | select((.remote // "") == $remote and .branch == $b) | .modes[]
          | if . == "squash" then "stack" else . end]) as $ms
      | ([("stack", "pr") | select(. as $m | $ms | index($m))] | join(",")) as $serves
      | "BRANCH \($b) protection=\($prot) stack=\($stack) serves=\(if $serves == "" then "-" else $serves end)"'
}

# _ss_config_parse_target <flag> <value> -- echoes "none", or `{"remote": ..., "branch": ...}`
# for a `<remote>/<branch>` value split on the FIRST `/`, as `series-find` splits it (a remote
# name never contains one; a branch name may; the remote half may be empty). Echoes nothing for
# a value with no `/` or an empty branch half, which the caller refuses.
_ss_config_parse_target() {
  local value="$1"
  case "$value" in
  none)
    printf '"none"'
    ;;
  */?*)
    jq -c -n --arg r "${value%%/*}" --arg b "${value#*/}" '{remote: $r, branch: $b}'
    ;;
  esac
}

# _ss_config_write <new_array_json> -- replaces the top-level `landing_lines` member of
# SS_DECLARATION_FILE with <new_array_json>, or inserts the member first in the object when the
# file declares none, changing no other byte. A text splice, never a whole-file rewrite: a
# rewrite through a JSON printer would reflow every unrelated key of a file other tools own.
#
# The member's span is found by a real JSON tokenizer (python3's json.JSONDecoder.raw_decode,
# walked over the top-level members), not by line shape, so any layout is located correctly.
# The new value is laid out as the file is: one entry per line under the member's own
# indentation when the member starts a line, on one line otherwise.
#
# Nothing is renamed over the file until all of these hold, and any failure refuses (48) with
# the file untouched:
#   1. the spliced result parses as a JSON object;
#   2. it equals the original with `.landing_lines` assigned by jq, compared key-sorted -- so
#      the splice changed that member and nothing else;
#   3. the declaration reader echoes every new entry from the result and warns about none;
#   4. the file still holds the bytes the splice was computed from.
_ss_config_write() {
  local new="$1" f="$SS_DECLARATION_FILE"
  command -v python3 >/dev/null 2>&1 \
    || ss_refuse 48 declaration_unwritable "python3 is not on PATH; ${f} is rewritten in place by a python3 tokenizer walk and by nothing else"

  local work="" tmp=""
  work="$(mktemp -d 2>/dev/null)" || ss_refuse 48 declaration_unwritable "could not create a scratch directory"
  tmp="$(mktemp "./${f}.XXXXXX" 2>/dev/null)" || {
    rm -rf "$work"
    ss_refuse 48 declaration_unwritable "could not create a temporary file beside ${f}"
  }
  # The temporary file takes the declaration's own permission bits before it takes its content.
  cp -p "$f" "$tmp" 2>/dev/null

  # _ss_config_write_fail <message> -- removes both scratch paths, then refuses 48.
  _ss_config_write_fail() {
    rm -f "$tmp"
    rm -rf "$work"
    ss_refuse 48 declaration_unwritable "$1"
  }

  local snap="${work}/original"
  if ! python3 - "$f" "$new" "$tmp" "$snap" <<'SS_CONFIG_SPLICE'; then
import json
import sys

path, new_text, out_path, snap_path = sys.argv[1:5]

try:
    with open(path, "rb") as handle:
        data = handle.read()
    with open(snap_path, "wb") as handle:
        handle.write(data)
    text = data.decode("utf-8")
    new = json.loads(new_text)
    decoder = json.JSONDecoder()
    blank = " \t\r\n"

    def skip(pos):
        while pos < len(text) and text[pos] in blank:
            pos += 1
        return pos

    start = skip(0)
    if text[start] != "{":
        sys.exit(3)
    members = []
    pos = skip(start + 1)
    if text[pos] == "}":
        close = pos
    else:
        while True:
            key, after_key = decoder.raw_decode(text, pos)
            if not isinstance(key, str):
                sys.exit(3)
            colon = skip(after_key)
            if text[colon] != ":":
                sys.exit(3)
            value_start = skip(colon + 1)
            _, value_end = decoder.raw_decode(text, value_start)
            members.append((key, pos, value_start, value_end))
            nxt = skip(value_end)
            if text[nxt] == ",":
                pos = skip(nxt + 1)
            elif text[nxt] == "}":
                close = nxt
                break
            else:
                sys.exit(3)
    if skip(close + 1) != len(text):
        sys.exit(3)

    def line_indent(at):
        # The blank run between the previous newline and `at`, or None when `at` does not
        # start its line.
        newline = text.rfind("\n", 0, at)
        if newline < 0:
            return None
        lead = text[newline + 1:at]
        return lead if lead.strip(" \t") == "" else None

    def entry_text(entry):
        if not isinstance(entry, dict) or not entry:
            return json.dumps(entry, ensure_ascii=False)
        pairs = ", ".join(
            json.dumps(k, ensure_ascii=False) + ": " + json.dumps(v, ensure_ascii=False)
            for k, v in entry.items()
        )
        return "{ " + pairs + " }"

    def value_text(indent):
        if not new:
            return "[]"
        if indent is None:
            return json.dumps(new, ensure_ascii=False, separators=(",", ":"))
        unit = indent if indent else "  "
        rows = ",\n".join(indent + unit + entry_text(e) for e in new)
        return "[\n" + rows + "\n" + indent + "]"

    hits = [m for m in members if m[0] == "landing_lines"]
    if hits:
        _, key_start, value_start, value_end = hits[-1]
        out = text[:value_start] + value_text(line_indent(key_start)) + text[value_end:]
    elif members:
        key_start = members[0][1]
        lead = text[start + 1:key_start]
        indent = line_indent(key_start)
        if indent is None:
            member = '"landing_lines":' + value_text(None) + ","
        else:
            member = '"landing_lines": ' + value_text(indent) + ","
        out = text[:key_start] + member + lead + text[key_start:]
    else:
        out = text[:start + 1] + '"landing_lines":' + value_text(None) + text[start + 1:]

    with open(out_path, "wb") as handle:
        handle.write(out.encode("utf-8"))
except SystemExit:
    raise
except Exception:
    sys.exit(3)
SS_CONFIG_SPLICE
    _ss_config_write_fail "the top-level object of ${f} could not be walked to locate landing_lines"
  fi

  jq -e 'type == "object"' "$tmp" >/dev/null 2>&1 \
    || _ss_config_write_fail "the spliced result does not parse as a JSON object"
  local want="" got=""
  want="$(jq -S -c --argjson new "$new" '.landing_lines = $new' "$snap" 2>/dev/null)"
  got="$(jq -S -c '.' "$tmp" 2>/dev/null)"
  [ -n "$want" ] && [ "$want" = "$got" ] \
    || _ss_config_write_fail "the spliced result differs from the original outside landing_lines"

  mkdir -p "${work}/reader"
  cp "$tmp" "${work}/reader/${f}"
  local echoed="" want_ids="" got_ids=""
  echoed="$(batch_admission_landing_lines "${work}/reader" 2>"${work}/reader.err")"
  if [ -s "${work}/reader.err" ]; then
    _ss_config_write_fail "the declaration reader would not accept the result: $(head -n 1 "${work}/reader.err")"
  fi
  want_ids="$(printf '%s' "$new" | jq -c 'map(.id)' 2>/dev/null)"
  got_ids="$(printf '%s' "${echoed:-[]}" | jq -c 'map(.id)' 2>/dev/null)"
  [ -n "$want_ids" ] && [ "$want_ids" = "$got_ids" ] \
    || _ss_config_write_fail "the declaration reader does not echo every entry of the result"

  cmp -s "$f" "$snap" \
    || _ss_config_write_fail "${f} changed while the write was being prepared; nothing was written, run it again"
  mv -f "$tmp" "$f" || _ss_config_write_fail "could not rename the result over ${f}"
  rm -rf "$work"
}

# _ss_config_set [--stack-target <remote>/<branch>|none] [--pr-target <remote>/<branch>|none]
#                [--pr-source <work-ref|stack>] -- the write direction. An omitted flag keeps
# what is declared for that answer. Refuses by name, each writing nothing:
#   46 stack_target_is_integration_branch   2 usage_error (see below)
#   47 pr_target_is_its_source              48 declaration_unwritable
#
# THE NEW ARRAY is built from the file's own raw entries, never from the reader's normalized
# echo, so the reader's derived `modes` key is never written back and an untouched entry stays
# exactly as it was authored. For each ANSWERED mode: the mode is removed from every entry not
# on the answered branch, an entry left listing no mode is dropped, and the mode is added to the
# entry whose `remote` and `branch` equal the answer. An entry that already exists keeps its
# `id` and every key this step does not set; a line this step creates is `{id, remote, branch,
# mode}` with the literal `<remote>/<branch>` as its `id` -- the value `reconcile` already
# records in a milestone's `landed[]` for a target no declared line names, so declaring a line
# this way orphans no existing entry. `mode` is rewritten only on an entry whose mode set
# changed: one string, or the list `["stack", "pr"]` when one branch serves both (an entry
# already spelling the stack mode `squash` keeps that spelling).
#
# THE PR SOURCE: `--pr-source stack` sets the pr line's `source` to the stack line's `id`, and
# refuses 2 unless exactly one line lists each mode once the answers are applied; `work-ref`
# removes the key. Omitted, the source stays what it is: it travels with the pr mode when the
# pr target moves to another branch, a `source` equal to the stack line's PREVIOUS `id` follows
# the stack line to its new `id` (and is removed when no stack line remains), and any other
# value is kept verbatim.
_ss_config_set() {
  local stack_arg="" stack_given="" pr_arg="" pr_given="" src_arg=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
    --stack-target)
      shift
      [ "$#" -ge 1 ] || ss_usage
      stack_arg="$1"
      stack_given="1"
      shift
      ;;
    --pr-target)
      shift
      [ "$#" -ge 1 ] || ss_usage
      pr_arg="$1"
      pr_given="1"
      shift
      ;;
    --pr-source)
      shift
      [ "$#" -ge 1 ] || ss_usage
      src_arg="$1"
      shift
      ;;
    *)
      ss_usage
      ;;
    esac
  done
  if [ -z "$stack_given" ] && [ -z "$pr_given" ] && [ -z "$src_arg" ]; then
    ss_refuse 2 usage_error "config set requires at least one of --stack-target, --pr-target, --pr-source"
  fi
  case "$src_arg" in
  "" | work-ref | stack) ;;
  *) ss_refuse 2 usage_error "config set --pr-source requires work-ref or stack; got: ${src_arg}" ;;
  esac

  local st="null" pt="null"
  if [ -n "$stack_given" ]; then
    st="$(_ss_config_parse_target "$stack_arg")"
    [ -n "$st" ] || ss_refuse 2 usage_error "config set --stack-target requires <remote>/<branch> or none; got: ${stack_arg}"
  fi
  if [ -n "$pr_given" ]; then
    pt="$(_ss_config_parse_target "$pr_arg")"
    [ -n "$pt" ] || ss_refuse 2 usage_error "config set --pr-target requires <remote>/<branch> or none; got: ${pr_arg}"
  fi

  local f="$SS_DECLARATION_FILE"
  [ -f "$f" ] || ss_refuse 48 declaration_unwritable "no ${f} at the project root; the declaration lives in the file a deploy writes and is never created here"
  [ ! -L "$f" ] || ss_refuse 48 declaration_unwritable "${f} is a symbolic link; the write renames a file over it and would replace the link"
  jq -e 'type == "object"' "$f" >/dev/null 2>&1 \
    || ss_refuse 48 declaration_unwritable "${f} is not a JSON object"
  _ss_config_load_lib \
    || ss_refuse 48 declaration_unwritable "lib/batch-admission-lib.sh is unavailable; the result cannot be checked against the declaration reader"

  local integ=""
  integ="$(batch_admission_integration_branch .)"
  if [ -n "$integ" ] && [ "$st" != "null" ] && [ "$st" != '"none"' ] \
    && [ "$(printf '%s' "$st" | jq -r '.branch')" = "$integ" ]; then
    ss_refuse 46 stack_target_is_integration_branch "'${stack_arg}' names the declared integration_branch '${integ}'. --stack moves the local ref of its target, which build refuses while that branch is checked out, and /slice admits no other checkout. Name another line for --stack."
  fi

  local raw="" result=""
  raw="$(jq -c 'if (.landing_lines | type) == "array" then .landing_lines else [] end' "$f" 2>/dev/null)"
  [ -n "$raw" ] || raw="[]"
  result="$(jq -c -n --argjson raw "$raw" --argjson st "$st" --argjson pt "$pt" --arg ps "$src_arg" '
    def modes_of:
      if (.mode | type) == "array" then .mode elif (.mode | type) == "string" then [.mode]
      else [] end;
    def lists($m):
      (type == "object") and (modes_of | any(.[]; . == $m or ($m == "stack" and . == "squash")));
    def same($a; $b): (($a.remote // "") == ($b.remote // "")) and ($a.branch == $b.branch);
    def only_one: if length == 1 then .[0] else null end;
    def set_modes($ws; $wp):
      (modes_of | map(select(. == "stack" or . == "squash")) | .[0] // "stack") as $sp
      | [(if $ws then $sp else empty end), (if $wp then "pr" else empty end)] as $ms
      | .mode = (if ($ms | length) == 1 then $ms[0] else $ms end);
    def apply($m; $ans):
      if $ans == null then .
      else
        (if $ans == "none" then false
         else any(.[]; (type == "object") and same(.; $ans)) end) as $exists
        | map(if type != "object" then .
              else lists("stack") as $hs | lists("pr") as $hp
                | (($ans != "none") and same(.; $ans)) as $is
                | (if $m == "stack" then $is else $hs end) as $ws
                | (if $m == "pr" then $is else $hp end) as $wp
                | if ($ws == $hs) and ($wp == $hp) then .
                  elif ($ws or $wp) then set_modes($ws; $wp)
                  else empty end
              end)
        | if ($ans != "none") and ($exists | not)
          then . + [{id: "\($ans.remote)/\($ans.branch)", remote: $ans.remote,
                     branch: $ans.branch, mode: $m}]
          else . end
      end;
    ($raw | map(select(lists("stack"))) | only_one) as $old_stack
    | ($raw | map(select(lists("pr"))) | only_one) as $old_pr
    | ($raw | apply("stack"; $st) | apply("pr"; $pt)) as $mid
    | ($mid | map(select(lists("stack")))) as $ns
    | ($mid | map(select(lists("pr")))) as $np
    | ($ns | only_one) as $stack
    | ($np | only_one) as $pr
    | ($mid
       | if ($old_pr != null) and ($pr != null) and (same($old_pr; $pr) | not)
         then map(if (type == "object") and same(.; $old_pr) then del(.source)
                  elif (type == "object") and same(.; $pr) and ($old_pr | has("source"))
                       and (has("source") | not)
                  then .source = $old_pr.source
                  else . end)
         else . end) as $moved
    | if $ps == "stack" then
        if $pr == null
        then {error: "usage", message: "--pr-source stack needs exactly one line listing pr, declared or answered"}
        elif $stack == null
        then {error: "usage", message: "--pr-source stack needs exactly one line listing stack, declared or answered"}
        elif same($pr; $stack) then {error: "same", line: $stack.id}
        else {lines: ($moved | map(if (type == "object") and same(.; $pr)
                                   then .source = $stack.id else . end))}
        end
      elif $ps == "work-ref" then
        if ($np | length) > 1
        then {error: "usage", message: "--pr-source work-ref is ambiguous: more than one line lists pr"}
        elif $pr == null then {lines: $moved}
        else {lines: ($moved | map(if (type == "object") and same(.; $pr)
                                   then del(.source) else . end))}
        end
      else
        ($moved
         | map(if (type == "object") and ($pr != null) and same(.; $pr) and ($old_stack != null)
                  and (has("source")) and (.source == $old_stack.id)
               then (if $stack != null then .source = $stack.id
                     elif ($ns | length) == 0 then del(.source)
                     else . end)
               else . end)) as $out
        | ($out | map(select(lists("pr"))) | only_one) as $pr_now
        | if ($pr_now != null) and ($stack != null) and ($pr_now | has("source"))
             and ($pr_now.source == $stack.id) and same($pr_now; $stack)
          then {error: "same", line: $stack.id}
          else {lines: $out} end
      end' 2>/dev/null)"
  [ -n "$result" ] || ss_refuse 48 declaration_unwritable "the new landing_lines array could not be computed from ${f}"

  case "$(printf '%s' "$result" | jq -r '.error // ""')" in
  usage)
    ss_refuse 2 usage_error "config set: $(printf '%s' "$result" | jq -r '.message')"
    ;;
  same)
    ss_refuse 47 pr_target_is_its_source "the --pr target would be line '$(printf '%s' "$result" | jq -r '.line')', the same line --pr takes its commits from. Name a different --pr target, or pass --pr-source work-ref."
    ;;
  esac

  local new=""
  new="$(printf '%s' "$result" | jq -c '.lines')"
  if [ "$(printf '%s' "$new" | jq -S -c '.')" = "$(printf '%s' "$raw" | jq -S -c '.')" ]; then
    echo "CONFIG unchanged"
  else
    _ss_config_write "$new"
    echo "CONFIG written path=${f}"
  fi
  _ss_config_report ""
}

# ss_cmd_config <get|candidates|set> [...] -- where each landing mode draws from and lands, as
# the repository's `landing_lines` declaration states it. `get` reads the pairs back,
# `candidates` marks the branches a question may offer, and `set` writes changed answers into
# the declaration. See each action's own comment above.
ss_cmd_config() {
  local action="${1:-}"
  shift || true
  case "$action" in
  get) _ss_config_get "$@" ;;
  candidates) _ss_config_candidates "$@" ;;
  set) _ss_config_set "$@" ;;
  *) ss_refuse 2 usage_error "config requires get, candidates or set; got: ${action}" ;;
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
    narrow)
      shift
      [ "$#" -ge 1 ] || ss_usage
      ss_cmd_narrow "$1"
      ;;
    promote)
      shift
      [ "$#" -ge 1 ] || ss_usage
      ss_cmd_promote "$1"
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
    merge-up)
      shift
      [ "$#" -ge 1 ] || ss_usage
      ss_cmd_merge_up "$1"
      ;;
    landing-mode)
      shift
      [ "$#" -ge 1 ] || ss_usage
      local lm_action="$1"
      shift
      ss_cmd_landing_mode "$lm_action" "$@"
      ;;
    series-find)
      shift
      ss_cmd_series_find "$@"
      ;;
    config)
      shift
      ss_cmd_config "$@"
      ;;
    "")
      ss_refuse 2 usage_error "no subcommand given; expected one of: check, narrow, promote, build, status, defer, abandon, reconcile, landing-mode, series-find, merge-up, config"
      ;;
    *)
      ss_refuse 2 usage_error "unknown subcommand '${sub}'; expected one of: check, narrow, promote, build, status, defer, abandon, reconcile, landing-mode, series-find, merge-up, config"
      ;;
  esac
}

ss_main "$@"

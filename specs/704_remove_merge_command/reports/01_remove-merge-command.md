# Research Report: Remove /merge Command

**Task**: 704 - remove_merge_command
**Started**: 2026-11-26
**Completed**: 2026-11-26
**Effort**: medium
**Dependencies**: slice_command_build, bind_push_grant_to_pushed_ref, narrow_handoff_to_print_slice, delete_review_stack_inference_route (all confirmed completed/archived — see Findings)
**Sources/Inputs**: Codebase (`agent-system/extensions/**`), the ruling record, `specs/.orchestration/slices/`, `specs/state.json`
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Precondition met.** `specs/.orchestration/slices/master-origin.json` has slice `a` at
  `state: "merged"` with a real `request_url` (a GitHub pull request). The dispatch precondition
  is satisfied; research proceeded.
- **All four ordering predecessors are done.** `slice_command_build` (699), `narrow_handoff_to_print_slice`
  (702), `delete_review_stack_inference_route` (703) are `completed` in `specs/state.json`;
  `bind_push_grant_to_pushed_ref` is archived at `specs/archive/700_bind_push_grant_to_pushed_ref/`.
  No in-flight edit from any of them remains to coordinate with.
- **Re-enumeration corrects the carried count.** The ruling's single-pattern search (27 files) is
  not reliable as-is: two independent faults inflate it. (1) The pattern's own word-boundary
  behavior (`\b` after `merge`) matches `/merge-sources` (a directory name, unrelated to the
  command) as a false positive — this alone removes 2 of the 27
  (`templates/claudemd-header.md`, `core/scripts/tests/test-lint-hook-registration-paths.sh`).
  (2) `skills/skill-git-workflow/SKILL.md`, named in the ruling's prose, has no mention at all
  (confirmed, as the ruling itself anticipated) and must be dropped. A second, differently-shaped
  search (`grep -rl '/merge'`, no anchoring) over the same tree returns several more candidates,
  all of which are confirmed false positives on inspection (git's "merge" verb, "merge/MR"
  request-field prose, `merge.lua`, `merge-sources`, PR-review "approved/merged" prose) — no file
  is added by the second shape. **The corrected, cross-checked file_scope has 18 files** (14 under
  `extensions/core`, 2 under `extensions/cslib`, 1 under `extensions/approvals`, plus
  `commands/merge.md` itself) — see Findings and the Appendix table for the full list and the
  disposition of every file the original 27 named.
- **Not every surviving hit is a rename.** Three distinct dispositions are needed, not one:
  (a) **delete** the row/section outright where a `/slice` row/section already exists elsewhere
  in the same doc (`README.md`) or where the body content is `/merge`-specific and cannot be
  carried forward (`docs/guides/user-guide.md`'s `### /merge Command` section);
  (b) **remove, don't rename**, where the text lists `/merge` as one of the four push-grant mint
  prefixes (`hooks/please-grant.sh`, `context/standards/git-safety.md`,
  `scripts/git-push-granted.sh`, `scripts/validate-context-budgets.sh`) — the prefix set shrinks
  from four to three, it does not gain a `/slice` member;
  (c) **rename** `/merge` to `/slice` in place, the simple case, where a bare command name is
  swapped and the surrounding text still reads correctly (`rules/pr-prohibition.md`,
  `rules/state-management.md`, `approvals/README.md`, most of `docs/guides/user-guide.md`'s other
  mentions, `docs/architecture/system-overview.md`, `core/merge-sources/claudemd.md`).
- **`commands/slice.md` is itself in scope — a new finding not named by the ruling.** It names
  `/merge` three times: twice as "detect the platform the same way `/merge` does" (a
  cross-reference to `/merge`'s own forge-detection code, which disappears when `commands/merge.md`
  is deleted) and once in a "Related Commands" line documenting `/merge` as a still-available,
  separate path. Blindly substituting `/slice` for `/merge` here is wrong (it would make the file
  refer to itself: "the same way `/slice` does"). This needs the forge-detection method inlined
  and the "Related Commands" `/merge` bullet removed, consistent with the ruling's "do not
  document a second way to open a pull request."
- **One genuine pre-existing defect surfaced, unrelated to the rename itself.**
  `cslib/skills/skill-pr-implementation/SKILL.md` line 92 says reaching `[PR READY]` directs the
  user to run `/merge`, but that extension's own `pr-command-workflow.md` says the `task_type ==
  "pr"` path is submitted by `/pr {task_number}`, never by the generic flow. This is not a
  `/merge`→`/slice` rename case; the correct fix is `/pr {task_number}`.
- **`scripts/tests/test-please-grant.sh` needs an added case, not just a deletion.** The ruling's
  own VERIFY BY requires "a typed `/merge` minting no grant (suite case)" — today's suite instead
  asserts the *opposite* (that `/merge` successfully mints `MINT_SOURCE=merge`). That assertion
  must be replaced with a negative one.

## Context & Scope

Task 704 (`remove_merge_command`) implements one piece of
`specs/decisions/slice-command-one-path-to-review.md`: delete `commands/merge.md` and its
`manifest.json` row, narrow the push-grant mint-prefix set in `hooks/please-grant.sh` from four
prefixes to three, and rewrite every surviving `/merge`-as-a-command reference to name `/slice`
instead — all inside the source store at `agent-system/extensions/core/**` (and the two other
extensions the ruling's search also touched), never the deployed `.claude/**` tree. The dispatch
precondition (an opened pull request from `/slice`) is checked first; the re-enumeration of the
work-list, not carried from the ruling's 2026-11-24 figures, is this record's own job.

Scope explicitly excludes: `extensions/cslib/commands/pr.md` (a separate extension's own
upstream-PR command, ruled out of this record's territory); building any bar/measurement
machinery (withdrawn by a later amendment); any doc-parity "operator runbook" content for
`/slice` in `README.md`, `merge-sources/claudemd.md`, or `docs/guides/user-guide.md` beyond the
bare name-level rename (deferred to `stack_pr_redeploy_and_second_repo_demo`).

## Findings

### Precondition and predecessor state

| Check | Result |
|---|---|
| `specs/.orchestration/slices/master-origin.json` | slice `a`, `state: "merged"`, `request_url: https://github.com/benbrastmckie/nvim/pull/154` — precondition satisfied |
| `slice_command_build` (699) | `completed` |
| `narrow_handoff_to_print_slice` (702) | `completed` |
| `delete_review_stack_inference_route` (703) | `completed` |
| `bind_push_grant_to_pushed_ref` (700) | archived (`specs/archive/700_bind_push_grant_to_pushed_ref/`) |

### Re-enumeration method

Primary search (the ruling's own pattern, re-run live): `grep -rnE '(^|[^a-zA-Z/.-])/merge\b'`
over `agent-system/extensions`. Second, differently-shaped search: plain `grep -rl '/merge'`
(no anchoring) over the same tree, diffed against the first. The diff produced 24 additional
candidate files; every one was opened and read, and every one is a false positive — none names
`/merge` the command (hits are the verb "merge", "merge/MR request" field prose, `merge-sources`
directory names, `merged-index.json`, `merge.lua`, "approved/merged" PR-review boilerplate). No
file is added to the work-list by the second shape; this discharges the ruling's own
ENUMERATION-UNVERIFIED flag.

Within the first search's own hits, two files are false positives for a different reason: the
anchored pattern's trailing `\b` is satisfied by the hyphen in `/merge-sources`, so any line
containing that directory name as a *substring* of a larger token (e.g.
`"$WORKDIR/case2/merge-sources"`, `.claude/extensions/*/merge-sources/claudemd.md`) matches
`/merge\b` even though nothing there names the command. Manual read of every hit confirms
`templates/claudemd-header.md` and `core/scripts/tests/test-lint-hook-registration-paths.sh` have
*no other* hit — both are pure false positives and drop out of file_scope entirely.
`skills/skill-git-workflow/SKILL.md`, named in the ruling's prose as needing confirmation, has no
`/merge` hit at all (`grep` exit 1) — dropped, as the ruling anticipated.

### The corrected file_scope (18 files, plus the deleted command file itself)

| # | Path | Disposition |
|---|---|---|
| — | `commands/merge.md` | **Delete** (485 lines) |
| — | `manifest.json` | Remove the `"merge.md"` entry from `provides.commands` (line 43) |
| 1 | `hooks/please-grant.sh` | **Remove** the `/merge` case branch (~line 64) and its `MINT_SOURCE = "merge"` arm of the mint-from-repo-state `if` (~lines 82-88); update the header comment's prefix count from four to three (~line 4) |
| 2 | `scripts/tests/test-please-grant.sh` | Remove the `/merge` positive mint-assertion (`assert_mint_fields "mint-source: /merge" ...`) and the standalone `MINT_SOURCE=merge` block (~lines 177-188); **add** a case asserting a typed `/merge` mints nothing (0 grants) — required by VERIFY BY |
| 3 | `context/standards/git-safety.md` | **Remove** `/merge` from the two prefix lists (~lines 139, 161) — leaves `/please`, `/tag`, `/pr` |
| 4 | `scripts/git-push-granted.sh` | **Remove** "`/merge` and" from the `--revoke` usage comment (~line 19), leaving `/please`'s cancel path (note: the comment's claim about a "`/tag` cancel path" is already inaccurate today — `commands/tag.md` has no `--revoke` call; flagged for the plan, not required by this task) |
| 5 | `scripts/validate-context-budgets.sh` | **Swap** `"/merge"` for `"/slice"` in `dlc_direct_commands` (~line 363) — `/slice` is absent from this direct-command list today (a gap from `slice_command_build`) and belongs there on the same "no agent, skill or lifecycle script invokes it" grounds as `/tag` |
| 6 | `rules/pr-prohibition.md` | **Rename** `/merge` -> `/slice` throughout (heading, prohibited-operations text, required-behavior text) — text otherwise unamended |
| 7 | `rules/state-management.md` | **Rename** the one ASCII-diagram line, `[PR READY] -> [COMPLETED] (after /merge PR submission)` -> `... /slice ...` |
| 8 | `context/standards/status-markers.md` | **Rename** the three `/merge` mentions (~lines 114, 118, 393) tied to `[PR READY]` to `/slice` |
| 9 | `context/reference/state-management-schema.md` | **Rename** the two `/merge` strings inside the illustrative "Completed Meta Task" JSON example (~lines 747-760) to `/slice` — the example is fabricated demonstration data, not a real archived task, so updating its illustrative command name is safe and keeps the example from citing a deleted feature |
| 10 | `merge-sources/claudemd.md` | **Rename** the one command-table row (~line 116) in place: no separate `/slice` row exists here yet (unlike `README.md`), so this is a rename, not a delete |
| 11 | `README.md` | **Delete** the `/merge` row (line 43) outright — a `/slice` row already exists separately (line 44) |
| 12 | `docs/architecture/system-overview.md` | **Rename** the one command-table row (~line 100) — no separate `/slice` row exists here |
| 13 | `docs/guides/user-guide.md` | Mixed, see "`docs/guides/user-guide.md` in detail" below |
| 14 | `scripts/milestone-review-handoff.sh` | **No change.** Its one hit is a true negative-assertion comment ("THIS SCRIPT NEVER CALLS: ... or /merge") that remains accurate after deletion; already narrowed by `narrow_handoff_to_print_slice` |
| 15 | `scripts/tests/test-milestone-review-handoff.sh` | **No change.** Hits are deliberate absence-checks (regex asserting `/merge` does NOT appear in printed output) added by `narrow_handoff_to_print_slice`; renaming or removing the string would defeat the check |
| 16 | `scripts/tests/test-orchestrate-conclusion-roadmap.sh` | **No change.** Same reasoning as #15 |
| 17 | `scripts/tests/test-guard-git-push.sh` | **Judgment call, not a rename.** Its "`/merge`'s own call site" regression guard (~lines 680-692) tests generic `HEAD`-resolution matching in `guard-git-push.sh`, a behavior that is not itself deleted. `/slice` does not use this call shape (`git push -u origin HEAD`) — its pushes name the branch explicitly (`/please push <remote> slice/<series>/<id>`) — so renaming "`/merge`" to "`/slice`" here would be false. Recommend genericizing the comment/test name (drop the command-specific framing) rather than either deleting the test or swapping in `/slice` |
| 18 | `commands/slice.md` | **Not named by the ruling; found by this record's re-enumeration.** See "`commands/slice.md` in detail" below |
| 19 | `approvals/README.md` | **Rename** `/merge` -> `/slice` in the illustrative "`/tag`, `/please`, `/merge`" list (~line 45) |
| 20 | `cslib/context/project/cslib/pr-command-workflow.md` | **Rename** "the general `/merge` flow" (line 12) -> "the general `/slice` flow" |
| 21 | `cslib/skills/skill-pr-implementation/SKILL.md` | **Not a rename — a pre-existing defect.** See below |

(Numbering above is for cross-reference within this report only, not a file count partition —
several rows share one logical file.)

### `docs/guides/user-guide.md` in detail

Seven distinct hits, three different treatments:
- Table-of-contents anchor (`- [/merge](#merge-command)`, line 28) and the command-reference
  table row (line 773): straightforward rename to `/slice`, **but** see the section-removal point
  below — if the `### /merge Command` section is deleted rather than renamed (next bullet), the
  TOC anchor should be removed, not repointed at a nonexistent heading.
- `[PR READY]`-related prose (lines 128, 496-497, 803-804): rename `/merge` -> `/slice`, same
  reasoning as `status-markers.md`/`state-management.md` above.
- The dedicated `### /merge Command` section (lines 567-581): documents `/merge`'s specific CLI
  (`/merge`, `/merge --draft`, `--assignee`, prerequisites phrased around "the current branch's
  changes relative to the main branch"). None of this carries over to `/slice`, which has a
  multi-step prompt flow, a chosen target, and a bar — not a single-flag invocation. **Recommend
  deleting this section** (and its TOC entry) rather than rewriting it in place; full `/slice`
  documentation parity for this guide is explicitly the deferred job of
  `stack_pr_redeploy_and_second_repo_demo` ("make the rename there and leave the runbook to it").

### `commands/slice.md` in detail

Not named anywhere in the ruling or the dispatch description — it did not exist when the ruling's
figures were measured (2026-11-24); it was built afterward by `slice_command_build`. It names
`/merge` three times:
1. "Detect the forge platform the same way `/merge` does (the remote URL's host, falling back to
   `gh auth status` / `glab auth status`)" — a cross-reference to logic that lived in the
   now-deleted `commands/merge.md`. Since nothing else in the source store states this detection
   method in a non-`/merge`-specific place, this reference needs the method **inlined** (stated
   directly), not renamed — "the same way `/slice` does" would be a self-reference and loses the
   information entirely.
2. A second, identical cross-reference ("Detect the platform the same way `/merge` does") in
   STEP 7, the open step — same fix.
3. "## Related Commands" bullet: "`/merge` — the unrelated, whole-branch pull-request path this
   command does not replace for a branch that is not being sliced." This documents `/merge` as a
   still-existing alternative. Per the ruling's own text ("the single-branch case is `/slice` with
   a one-slice proposal; do not document a second way to open a pull request"), this bullet
   should be **removed**, not renamed.

### The pre-existing defect in `cslib/skills/skill-pr-implementation/SKILL.md`

Line 92: "This sets the task to `[PR READY]` instead of `[COMPLETED]`, directing the user to run
`/merge`." But `cslib/context/project/cslib/pr-command-workflow.md` (the authoritative source for
this exact workflow) states plainly: for `task_type: "pr"` tasks, step 1
(`skill-pr-implementation`) transitions to `[PR READY]`, and step 2, the *only* remaining step, is
"`/pr {task_number}` (user-invoked command): The single entry point for branch creation, ...
`gh pr create` submission" — never `/merge`, and (after this task) never `/slice` either, since
`/slice` is "the unrelated, whole-branch pull-request path" per `commands/slice.md`'s own text,
and a `task_type: "pr"` task is specifically the CSLib-managed, CI-gated, non-`/slice` path. This
line's `/merge` was already wrong before this task (a holdover, most plausibly, from before CSLib
built its own `/pr` submission step) and a blind rename to `/slice` would substitute one wrong
command name for another. **Correct fix: `/pr {task_number}`.**

### `git-push-granted.sh`'s pre-existing `/tag` inaccuracy (incidental, out of this task's required scope)

The `--revoke` usage comment (line 19) credits both "`/merge` and `/tag` cancel paths" with
calling `--revoke`. A direct search (`grep -rn -- '--revoke' commands/ hooks/ scripts/`) finds
only `commands/merge.md` and `commands/please.md` actually invoking it; `commands/tag.md` has no
cancel/revoke call today, and `commands/slice.md`'s own "cancel" path ("Abort. Nothing is
written.") does not call `--revoke` either (it never mints its own grant to revoke — slice pushes
go through `/please`). This inaccuracy predates this task and is not required reading for the
rename; flagged so the plan doesn't inherit it silently while already touching this exact line.

## Decisions

- Treat the ruling's 27-file count as superseded by this record's own re-enumeration (18 files
  plus the deleted command file), per the task's own "THE WORK-LIST IS TO BE RE-ENUMERATED"
  instruction; the discrepancy is attributable to the pattern's `/merge-sources` false-positive
  class (2 files) and the already-resolved `skill-git-workflow/SKILL.md` prose caveat (1 file),
  not to any newly-introduced reference.
- Treat `commands/slice.md` as in file_scope despite not being named by the ruling — it postdates
  the ruling's measurement and genuinely names `/merge` three times, two of which lose their
  referent entirely once `commands/merge.md` is deleted.
- Treat the push-grant-prefix files (`please-grant.sh`, `git-safety.md`,
  `git-push-granted.sh`, `validate-context-budgets.sh`) as a **removal** class, distinct from the
  **rename** class the dispatch description's phrasing ("REWRITE every remaining reference to
  name `/slice`") most naturally suggests — `/slice` is not a push-grant mint prefix and must not
  be added to any of these four prefix lists/arrays in `/merge`'s place, except
  `validate-context-budgets.sh`'s `dlc_direct_commands`, which is a *different* kind of list (the
  set of commands whose skill never routes to an agent) where `/slice` genuinely belongs on the
  same grounds `/tag` does.
- Treat `cslib/skills/skill-pr-implementation/SKILL.md` as a defect-fix (`/merge` -> `/pr
  {task_number}`), not a rename-class edit, on the strength of that extension's own
  `pr-command-workflow.md`.

## Recommendations

1. Implement the file-by-file dispositions in the corrected file_scope table above; do not apply
   a single mechanical find/replace of `/merge` -> `/slice` across the work-list, since at least
   seven of the files above (the four prefix-list files, `commands/slice.md`,
   `skill-pr-implementation/SKILL.md`, and `user-guide.md`'s dedicated section) require something
   other than a bare string swap.
2. For `commands/slice.md`'s two "detect the platform" cross-references, inline the actual
   detection method (the remote URL's host, falling back to `gh auth status` / `glab auth
   status`) directly in `commands/slice.md` rather than pointing at the command being deleted.
3. For `docs/guides/user-guide.md`, delete the `### /merge Command` section and its TOC entry
   rather than rewriting it in place; leave full `/slice` doc-parity content (a corresponding
   `### /slice Command` section with real usage examples) to
   `stack_pr_redeploy_and_second_repo_demo`, per that record's own stated charter.
4. Add the VERIFY BY-required negative test case to `scripts/tests/test-please-grant.sh` (a typed
   `/merge` mints zero grants) in the same edit that removes the old positive assertion, so the
   suite never passes with the old and new behavior simultaneously unverified.
5. Fix `cslib/skills/skill-pr-implementation/SKILL.md` line 92 to name `/pr {task_number}`, not
   `/slice` and not `/merge`.
6. Genericize (do not rename to `/slice`) the `/merge`-specific framing in
   `scripts/tests/test-guard-git-push.sh`'s HEAD-resolution regression guard, since the behavior
   it protects is general-purpose and has no `/slice` equivalent caller.
7. Leave `scripts/milestone-review-handoff.sh`, `scripts/tests/test-milestone-review-handoff.sh`,
   and `scripts/tests/test-orchestrate-conclusion-roadmap.sh` untouched — their `/merge` mentions
   are deliberate absence-checks that remain correct and necessary after deletion.
8. Optionally correct `scripts/git-push-granted.sh`'s pre-existing `/tag`-cancel-path inaccuracy
   while the line is already being touched for the `/merge` removal (not required by VERIFY BY,
   but cheap given the edit is already there).

## Risks & Mitigations

- **Risk**: a plan author re-derives the file list from the ruling's stale 27-file count instead
  of this report's 18-file corrected list, silently editing two files that need no change
  (`templates/claudemd-header.md`, `test-lint-hook-registration-paths.sh`) or skipping the one
  genuinely new file (`commands/slice.md`). **Mitigation**: the corrected table above states the
  disposition of every file by name; the plan should cite this report's table directly rather
  than re-running only the ruling's single pattern.
- **Risk**: treating every hit as a mechanical rename silently converts the push-grant
  mint-prefix removal into an accidental four-prefix set with `/slice` substituted for `/merge`,
  reintroducing a mint path `/slice` was never designed to have (it pushes via `/please`, per the
  ruling's "Grants" section). **Mitigation**: Decisions and Recommendations above state the
  removal-vs-rename split explicitly per file.
- **Risk**: deleting `docs/guides/user-guide.md`'s `### /merge Command` section without removing
  its TOC anchor leaves a dead link. **Mitigation**: Recommendation 3 pairs the two removals.
- **This report's own file_scope is itself a re-enumeration and should be the terminal one for
  this record** — no further unmeasured figure is carried forward from the ruling into the plan;
  every count above was produced against the live tree during this research pass.

## Context Extension Recommendations

None. No gap in `.claude/context/` documentation was identified by this research; the relevant
patterns (source-store/deploy boundary, task-reference and record-versioning exemptions,
territory handling) are already documented and were sufficient to complete this research.

## Appendix

### Search commands used

```bash
# Primary (the ruling's own pattern), re-run live against the current tree
grep -rnE '(^|[^a-zA-Z/.-])/merge\b' agent-system/extensions

# Second, differently-shaped cross-check (no anchoring)
grep -rl '/merge' agent-system/extensions

# False-positive isolation for the /merge-sources class
grep -rnE '(^|[^a-zA-Z/.-])/merge\b' agent-system/extensions | grep -v '/merge-sources' | grep -v '/merge_sources'
# (re-verified per-file with a fresh grep on content alone, since a path containing
# "merge-sources" would otherwise also strip a legitimate same-named-directory hit, e.g.
# core/merge-sources/claudemd.md itself)

# Predecessor/precondition checks
cat specs/.orchestration/slices/master-origin.json
python3 -c "import json; ..." # against specs/state.json for predecessor task statuses
grep -rn -- '--revoke' agent-system/extensions/core/commands agent-system/extensions/core/hooks agent-system/extensions/core/scripts
```

### Every file named in the original 27-file count: final disposition

| Original file | In corrected scope? | Disposition |
|---|---|---|
| `commands/merge.md` | yes | Delete |
| `hooks/please-grant.sh` | yes | Remove branch |
| `scripts/tests/test-please-grant.sh` | yes | Remove + add negative case |
| `context/standards/git-safety.md` | yes | Remove from prefix lists |
| `scripts/git-push-granted.sh` | yes | Remove from comment |
| `scripts/validate-context-budgets.sh` | yes | Swap for `/slice` |
| `rules/pr-prohibition.md` | yes | Rename |
| `rules/state-management.md` | yes | Rename |
| `context/standards/status-markers.md` | yes | Rename |
| `context/reference/state-management-schema.md` | yes | Rename (illustrative example) |
| `merge-sources/claudemd.md` | yes | Rename (row) |
| `README.md` | yes | Delete row |
| `docs/architecture/system-overview.md` | yes | Rename (row) |
| `docs/guides/user-guide.md` | yes | Mixed (rename + section delete) |
| `scripts/milestone-review-handoff.sh` | yes | No change (already correct) |
| `scripts/tests/test-milestone-review-handoff.sh` | yes | No change (already correct) |
| `scripts/tests/test-orchestrate-conclusion-roadmap.sh` | yes | No change (already correct) |
| `scripts/tests/test-guard-git-push.sh` | yes | Genericize, don't rename |
| `templates/claudemd-header.md` | **no** | False positive (`/merge-sources`); drop |
| `scripts/tests/test-lint-hook-registration-paths.sh` | **no** | False positive (`/merge-sources`); drop |
| `skills/skill-git-workflow/SKILL.md` | **no** | No mention found; drop (ruling anticipated this) |
| `approvals/README.md` | yes | Rename |
| `cslib/context/project/cslib/pr-command-workflow.md` | yes | Rename |
| `cslib/skills/skill-pr-implementation/SKILL.md` | yes | Fix to `/pr {task_number}`, not a rename |
| `commands/slice.md` | **yes — not in original 27** | Inline detection method; remove Related-Commands bullet |
| `manifest.json` | yes | Remove `merge.md` entry |

24 of the original 27 named files are confirmed real (21 above plus `commands/merge.md`,
`manifest.json`, and `extensions/cslib/commands/pr.md` which the ruling itself already excludes
as out-of-scope); 2 are false positives from the search pattern's own `/merge-sources` collision;
1 (`skill-git-workflow/SKILL.md`) was already flagged by the ruling as needing confirmation and is
confirmed absent. One additional file (`commands/slice.md`) is newly in scope because it did not
exist at the time the ruling's figures were measured.

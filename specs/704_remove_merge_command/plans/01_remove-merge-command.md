# Implementation Plan: Task #704

- **Task**: 704 - remove_merge_command
- **Status**: [IMPLEMENTING]
- **Effort**: 5.75 hours
- **Dependencies**: slice_command_build, bind_push_grant_to_pushed_ref, narrow_handoff_to_print_slice, delete_review_stack_inference_route (all confirmed done — see Premise Re-Validation)
- **Research Inputs**: specs/704_remove_merge_command/reports/01_remove-merge-command.md
- **Artifacts**: plans/01_remove-merge-command.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`/merge` is removed from the source store, not fixed: its command file and manifest row are
deleted, its push-grant mint branch is taken out of `hooks/please-grant.sh` (leaving `/please`,
`/tag`, `/pr`), and every surviving reference that names it as a command is rewritten to name
`/slice` — except where the honest edit is a removal rather than a rename. Six phases: a
precondition gate that can abort the whole record, four disjoint edit phases grouped by
disposition class (command-surface deletion, push-grant narrowing, rules/context renames,
docs and cross-extension renames), and a terminal redeploy-and-verify phase. All edits land in
`agent-system/extensions/**` (the resolved `source_dir` for `core` is
`/home/benjamin/.config/nvim/agent-system/extensions/core`); nothing is hand-authored under
`.claude/**`.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class figure the dispatch description carries was re-measured live against the
source store on 2026-11-26, after the research pass. Result for each, stated explicitly even
where it only confirms the description:

| Carried claim | Live result (2026-11-26) |
|---|---|
| Source store is the edit target; `source_dir` resolved from `.claude-extensions.json` | **Confirmed.** `extensions.core.source_dir` = `/home/benjamin/.config/nvim/agent-system/extensions/core`. |
| `commands/merge.md` is 485 lines | **Confirmed unchanged.** `wc -l` = 485. |
| Its `manifest.json` row exists | **Confirmed.** Single entry `"merge.md",` at `manifest.json:43` in `provides.commands`. |
| `please-grant.sh` prefix case "near line 64" | **Confirmed.** `/merge|/merge[[:space:]]*)` at line 64. |
| `please-grant.sh` "mint-from-repo-state arm near lines 82 to 88" | **CORRECTED.** That block is not a `/merge`-only arm: line 83 reads `if [ "$MINT_SOURCE" = "merge" ] \|\| [ "$MINT_SOURCE" = "pr" ]; then`. The arm is shared with `/pr` and must survive; only the `merge` disjunct is removed. Deleting the arm as the description's phrasing reads would break `/pr` minting. |
| Header comment's count of recognised prefixes | **Confirmed.** Line 4 says "exactly four literal prompt prefixes -- /please, /merge, /tag, /pr"; becomes three. |
| Ruling's search returned 27 files on 2026-11-24 (`ENUMERATION-UNVERIFIED`) | **Superseded by this record's research and re-confirmed live.** The anchored pattern now returns 24 files; 3 of those are `/merge-sources` false positives by content (`templates/claudemd-header.md`, `scripts/tests/test-lint-hook-registration-paths.sh`, and — by path, not content — the filter collision on `core/merge-sources/claudemd.md`, whose single real hit at line 116 IS in scope). A second, differently shaped search (`grep -rl '/merge'`, unanchored) adds no file. Final work-list: **18 files plus the deleted command file**, itemized in Appendix A. |
| `skills/skill-git-workflow/SKILL.md` named in the ruling, "confirm at research time" | **Confirmed absent (grep exit 1) and dropped**, exactly as the ruling anticipated. |
| `templates/claudemd-header.md` named in the dispatch as needing the rename | **Dropped.** Its only hit is `.claude/extensions/*/merge-sources/claudemd.md` in an HTML comment at line 6 — a directory name, not the command. No edit. |
| Dispatch precondition: a `/slice`-opened pull request exists | **Satisfied.** `specs/.orchestration/slices/master-origin.json` carries slice `a` at `state: "merged"` with `request_url: https://github.com/benbrastmckie/nvim/pull/154`. Re-checked by Phase 1 at implementation time, since the state could change. |
| `extensions/cslib/commands/pr.md` out of scope | **Confirmed.** No hit in that file and no edit planned. |
| Two of the 27 deleted by `delete_review_stack_inference_route`, four edited by `narrow_handoff_to_print_slice` | **Confirmed settled.** No in-flight predecessor edit remains; the three handoff/roadmap test files now hold deliberate `/merge`-absence assertions that must NOT be touched. |

One figure is NEW to this plan and was not in the description or the report: a fresh baseline of
`bash .claude/scripts/generate-context-line-counts.sh --check` run at plan time reports
**608 entries, 608 exact, 0 mismatch, 0 null, 0 missing source — CHECK PASSED**. The VERIFY BY
item is therefore a regression check against a currently clean baseline, not a pre-existing
failure to fix.

### Research Integration

The research report's corrected 18-file enumeration and its three-way disposition split
(delete / remove-don't-rename / rename) are adopted wholesale and are the plan's work-list; the
ruling's stale 27-file count is not used. Four of the report's findings materially shape the
phases:

- **`commands/slice.md` is in scope** though no ruling or description names it — it postdates the
  ruling's measurement and names `/merge` three times, two of which (cross-references to
  `/merge`'s own forge-detection logic) lose their referent the moment `commands/merge.md` is
  deleted. Phase 2 inlines that method and removes the "Related Commands" bullet.
- **The push-grant prefix files are a removal class, not a rename class.** `/slice` is not a mint
  prefix and must not be substituted into `please-grant.sh`, `git-safety.md`, or
  `git-push-granted.sh`. The one exception is `validate-context-budgets.sh`'s
  `dlc_direct_commands`, a different kind of list, where `/slice` genuinely belongs.
- **`test-please-grant.sh` needs an added negative case**, not just a deletion — today it asserts
  the opposite of the VERIFY BY requirement.
- **`skill-pr-implementation/SKILL.md` carries a pre-existing defect**, not a rename case: the
  correct command there is `/pr {task_number}`, per that extension's own
  `pr-command-workflow.md`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set; no roadmap phases
are added. This record implements one row of
`specs/decisions/slice-command-one-path-to-review.md` ("One survivor, and what is deleted", row 4).

## Goals & Non-Goals

**Goals**:
- Delete `commands/merge.md` and its `manifest.json` row so the command no longer exists.
- Narrow `hooks/please-grant.sh` from four recognised prefixes to three, with suite coverage
  proving a typed `/merge` now mints nothing and `/please`, `/tag`, `/pr` mint as before.
- Leave `rules/pr-prohibition.md`'s prohibitions textually unchanged in substance while naming
  `/slice`.
- Leave no file in the source store naming `/merge` as a command, under two differently shaped
  searches.
- Keep `commands/slice.md` self-contained: forge detection stated, not cross-referenced to a
  deleted file, and no second documented path to a pull request.

**Non-Goals**:
- Building `/merge`'s stack mode, or any replacement for it.
- `/slice` documentation parity or the operator runbook in `README.md`,
  `merge-sources/claudemd.md`, or `docs/guides/user-guide.md` — deferred to
  `stack_pr_redeploy_and_second_repo_demo`, which re-reads all three. This plan makes the
  name-level rename only.
- Editing `extensions/cslib/commands/pr.md` (outside the ruling).
- Touching `scripts/milestone-review-handoff.sh`,
  `scripts/tests/test-milestone-review-handoff.sh`, or
  `scripts/tests/test-orchestrate-conclusion-roadmap.sh` — their `/merge` mentions are deliberate
  absence-assertions that stay correct and necessary after deletion.
- Any write under `.claude/**` other than the regeneration `deploy-headless.sh` performs itself.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A mechanical `/merge` -> `/slice` replacement is applied across the work-list, silently adding `/slice` as a push-grant mint prefix it was never designed to have | H | M | Phase 3 states the removal-class edits line by line and forbids substitution; Appendix A gives every file's disposition by name. No phase authorizes a tree-wide replace. |
| Deleting the `please-grant.sh` arm at lines 83-89 instead of only its `merge` disjunct silently breaks `/pr` grant minting | H | M | Premise Re-Validation records the live shape; Phase 3's task text names the exact disjunct to drop and the exact surviving condition. The suite's `/pr` mint case is the detector. |
| `manifest.json` row removed while `commands/merge.md` still exists (or the reverse) leaves a hard `check-extension-docs.sh` failure between commits | M | M | Phase 2 is declared `Commit Mode: atomic-batch`: the file deletion, the manifest row, and the `core/README.md` row land in one commit. |
| `core/README.md`'s `/merge` row is deleted in a later phase than the manifest row, tripping the "command listed in manifest but not mentioned in README.md" rule in between | M | L | The README row deletion is moved into Phase 2 alongside the manifest row rather than into the docs phase, for exactly this reason. |
| `docs/guides/user-guide.md`'s `### /merge Command` section is deleted but its TOC anchor is left pointing at a dead heading | M | M | Phase 5 pairs the two removals in one task and verifies no `#merge-command` anchor survives. |
| A context-file edit changes a line count, breaking the hard `INDEX_TRUTH_GATE_MODE` doc-lint rule | M | L | Phase 3's context edit is an in-line token removal with a `wc -l` before/after check; Phase 4 owns `index-entries.json` and runs the reconciliation for every context file this task touches. |
| The command-table rows renamed to `/slice` keep `/merge`'s description text, shipping a false one-liner about `/slice` into every consumer's CLAUDE.md | M | H | **Deliberate deviation, documented**: the three table rows get the name rename AND their single description cell replaced with the `/slice` wording already live at `core/README.md:44`, verbatim. The dispatch's "change nothing else in it" is honored in substance (no runbook, no new section, one cell); if a reviewer prefers strict name-only, the description cell is the single thing to revert. |
| A stale `.claude/commands/merge.md` survives the redeploy and reads as an orphan | M | M | Phase 6 verifies its absence and, if present, removes the stale deployed artifact (a disposable deploy artifact, not a hand-patch) and re-runs the verify. |
| A concurrent sibling (`696`, which declares `__WHOLE_TREE__`) regenerates the tree during Phase 6 | M | M | Phase 6 declares `__WHOLE_TREE__` so batch admission serializes the two; per the territory note, re-read before editing, stage only this task's hunks, and report any foreign commit or running build rather than proceeding. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3, 5 | 1 |
| 3 | 4 | 3 |
| 4 | 6 | 2, 3, 4, 5 |

Phases within the same wave can execute in parallel. Phase 4 follows Phase 3 because both touch
`context/` files whose `line_count` entries live in one generated file, and only Phase 4 owns
that reconciliation.

---

### Phase 1: Confirm the dispatch precondition and the work-list [COMPLETED]

**Goal**: Establish, before any edit, that a `/slice`-opened pull request exists and that the
plan's work-list still matches the tree. This phase can abort the record.

**Tasks**:
- [x] Read every series file under `specs/.orchestration/slices/` and find a slice whose `state`
      is `open` or `merged` AND which carries a non-empty `request_url`. At plan time
      (2026-11-26) `master-origin.json` slice `a` is `state: "merged"` with
      `request_url: https://github.com/benbrastmckie/nvim/pull/154`. *(completed: re-confirmed live at implementation time, same slice/state/url)*
- [x] If no such slice exists, STOP: change nothing, return `blocked`, and name the operator step
      owed — one slice pushed by a typed `/please` grant, then `/slice` to open the request. A
      dependency edge cannot express an operator action, so the edge onto `slice_command_build`
      is necessary and not sufficient. *(completed: not triggered -- precondition satisfied)*
- [x] Re-run both enumerations from the source store root and diff against Appendix A:
      `grep -rnE '(^|[^a-zA-Z/.-])/merge\b' agent-system/extensions` and
      `grep -rl '/merge' agent-system/extensions`. Do NOT post-filter with
      `grep -v '/merge-sources'`: that string occurs in `core/merge-sources/claudemd.md`'s own
      PATH and silently drops its one real hit. Check the three known false positives by content
      instead. *(completed: anchored search is an EXACT MATCH against Appendix A's 24-file set)*
- [x] If either search names a file absent from Appendix A, classify it (real hit vs.
      `/merge-sources` collision vs. deliberate absence-assertion) and add it to the owning
      phase's `Files to modify` before proceeding; record the addition via `issue-record.sh`.
      *(completed: unanchored search added ~23 extra hits, all classified as content false positives naming no /merge command; zero additions needed; recorded via issue-record.sh)*

**Timing**: 0.25 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: The phase writes nothing, so the `prose` row's diff read-through is
vacuously complete; its own evidence is the series-file read and the two greps it performs.

**Scope Hypothesis**: The work-list is 18 files plus `commands/merge.md`, and the slice
precondition is satisfied — both measured at plan time on 2026-11-26. Confirm both with the two
searches and the series-file read above before any edit; neither figure is carried.

**Files to modify**:
- none planned (read-only gate)

**Verification**:
- A named series file, slice id, state, and `request_url` are quoted in the phase's progress note.
- The two searches' file lists are reconciled against Appendix A with every difference classified.

---

### Phase 2: Delete the /merge command surface and repair commands/slice.md [COMPLETED]

**Goal**: `/merge` ceases to exist as a command — file, manifest row, and README row gone — with
`commands/slice.md` left self-contained rather than pointing at a deleted file.

**Tasks**:
- [x] BEFORE deleting anything, copy out the forge-detection substance from
      `commands/merge.md`'s `### STEP 2: Detect Platform` (lines 87-120; the substance is at
      92-106): read `git remote get-url origin`; if the URL contains `github.com` or matches
      `github:` the platform is GitHub, if it contains `gitlab.com` or matches `gitlab:` it is
      GitLab; if the URL is inconclusive, fall back to whichever of `gh auth status` /
      `glab auth status` succeeds; if neither resolves, stop and report that the platform cannot
      be determined. *(completed)*
- [x] `commands/slice.md:138`: replace "Detect the forge platform the same way `/merge` does (the
      remote URL's host, falling back to `gh auth status` / `glab auth status`)" with the method
      stated inline, per the text captured above. Do NOT write "the same way `/slice` does" — that
      is a self-reference and loses the information. *(completed)*
- [x] `commands/slice.md:411`: same treatment for "Detect the platform the same way `/merge` does."
      in STEP 7. Keep it to one sentence, pointing at the fuller statement earlier in the file
      rather than repeating all of it. *(completed: points at "STEP 2's candidate list above")*
- [x] `commands/slice.md:461`: DELETE the "## Related Commands" bullet beginning
      "`/merge` — the unrelated, whole-branch pull-request path…". Do not rename it: the ruling
      forbids documenting a second way to open a pull request. *(completed)*
- [x] Delete `agent-system/extensions/core/commands/merge.md`. *(completed)*
- [x] Remove the single `"merge.md",` entry at `agent-system/extensions/core/manifest.json:43`
      from `provides.commands`, leaving the surrounding array valid JSON (`python3 -I -c 'import
      json,sys; json.load(open(...))'` as the check). *(completed)*
- [x] Delete the `/merge` table row at `agent-system/extensions/core/README.md:43`. This is a
      DELETE, not a rename: a `/slice` row already exists at line 44 (confirmed live). Removing
      it here, not in Phase 5, keeps it in the same commit as the manifest row — the
      `check-extension-docs.sh` rule fires on "command listed in manifest but not mentioned in
      README.md", so README-removed/manifest-kept is a hard failure. *(completed)*
- [x] Commit all of the above as one commit. *(completed)*

**Timing**: 1.0 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's four `Files to modify` paths, run as one multi-path invocation, is the covering check: it
resolves and runs the selector's entire returned set for those paths (50 suites at plan time,
spanning the manifest/registration, deploy-propagation and run-all families), which a single-file
`local` pass would not reach for a `provides.commands` change.

**Scope Hypothesis**: `commands/merge.md` is 485 lines and its manifest entry is the one line 43;
`core/README.md:43` is the `/merge` row and `:44` is an existing `/slice` row. All re-measured
2026-11-26 — confirm with `wc -l`, `grep -n 'merge.md' manifest.json`, and `sed -n '43,44p'
README.md` immediately before editing, since a sibling may have shifted line numbers.

**Files to modify**:
- `agent-system/extensions/core/commands/merge.md` - deleted outright (485 lines)
- `agent-system/extensions/core/manifest.json` - remove the `"merge.md"` entry from `provides.commands`
- `agent-system/extensions/core/commands/slice.md` - inline forge detection at two call sites; delete the `/merge` Related-Commands bullet
- `agent-system/extensions/core/README.md` - delete the `/merge` command-table row

**Verification**:
- `commands/merge.md` absent from the source store; `manifest.json` parses and no longer lists it.
- `grep -nE '(^|[^a-zA-Z/.-])/merge\b' commands/slice.md README.md` returns nothing.
- `commands/slice.md` states the detection method in full at the first site and reads correctly at
  both; no "Related Commands" entry for a second pull-request path survives.
- The `verify-touched.sh` invocation named in the Tier Justification runs green.

---

### Phase 3: Narrow the push-grant mint-prefix set from four to three [COMPLETED]

**Goal**: A typed `/merge` mints nothing; `/please`, `/tag`, `/pr` mint exactly as before; every
prefix enumeration in prose and code reads three, not four.

**Tasks**:
- [x] `hooks/please-grant.sh:64-66`: delete the `/merge|/merge[[:space:]]*)` case branch together
      with its `MINT_SOURCE="merge"` assignment. `/please`, `/tag`, `/pr` and the `*)` silent-exit
      branch are untouched. *(completed)*
- [x] `hooks/please-grant.sh:83`: remove ONLY the `[ "$MINT_SOURCE" = "merge" ] ||` disjunct,
      leaving `if [ "$MINT_SOURCE" = "pr" ]; then`. Do NOT delete the arm — it is shared with
      `/pr` and deleting it would break `/pr` minting (see Premise Re-Validation). *(completed)*
- [x] `hooks/please-grant.sh:82`: update the section comment `# --- /merge, /tag, /pr: mint from
      repo state …` to name `/tag, /pr`. *(completed)*
- [x] `hooks/please-grant.sh:4`: change "Recognises exactly four literal prompt prefixes --
      /please, /merge, /tag, /pr" to three prefixes, `/please, /tag, /pr`. Leave the rest of the
      header's empirical notes intact. *(completed: also fixed the matching "four prefixes" -> "three prefixes" wording in the `*)` branch's own comment, the file's only other count statement)*
- [x] `scripts/tests/test-please-grant.sh:179`: delete the
      `assert_mint_fields "mint-source: /merge" "/merge" push_branch origin feature-x 0` call.
      Keep the `/pr` and `/tag` calls below it unchanged. *(completed)*
- [x] `scripts/tests/test-please-grant.sh:183-188`: replace the `MINT_SOURCE=merge` block with a
      NEGATIVE case — mint into a fresh fixture with `run_mint_in "$repo" "/merge"`, then assert
      `grant_count_in "$repo"` is 0 and pass with a message naming "typed /merge mints no grant".
      This is the VERIFY BY suite case; the old positive assertion and the new negative one must
      never coexist. *(completed)*
- [x] `scripts/tests/test-please-grant.sh:177`: update the section comment to name only `/tag` and
      `/pr` as mint-from-repo-state cases. *(completed)*
- [x] `scripts/tests/test-guard-git-push.sh:679-693`: genericize, do not rename. The regression it
      guards (HEAD resolution landing on the branch name the mint hook recorded, not the literal
      "HEAD") is general-purpose and `/slice` has no equivalent caller — its pushes name the
      branch explicitly via `/please` — so writing `/slice` here would be false, and deleting the
      test would lose real coverage. Drop the command name from the banner comment, the
      `common_test_pass` message and the `common_test_fail` message, describing the subject as
      "a push_branch grant whose REF is a branch name". Change the fixture's final
      `mint_grant_in … "x" merge` argument to `pr`, a surviving mint source producing the same
      `push_branch`/branch-name-REF shape — first confirm `guard-git-push.sh` does not gate on
      `MINT_SOURCE` values; if it does, keep the fixture's literal and note why. *(completed: confirmed guard-git-push.sh has no MINT_SOURCE gating, so the pr-sourced fixture swap is safe)*
- [x] `context/standards/git-safety.md:139` and `:161`: remove `/merge` from both prefix
      enumerations, leaving `/please`, `/tag`, `/pr` (line 139) and `/tag`, `/pr` as the wrapper's
      other callers (line 161). Do NOT substitute `/slice`: it is not a mint prefix. Keep this an
      in-line token removal that neither adds nor removes a line — run `wc -l` before and after
      and confirm the count is identical. If the count does change, say so in the progress note;
      Phase 4 owns the `index-entries.json` reconciliation that covers it. *(completed: line 161's pre-existing text named only "/merge, /tag" -- no /pr was ever listed there -- so the edit removes "/merge" leaving "/tag", a pre-existing omission of /pr left as-is since fixing it would expand beyond this phase's scope. wc -l confirms 706 -> 706, unchanged)*
- [x] `scripts/git-push-granted.sh:19`: remove "/merge and" from the `--revoke` usage comment.
      Permitted but not required while the line is open: the same comment's "/tag cancel paths"
      claim is already inaccurate (`commands/tag.md` has no `--revoke` call). Correcting it must
      not expand beyond this one comment line. *(completed: left the pre-existing /tag inaccuracy untouched, as permitted)*
- [x] `scripts/validate-context-budgets.sh:363`: in `dlc_direct_commands`, swap `"/merge"` for
      `"/slice"`. This is the one list where substitution is correct — it enumerates commands no
      agent, skill, or lifecycle script invokes, which is true of `/slice` on the same grounds as
      `/tag`. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's seven `Files to modify` paths, run as one multi-path invocation, is the covering check: it
resolves and runs the selector's entire returned set for those paths (9 suites at plan time,
including the hook's own enumerated dependents), which a single-module `local` pass would not
reach.

**Scope Hypothesis**: Seven files, with the hook's edits at lines 4, 64-66, 82 and 83 and the
suite's at 177-188 — all re-measured 2026-11-26. Confirm each line number with a fresh
`grep -nE '(^|[^a-zA-Z/.-])/merge\b' <file>` immediately before editing.

**Files to modify**:
- `agent-system/extensions/core/hooks/please-grant.sh` - delete the `/merge` case branch; drop the `merge` disjunct from the shared mint arm; fix the prefix count and section comment
- `agent-system/extensions/core/scripts/tests/test-please-grant.sh` - replace the positive `/merge` mint assertions with a negative zero-grant case
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - genericize the HEAD-resolution guard's framing; repoint its fixture's mint source
- `agent-system/extensions/core/scripts/git-push-granted.sh` - remove `/merge` from the `--revoke` usage comment
- `agent-system/extensions/core/scripts/validate-context-budgets.sh` - swap `/merge` for `/slice` in `dlc_direct_commands`
- `agent-system/extensions/core/context/standards/git-safety.md` - remove `/merge` from both prefix enumerations

**Verification**:
- `bash .claude/scripts/tests/run-all.sh --only test-please-grant.sh,test-guard-git-push.sh` green,
  with the new negative case present and passing.
- `grep -nE '(^|[^a-zA-Z/.-])/merge\b'` over all seven files returns nothing.
- `grep -n 'MINT_SOURCE' hooks/please-grant.sh` shows `please`, `tag`, `pr` and no `merge`; the
  `/pr` mint arm is intact.
- `wc -l context/standards/git-safety.md` unchanged from its pre-edit value.
- The `verify-touched.sh` invocation named in the Tier Justification runs green.

---

### Phase 4: Rename the command in rules and context records [COMPLETED]

**Goal**: The rules and context records that name `/merge` as the user-invoked PR step name
`/slice` instead, with their prohibitions and transition semantics textually unchanged, and the
generated `line_count` surface reconciled.

**Tasks**:
- [x] `rules/pr-prohibition.md`: rename `/merge` to `/slice` at all five sites — the `why-eager`
      HTML comment (line 5), the `### 3. Autonomous /merge Invocation` heading (38), the two
      sentences under it (40), the required-behavior step (48), and the closing sentence (50).
      Change nothing else: the rule binds unamended in substance. *(completed)*
- [x] `rules/state-management.md:58`: rename the one ASCII-diagram line
      `[PR READY] -> [COMPLETED] (after /merge PR submission)`. *(completed)*
- [x] `context/standards/status-markers.md:114`, `:118`, `:393`: rename the three `[PR READY]`-tied
      mentions. *(completed)*
- [x] `context/reference/state-management-schema.md:757` and `:760`: rename the two `/merge`
      strings inside the illustrative "Completed Meta Task" JSON example. This is fabricated
      demonstration data, not a real archived task, so the rename keeps the example from citing a
      deleted feature. *(completed: the illustrative `.claude/commands/merge.md` path string on
      the line just above was left untouched -- it is a fixture-data filename, not an anchored
      `/merge` command hit, and the task names only these two strings)*
- [x] Keep every edit above an in-place token swap: `/merge` and `/slice` differ in length, so
      re-wrapping a line is the one thing that can move a line count. Run `wc -l` on
      `context/standards/status-markers.md`,
      `context/reference/state-management-schema.md` and
      `context/standards/git-safety.md` (Phase 3's file) before and after. *(completed: 601, 814,
      706 before and after -- all three unchanged)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --check`. The DEPLOYED copy is
      required: the source-store copy refuses to run with a "must run from a deployed scripts/
      tree" error, even though the script reads and writes the SOURCE `index-entries.json`. No
      redeploy is needed first. Baseline at plan time was 608/608 exact. *(completed: 608
      entries, 608 exact, 0 mismatch, 0 null, 0 missing source -- CHECK PASSED)*
- [x] If the check reports any mismatch for a file this task touched, run
      `bash .claude/scripts/generate-context-line-counts.sh --write` (which rewrites
      `agent-system/extensions/core/index-entries.json` surgically, line_count values only) and
      re-run `--check` until clean. `INDEX_TRUTH_GATE_MODE` defaults to `hard`, so a mismatch is a
      commit-blocking doc-lint failure, not an advisory. *(completed: not triggered -- no
      mismatch, so index-entries.json needed no write)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's five `Files to modify` paths, run as one multi-path invocation, is the covering check: the
selector returns 12 real suites and no unmapped path for this set at plan time, and the edits
change prose only, with no code surface a broader tier would reach.

**Scope Hypothesis**: Eleven rename sites across four files (pr-prohibition 5, state-management 1,
status-markers 3, state-management-schema 2), and `index-entries.json` needs no change because
every edit is in-place. Confirm the sites with a fresh per-file `grep -nE
'(^|[^a-zA-Z/.-])/merge\b'`, and confirm the no-change hypothesis with the `--check` run, which
is the authority on it.

**Files to modify**:
- `agent-system/extensions/core/rules/pr-prohibition.md` - rename five `/merge` sites to `/slice`; substance unchanged
- `agent-system/extensions/core/rules/state-management.md` - rename the one transition-diagram line
- `agent-system/extensions/core/context/standards/status-markers.md` - rename three `[PR READY]` mentions
- `agent-system/extensions/core/context/reference/state-management-schema.md` - rename two strings in the illustrative JSON example
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` values, only if `--check` reports a mismatch for a touched context file

**Verification**:
- `grep -nE '(^|[^a-zA-Z/.-])/merge\b'` over all four prose files returns nothing.
- `git diff` on `rules/pr-prohibition.md` shows only `/merge` -> `/slice` substitutions — no other
  word changed, no prohibition weakened or added.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports CHECK PASSED.
- The `verify-touched.sh` invocation named in the Tier Justification runs green.

---

### Phase 5: Rename the command in docs, tables, and other extensions [COMPLETED]

**Goal**: No doc or cross-extension file names `/merge` as a command, with `/merge`-specific
documentation removed rather than rewritten, and the one pre-existing CSLib defect fixed to name
the right command.

**Tasks**:
- [x] `merge-sources/claudemd.md:116`: rename the command-table row's two `/merge` cells to
      `/slice`, and replace its description cell ("Create pull/merge request for current branch
      (user-only)") with the `/slice` wording already live at `core/README.md:44`, verbatim. No
      `/slice` row exists in this file, so this is a rename, not a delete. The description swap is
      a documented deviation from the dispatch's "change nothing else in it": keeping `/merge`'s
      description under `/slice`'s name would ship a false one-liner into every consumer's
      generated CLAUDE.md. One table cell only — no new section, no runbook. *(completed)*
- [x] `docs/architecture/system-overview.md:100`: same treatment for the one command-table row. *(completed)*
- [x] `docs/guides/user-guide.md:773`: same treatment for the command-reference table row. *(completed)*
- [x] `docs/guides/user-guide.md`: DELETE the dedicated `### /merge Command` section — line 567
      through the line immediately before `### /please Command` (line 586 at plan time). Its
      content is `/merge`-specific (`/merge`, `/merge --draft`, `--assignee`, prerequisites
      phrased around the current branch versus main) and none of it carries over to `/slice`'s
      multi-step prompt flow, chosen target, and bar. A real `### /slice Command` section is
      `stack_pr_redeploy_and_second_repo_demo`'s job, not this record's. *(completed: deletion left `/spawn Command` directly followed by `/please Command` with correct separator spacing)*
- [x] `docs/guides/user-guide.md:28`: DELETE the TOC entry `- [/merge](#merge-command)` rather
      than repointing it — the heading it anchors is gone. Pair this with the section deletion in
      one edit so no dead anchor is ever committed. *(completed)*
- [x] `docs/guides/user-guide.md:128`, `:496`, `:497`, `:803`, `:804`: rename `/merge` to `/slice`
      in the `[PR READY]` prose, same reasoning as `status-markers.md`. *(completed, at the file's post-deletion shifted line numbers)*
- [x] `approvals/README.md:45`: rename `/merge` to `/slice` in the illustrative
      "`/tag`, `/please`, `/merge`" list. *(completed)*
- [x] `cslib/context/project/cslib/pr-command-workflow.md:12`: rename "general `/merge` flow" to
      "general `/slice` flow". *(completed)*
- [x] `cslib/skills/skill-pr-implementation/SKILL.md:92`: this is NOT a rename. Replace `/merge`
      with `/pr {task_number}`. That extension's own `pr-command-workflow.md` makes `/pr
      {task_number}` the single entry point for a `task_type: "pr"` task's submission; `/merge`
      was already wrong there and `/slice` would be equally wrong, since `/slice` is explicitly
      the unrelated whole-branch path. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's six `Files to modify` paths, run as one multi-path invocation, is the covering check: it
resolves and runs the selector's entire returned set for those paths (46 suites at plan time,
spanning the doc-lint, task-reference and record-version families), and the edits touch prose
only, with no code or schema surface a broader tier would reach.

**Scope Hypothesis**: Six files and 14 edit sites, with `user-guide.md`'s dedicated section
spanning 567 to the line before 586 — all measured 2026-11-26. Confirm the section's bounds with
`grep -n '^### ' docs/guides/user-guide.md` immediately before deleting, since the next heading's
line number is what fixes the end of the range.

**Files to modify**:
- `agent-system/extensions/core/merge-sources/claudemd.md` - rename the command-table row and replace its description cell
- `agent-system/extensions/core/docs/architecture/system-overview.md` - same for the one table row
- `agent-system/extensions/core/docs/guides/user-guide.md` - delete the `### /merge Command` section and its TOC anchor; rename the table row and five prose mentions
- `agent-system/extensions/approvals/README.md` - rename the illustrative command list
- `agent-system/extensions/cslib/context/project/cslib/pr-command-workflow.md` - rename "general /merge flow"
- `agent-system/extensions/cslib/skills/skill-pr-implementation/SKILL.md` - replace `/merge` with `/pr {task_number}` (defect fix, not a rename)

**Verification**:
- `grep -nE '(^|[^a-zA-Z/.-])/merge\b'` over all six files returns nothing.
- `grep -n 'merge-command' docs/guides/user-guide.md` returns nothing (no dead anchor).
- `grep -n '^### ' docs/guides/user-guide.md` shows `### /spawn Command` followed directly by
  `### /please Command`.
- No `### /slice Command` section was added anywhere (that is the successor record's job).
- The `verify-touched.sh` invocation named in the Tier Justification runs green.

---

### Phase 6: Redeploy and discharge the VERIFY BY criteria [COMPLETED]

**Goal**: The source-store removal is reflected in a deployed tree with `commands/merge.md` absent,
and every VERIFY BY criterion is observed rather than asserted.

**Tasks**:
- [x] Re-read the territory note before touching anything: sibling task 696 also declares
      `__WHOLE_TREE__` for this cycle. If a foreign commit, a foreign uncommitted modification, or
      a build this phase did not start is observed, STOP and report it after checking `git log` to
      confirm the work is not this task's own. *(completed: task 696 already reached status
      "implemented" with its own redeploy complete before this phase started; no foreign running
      build observed; numerous OTHER sibling tasks have unrelated uncommitted changes elsewhere
      in specs/**, none overlapping this task's file_scope)*
- [x] Redeploy with the bounded-wait idiom: `timeout 540 bash .claude/scripts/deploy-headless.sh`,
      with the Bash tool's own `timeout` parameter raised to `600000` (NOT its 120000ms default) —
      `context/patterns/external-process-wait.md` Rule 1. *(completed)*
- [x] Confirm `.claude/commands/merge.md` is absent from the deployed tree. If the redeploy left
      it behind, delete the stale deployed file (a disposable deploy artifact, not a hand-patch —
      `rules/source-store-deploy-boundary.md` forbids hand-AUTHORING there, not removing an
      orphan) and re-run the deploy verify. Record either outcome via `issue-record.sh`. *(completed:
      first redeploy's own verify FAILed on gate 13's orphan detection naming exactly this stale
      file; removed it and re-ran deploy-headless.sh, which then reported PASS -- 41 check(s), 0
      failure(s), RESULT=landed_verify_clean. Recorded via issue-record.sh.)*
- [x] Re-run the ruling's own search over the source store:
      `grep -rnE '(^|[^a-zA-Z/.-])/merge\b' agent-system/extensions`. The only surviving hits must
      be the three `/merge-sources` false positives (`templates/claudemd-header.md`,
      `scripts/tests/test-lint-hook-registration-paths.sh`) and the deliberate absence-assertions
      in `scripts/milestone-review-handoff.sh`,
      `scripts/tests/test-milestone-review-handoff.sh` and
      `scripts/tests/test-orchestrate-conclusion-roadmap.sh`. No file may name `/merge` as a
      command. *(completed: survivors are exactly those five files plus this task's own deliberate
      negative-case literal in test-please-grant.sh -- no file names /merge as a command)*
- [x] Run the second, differently shaped search: `grep -rl '/merge' agent-system/extensions`, and
      classify every hit it adds beyond the first search's set. Do not post-filter on
      `/merge-sources` (the path collision noted in Phase 1). *(completed: ~30 additional files,
      all re-confirmed content false positives -- generic English, merge-sources/claudemd.md path
      references, merge.lua, git config branch.*.merge keys, or approved/merged PR-state prose --
      none naming /merge as a command)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --check` and confirm CHECK PASSED
      against the plan-time baseline of 608 entries, 608 exact. *(completed: 608 entries, 608
      exact, 0 mismatch -- CHECK PASSED)*
- [x] Confirm the suite case directly: a typed `/merge` mints no grant, and `/please`, `/tag`,
      `/pr` mint as before — `bash .claude/scripts/tests/run-all.sh --only
      test-please-grant.sh,test-guard-git-push.sh` green. *(completed: 2 passed, 0 failed)*
- [x] Confirm `git diff` on `rules/pr-prohibition.md` across the whole task shows only the name
      substitution — the prohibitions textually unchanged apart from the name. *(completed:
      confirmed via `git diff <pre-task-commit> -- rules/pr-prohibition.md`)*
- [x] Run the scoped touched-path check over every path this task touched:
      `bash .claude/scripts/verify-touched.sh <all paths from Phases 2-5>`. Under `/orchestrate`,
      this plus the deploy verify is this phase's own in-dispatch obligation; the complete gate
      set is **deferred to the orchestration close** (the once-per-invocation batch gate stage,
      `context/contracts/batch-gate-stage.md`) and is never forgiven. Do not invoke the full
      battery independently here. If this plan is executed standalone, outside `/orchestrate`,
      run `bash .claude/scripts/verify-deploy.sh` in full instead. *(completed: SELECT (70
      suites) 69 passed/1 failed (1 EXPECTED pre-existing known-failures.txt row, 0 NEW); OWED
      fallback (98 suites) 98 passed/0 failed. Full gate set deferred to the orchestration close
      per this dispatch's own Batch Gate Deferral directive -- not invoked independently here.)*

**Timing**: 1.0 hours

**Depends on**: 2, 3, 4, 5

**Verification Tier**: full

**Scope Hypothesis**: The `generate-context-line-counts.sh --check` baseline is 608 entries, 608
exact, measured at plan time on 2026-11-26 via the deployed copy. Confirm by reading the check's
own summary output rather than asserting the figure: the entry total legitimately changes if a
sibling adds or removes a context file, so what must hold is "0 mismatch, 0 null, 0 missing
source", not the literal 608.

**Files to modify**:
- `__WHOLE_TREE__` - the redeploy regenerates the entire deployed tree
- `agent-system/extensions/core/index-entries.json` - only if the post-redeploy `--check` reports a residual mismatch

**Verification**:
- `deploy-headless.sh` reports a clean verify, and `.claude/commands/merge.md` does not exist.
- Both searches return no file naming `/merge` as a command; every surviving hit is accounted for
  as a `/merge-sources` collision or a deliberate absence-assertion.
- `generate-context-line-counts.sh --check` reports CHECK PASSED.
- `run-all.sh --only test-please-grant.sh,test-guard-git-push.sh` green, including the new
  zero-grant case for a typed `/merge`.
- `verify-touched.sh` over the task's touched paths is green, with the complete gate set
  explicitly deferred to the orchestration close.

---

## Testing & Validation

- [ ] A typed `/merge` mints zero grants (new negative suite case in `test-please-grant.sh`).
- [ ] `/please`, `/tag`, `/pr` mint exactly as before (existing suite cases unchanged and green).
- [ ] `guard-git-push.sh`'s HEAD-resolution regression guard still passes with a genericized,
      non-`/merge` fixture.
- [ ] `manifest.json` parses and lists no `merge.md`; no manifest entry references a nonexistent
      file.
- [ ] `check-extension-docs.sh` raises no "command listed in manifest but not mentioned in
      README.md" failure.
- [ ] `generate-context-line-counts.sh --check` passes (608/608 exact baseline).
- [ ] Both enumerations return no file naming `/merge` as a command.
- [ ] `deploy-headless.sh` clean verify with `.claude/commands/merge.md` absent.
- [ ] `rules/pr-prohibition.md`'s diff is name-substitution only.

## Artifacts & Outputs

- `agent-system/extensions/core/commands/merge.md` deleted.
- Edits across the 18 files in Appendix A, in the source store only.
- A regenerated `.claude/**` deploy tree with no `/merge` command.
- `specs/704_remove_merge_command/summaries/01_remove-merge-command-summary.md` at completion.

## Rollback/Contingency

- Phase 1 abort: the record returns `blocked` with nothing changed. No rollback needed.
- Per-phase: each phase is one or more scoped commits (Phase 2 deliberately one atomic commit), so
  `git revert` of that phase's commit(s) restores the prior state, `commands/merge.md` included.
- Before any intentional rollback that a guard would otherwise block, run
  `bash .claude/scripts/git-snapshot.sh 704` first. For an ordinary defensive checkpoint before
  risky work, use `git-snapshot.sh --no-revert` — never the default reverting form, which would
  discard a concurrent sibling's in-flight edits on this shared working tree.
- If the redeploy in Phase 6 produces a failing verify that is NOT attributable to this task's own
  file scope, treat it as possibly sibling 696's in-flight edit, check `git log`, and report
  rather than reverting this task's work.

## Appendix A: The work-list and every file's disposition

Re-measured live on 2026-11-26. "Hits" is the anchored pattern's count by content.

| Path (relative to `agent-system/extensions/`) | Hits | Disposition | Phase |
|---|---|---|---|
| `core/commands/merge.md` | 11 | Delete the file | 2 |
| `core/manifest.json` | 0 | Remove the `"merge.md"` entry (line 43) | 2 |
| `core/commands/slice.md` | 3 | Inline forge detection x2; delete the Related-Commands bullet | 2 |
| `core/README.md` | 1 | Delete the row (a `/slice` row already exists) | 2 |
| `core/hooks/please-grant.sh` | 3 | Remove the case branch and the `merge` disjunct; fix the count | 3 |
| `core/scripts/tests/test-please-grant.sh` | 4 | Remove the positive assertions; add a zero-grant case | 3 |
| `core/scripts/tests/test-guard-git-push.sh` | 4 | Genericize; repoint the fixture's mint source | 3 |
| `core/scripts/git-push-granted.sh` | 1 | Remove from the `--revoke` comment | 3 |
| `core/scripts/validate-context-budgets.sh` | 1 | Swap for `/slice` in `dlc_direct_commands` | 3 |
| `core/context/standards/git-safety.md` | 2 | Remove from both prefix lists | 3 |
| `core/rules/pr-prohibition.md` | 5 | Rename | 4 |
| `core/rules/state-management.md` | 1 | Rename | 4 |
| `core/context/standards/status-markers.md` | 3 | Rename | 4 |
| `core/context/reference/state-management-schema.md` | 2 | Rename (illustrative JSON) | 4 |
| `core/index-entries.json` | 0 | Regenerate `line_count` only if `--check` reports drift | 4 |
| `core/merge-sources/claudemd.md` | 1 | Rename the row + description cell | 5 |
| `core/docs/architecture/system-overview.md` | 1 | Rename the row + description cell | 5 |
| `core/docs/guides/user-guide.md` | 10 | Delete the section and TOC anchor; rename the row and five prose mentions | 5 |
| `approvals/README.md` | 1 | Rename | 5 |
| `cslib/context/project/cslib/pr-command-workflow.md` | 1 | Rename | 5 |
| `cslib/skills/skill-pr-implementation/SKILL.md` | 1 | Replace with `/pr {task_number}` (defect fix) | 5 |

**Confirmed NO CHANGE** (hits are real but must survive):

| Path | Why |
|---|---|
| `core/scripts/milestone-review-handoff.sh` | A true negative-assertion comment ("THIS SCRIPT NEVER CALLS: … or /merge") that stays accurate. |
| `core/scripts/tests/test-milestone-review-handoff.sh` | Deliberate absence-checks asserting `/merge` does NOT appear in printed output. |
| `core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` | Same. |

**Confirmed FALSE POSITIVES** (the pattern's `\b` matches the hyphen in `/merge-sources`):

| Path | Why |
|---|---|
| `core/templates/claudemd-header.md` | Line 6 names `.claude/extensions/*/merge-sources/claudemd.md`, a directory. Named in the dispatch for the rename; dropped. |
| `core/scripts/tests/test-lint-hook-registration-paths.sh` | Seven `"$WORKDIR/caseN/merge-sources"` fixture paths. |
| `core/skills/skill-git-workflow/SKILL.md` | No hit at all (grep exit 1); named in the ruling, confirmed absent, dropped. |
| `cslib/commands/pr.md` | No hit; also explicitly out of the ruling's territory. |
